import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/repositories/dashboard_repository.dart';
import 'package:finmind/data/repositories/ml_repository.dart';
import 'package:finmind/presentation/helpers/dashboard_view.dart';
import 'package:finmind/presentation/helpers/forecast_view.dart';
import 'package:finmind/presentation/helpers/recommendation_view.dart';

import '../support/fake_api.dart';
import 'support/live_backend.dart';

/// Fase 5.5 — pengujian status ML dan rekomendasi terhadap backend sungguhan.
///
/// Yang diuji bukan hanya bentuk data, tetapi juga **janji tampilan**: klien
/// tidak boleh menampilkan angka prediksi ketika backend menyatakan model
/// tidak tersedia atau riwayat belum cukup.
void main() {
  setUpAll(LiveBackend.probe);

  late ApiClient client;
  late MlRepository ml;
  late DashboardRepository dashboard;

  final now = DateTime.now();
  final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';

  setUpAll(() async {
    await LiveBackend.probe();
    // Akun khusus: snapshot prediksi bersifat per akun, jadi berkas ini tidak
    // boleh berbagi akun dengan berkas uji lain yang berjalan paralel.
    final account = await LiveBackend.ensureStudentAccount('5501');
    final storage = FakeTokenStorage();
    final auth = LiveBackend.authRepository(tokenStorage: storage);
    await auth.login(email: account.email, password: account.password);
    client = ApiClient(baseUrl: LiveBackend.baseUrl, tokenStorage: storage);
    ml = LiveBackend.mlRepository(client);
    dashboard = LiveBackend.dashboardRepository(client);
  });

  group('Fase 5.5 ML dan rekomendasi (backend nyata)', () {
    test(
      '5.5.1 POST /api/ml/predict mengembalikan status model kontrak',
      () async {
        final prediction = await ml.predict(targetMonth: month);

        expect(prediction.periodeBulan, month);
        expect(
          ModelStatus.values,
          contains(prediction.modelStatus),
          reason: 'model_status harus salah satu nilai kontrak',
        );
        expect(prediction.modelMode, isNotEmpty);
      },
      skip: LiveBackend.skipOrRun,
    );

    test('5.5.2 GET prediksi tersimpan konsisten dengan POST', () async {
      final predicted = await ml.predict(targetMonth: month);
      final stored = await ml.fetchPrediction(month);

      // `POST` menyimpan snapshot lalu mengembalikannya, sehingga pembacaan
      // sesudahnya harus identik untuk kolom yang tidak bergantung waktu.
      expect(stored.periodeBulan, predicted.periodeBulan);
      expect(stored.modelStatus, predicted.modelStatus);
      expect(stored.monthlyBudget, predicted.monthlyBudget);
      expect(
        stored.predictionState,
        predicted.predictionState,
        reason: 'status prediksi tidak berubah tanpa transaksi baru',
      );
    }, skip: LiveBackend.skipOrRun);

    test('5.5.3 model tidak aktif tidak menyediakan proyeksi 7 hari', () async {
      final summary = await dashboard.fetchSummary(targetMonth: month);

      if (summary.modelStatus.isAvailable) {
        markTestSkipped(
          'Model ML aktif (${summary.modelStatus.apiValue}); '
          'skenario model-tidak-aktif tidak berlaku sekarang.',
        );
        return;
      }

      expect(DashboardView.projectionAvailable(summary), isFalse);
      expect(DashboardView.projected7dExpense(summary), isNull);
      expect(summary.projected7dExpense, isNull);
      expect(summary.hasInterval, isFalse);
      expect(summary.predictionAsOf, isNull);
    }, skip: LiveBackend.skipOrRun);

    test(
      '5.5.4 prediksi hanya tampil bila model tersedia dan tidak usang',
      () async {
        final summary = await dashboard.fetchSummary(targetMonth: month);

        final canShow = DashboardView.canShowEndBalancePrediction(summary);
        if (!DashboardView.projectionAvailable(summary)) {
          expect(
            canShow,
            isFalse,
            reason: 'model tidak tersedia berarti prediksi disembunyikan',
          );
        }
        if (DashboardView.isStale(summary)) {
          expect(
            canShow,
            isFalse,
            reason: 'snapshot usang tidak boleh dipakai',
          );
        }
      },
      skip: LiveBackend.skipOrRun,
    );

    test('5.5.5 prediction_state hanya bernilai kontrak', () async {
      final summary = await dashboard.fetchSummary(targetMonth: month);

      expect(PredictionState.values, contains(summary.predictionState));
      expect(<PredictionState>{
        PredictionState.never,
        PredictionState.fresh,
        PredictionState.stale,
      }, contains(summary.predictionState));
    }, skip: LiveBackend.skipOrRun);

    test('5.5.6 tanpa model, tidak ada angka prediksi palsu', () async {
      final prediction = await ml.predict(targetMonth: month);

      if (prediction.modelStatus.isAvailable) {
        markTestSkipped('Model ML aktif; skenario non-ML tidak berlaku.');
        return;
      }

      // Di luar mode model, backend tidak boleh mengarang batas toleransi.
      expect(
        prediction.lowerBound,
        isNull,
        reason: 'lower_bound hanya diisi model ML',
      );
      expect(prediction.upperBound, isNull);
      expect(prediction.tolerance, isNull);
      expect(prediction.hasInterval, isFalse);

      // Prediksi = realisasi saat ini, bukan ramalan.
      expect(
        prediction.mlPredictedExpense,
        closeTo(prediction.currentExpense, 0.01),
        reason: 'tanpa model, prediksi = realisasi saat ini',
      );
    }, skip: LiveBackend.skipOrRun);

    test('5.5.7 rekomendasi memakai data tersedia tanpa skor fiktif', () async {
      final summary = await dashboard.fetchSummary(targetMonth: month);

      final items = RecommendationView.items(summary: summary);
      for (final item in items) {
        expect(item.title.trim(), isNotEmpty);
        expect(item.description.trim(), isNotEmpty);
        expect(item.source.trim(), isNotEmpty);
      }

      // Tanpa data pengeluaran per kategori, tidak boleh ada rekomendasi
      // bernominal yang dikarang.
      if (!DashboardView.hasCategoryBreakdown(summary)) {
        expect(
          items,
          isEmpty,
          reason: 'tanpa data kategori, tidak ada rekomendasi nominal',
        );
      }
    }, skip: LiveBackend.skipOrRun);

    test('5.5.8 rentang prediksi hanya muncul untuk keluaran model', () async {
      final prediction = await ml.predict(targetMonth: month);

      if (!prediction.modelStatus.isAvailable) {
        expect(
          ForecastView.intervalLabel(prediction),
          isNull,
          reason: 'rentang hanya untuk keluaran model',
        );
        expect(ForecastView.canShowProjection(prediction), isFalse);
      }
      expect(ForecastView.periodeLabel(prediction), isNotEmpty);
    }, skip: LiveBackend.skipOrRun);
  });
}
