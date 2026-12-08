import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/api_endpoints.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/repositories/ml_repository.dart';

import 'support/fake_api.dart';

Map<String, dynamic> _mlJson({
  String periode = '2024-10',
  String modelStatus = 'ok',
  String predictionState = 'fresh',
  String riskStatus = 'safe',
  Object? categoryPredictions,
  num? projected7d = 900000,
}) => {
  'periode_bulan': periode,
  'model_mode': 'remote',
  'algorithm': 'RandomForestRegressor',
  'training_samples': 120,
  'monthly_budget': 1500000,
  'current_expense': 400000,
  'ml_predicted_expense': 600000,
  'projected_7d_expense': projected7d,
  'lower_bound': 800000,
  'upper_bound': 1000000,
  'tolerance': 0.1,
  'recent_weekly_pace': 250000,
  'deviation_pct': 4.2,
  'level': 'sedang',
  'level_rule': 'pace',
  'recent_window_days': 28,
  'rules_version': 'v1',
  'real_remaining_budget': 1100000,
  'projected_end_balance': 900000,
  'risk_status': riskStatus,
  'prediction_state': predictionState,
  'prediction_basis_expense': 400000,
  'prediction_basis_budget': 1500000,
  'prediction_synced_at': '2024-10-29T10:00:00',
  'predicted_risk_status': riskStatus,
  'real_risk_status': riskStatus,
  'model_status': modelStatus,
  'usage_warning': null,
  'as_of_date': '2024-10-29',
  'history_days': 40,
  'transaction_count': 12,
  'amounts_consistent': true,
  'category_predictions':
      categoryPredictions ??
      [
        {
          'kategori': 'Makanan',
          'actual_expense': 200000,
          'predicted_expense': 300000,
          'share_percent': 50,
        },
      ],
};

MlRepository _repo(FakeResponseAdapter adapter) =>
    MlRepository(apiClient: buildTestApiClient(adapter: adapter));

void main() {
  group('MlRepository.predict', () {
    test('POST ke /api/ml/predict dengan target_month', () async {
      final adapter = FakeResponseAdapter.ok(_mlJson());
      final prediction = await _repo(adapter).predict(targetMonth: '2024-10');

      expect(adapter.lastRequest!.path, ApiEndpoints.mlPredict);
      expect(adapter.lastRequest!.method, 'POST');
      expect(adapter.lastRequest!.queryParameters, {'target_month': '2024-10'});
      expect(prediction.periodeBulan, '2024-10');
      expect(prediction.algorithm, 'RandomForestRegressor');
      expect(prediction.modelStatus, ModelStatus.ok);
      expect(prediction.isPredictionAvailable, isTrue);
      expect(prediction.has7dProjection, isTrue);
    });

    test('tanpa bulan tidak mengirim query', () async {
      final adapter = FakeResponseAdapter.ok(_mlJson());
      await _repo(adapter).predict();

      expect(adapter.lastRequest!.queryParameters, isEmpty);
    });

    test('bulan tidak valid tidak dikirim', () async {
      final adapter = FakeResponseAdapter.ok(_mlJson());
      await _repo(adapter).predict(targetMonth: '2024-1');

      expect(adapter.lastRequest!.queryParameters, isEmpty);
    });
  });

  group('MlRepository.fetchPrediction', () {
    test('GET prediksi tersimpan per periode', () async {
      final adapter = FakeResponseAdapter.ok(_mlJson(periode: '2024-09'));
      final prediction = await _repo(adapter).fetchPrediction(' 2024-09 ');

      expect(adapter.lastRequest!.path, ApiEndpoints.mlPredictions('2024-09'));
      expect(adapter.lastRequest!.method, 'GET');
      expect(prediction.periodeBulan, '2024-09');
    });

    test('bulan tidak valid ditolak sebelum request', () async {
      final adapter = FakeResponseAdapter.ok(_mlJson());
      await expectLater(
        _repo(adapter).fetchPrediction('2024-00'),
        throwsA(isA<ArgumentError>()),
      );
      expect(adapter.callCount, 0);
    });

    test(
      'riwayat kurang: modelStatus bukan ok dan tanpa proyeksi 7 hari',
      () async {
        final adapter = FakeResponseAdapter.ok(
          _mlJson(
            modelStatus: 'insufficient_history',
            predictionState: 'never',
            projected7d: null,
          ),
        );
        final prediction = await _repo(adapter).fetchPrediction('2024-10');

        expect(prediction.modelStatus, ModelStatus.insufficientHistory);
        expect(prediction.isPredictionAvailable, isFalse);
        expect(prediction.has7dProjection, isFalse);
        expect(prediction.needsMoreHistory, isTrue);
      },
    );

    test('category_predictions berbentuk daftar terurai', () async {
      final adapter = FakeResponseAdapter.ok(_mlJson());
      final prediction = await _repo(adapter).fetchPrediction('2024-10');

      expect(prediction.categoryPredictions, hasLength(1));
      expect(prediction.categoryPredictions.single.kategori, 'Makanan');
    });

    test('category_predictions bukan daftar tidak melempar', () async {
      final adapter = FakeResponseAdapter.ok(
        _mlJson(categoryPredictions: {'breakdown': []}),
      );
      final prediction = await _repo(adapter).fetchPrediction('2024-10');

      expect(prediction.categoryPredictions, isEmpty);
    });

    test('403 bukan mahasiswa diteruskan sebagai forbidden', () async {
      final adapter = FakeResponseAdapter.error(403, 'Akses ditolak.');
      await expectLater(
        _repo(adapter).fetchPrediction('2024-10'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.forbidden,
          ),
        ),
      );
    });

    test('respons kosong menjadi invalidResponse', () async {
      final adapter = FakeResponseAdapter(200, null);
      await expectLater(
        _repo(adapter).fetchPrediction('2024-10'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.invalidResponse,
          ),
        ),
      );
    });
  });
}
