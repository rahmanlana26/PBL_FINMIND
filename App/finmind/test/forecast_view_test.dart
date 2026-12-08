import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/ml_prediction.dart';
import 'package:finmind/presentation/helpers/forecast_view.dart';

import 'support/fake_repositories.dart';

void main() {
  group('ForecastView periode', () {
    test('label periode panjang dari periode_bulan backend', () {
      final prediction = FakeModels.mlPrediction(periodeBulan: '2024-10');

      expect(ForecastView.periodeLabel(prediction), 'Oktober 2024');
      expect(ForecastView.periodeLabelShort(prediction), 'Okt 2024');
      expect(ForecastView.apiMonth(prediction), '2024-10');
    });

    test('periode tidak valid tidak dikirim ke API', () {
      final prediction = FakeModels.mlPrediction(periodeBulan: 'Okt 2024');

      expect(ForecastView.apiMonth(prediction), isNull);
      expect(ForecastView.periodeLabel(prediction), 'Periode belum dipilih');
      expect(ForecastView.isValidApiMonth('Okt 2024'), isFalse);
      expect(ForecastView.isValidApiMonth('2024-10'), isTrue);
      expect(ForecastView.isValidApiMonth(null), isFalse);
    });
  });

  group('ForecastView status model', () {
    test('OK memungkinkan proyeksi ditampilkan', () {
      final prediction = FakeModels.mlPrediction();

      expect(ForecastView.modelStatus(prediction), ModelStatus.ok);
      expect(ForecastView.projectionAvailable(prediction), isTrue);
      expect(ForecastView.canShowProjection(prediction), isTrue);
      expect(ForecastView.projectionUnavailableMessage(prediction), isEmpty);
    });

    test('setiap status non-OK menyembunyikan proyeksi', () {
      const statuses = [
        ModelStatus.insufficientHistory,
        ModelStatus.unavailable,
        ModelStatus.disabled,
        ModelStatus.invalidInput,
        ModelStatus.unknown,
      ];

      for (final status in statuses) {
        final prediction = FakeModels.mlPrediction(modelStatus: status);

        expect(ForecastView.projectionAvailable(prediction), isFalse);
        expect(ForecastView.canShowProjection(prediction), isFalse);
        expect(ForecastView.mlPredictedExpense(prediction), isNull);
        expect(ForecastView.projectedEndBalance(prediction), isNull);
        expect(ForecastView.projected7dExpense(prediction), isNull);
        expect(ForecastView.lowerBound(prediction), isNull);
        expect(ForecastView.upperBound(prediction), isNull);
        expect(
          ForecastView.projectionUnavailableMessage(prediction),
          status.message,
        );
      }
    });

    test('tanpa prediksi status menjadi unknown dan tanpa angka', () {
      expect(ForecastView.modelStatus(null), ModelStatus.unknown);
      expect(ForecastView.canShowProjection(null), isFalse);
      expect(ForecastView.mlPredictedExpense(null), isNull);
      expect(ForecastView.projected7dExpense(null), isNull);
      expect(
        ForecastView.projectionUnavailableMessage(null),
        'Hasil prediksi belum tersedia untuk periode ini.',
      );
    });

    test('snapshot stale menyembunyikan proyeksi dan memberi disclaimer', () {
      final prediction = FakeModels.mlPrediction(
        predictionState: PredictionState.stale,
      );

      expect(ForecastView.isStale(prediction), isTrue);
      expect(ForecastView.canShowProjection(prediction), isFalse);
      expect(ForecastView.mlPredictedExpense(prediction), isNull);
      expect(ForecastView.projected7dExpense(prediction), isNull);
      expect(
        ForecastView.projectionUnavailableMessage(prediction),
        contains('usang'),
      );
    });

    test('snapshot fresh tidak memerlukan disclaimer', () {
      final prediction = FakeModels.mlPrediction();

      expect(ForecastView.predictionStateLabel(prediction), 'Terbaru');
      expect(ForecastView.canShowProjection(prediction), isTrue);
      expect(ForecastView.staleDisclaimer(prediction), isNull);
      expect(ForecastView.neverMessage(prediction), isNull);
    });

    test('prediction_state never memberi pesan belum ada prediksi', () {
      final prediction = FakeModels.mlPrediction(
        predictionState: PredictionState.never,
      );

      expect(
        ForecastView.predictionStateLabel(prediction),
        'Belum ada prediksi',
      );
      expect(
        ForecastView.neverMessage(prediction),
        contains('Belum ada hasil'),
      );
    });

    test('usage_warning diteruskan apa adanya', () {
      final prediction = FakeModels.mlPrediction(
        usageWarning: 'ml_beats_baseline=false',
      );

      expect(ForecastView.usageWarning(prediction), 'ml_beats_baseline=false');
      expect(ForecastView.usageWarning(FakeModels.mlPrediction()), isNull);
    });
  });

  group('ForecastView angka yang berbeda arti', () {
    test('realisasi dan sisa nyata tetap tersedia tanpa model', () {
      final prediction = FakeModels.mlPrediction(
        modelStatus: ModelStatus.unavailable,
      );

      expect(ForecastView.monthlyBudget(prediction), 2000000);
      expect(ForecastView.currentExpense(prediction), 1350000);
      expect(ForecastView.realRemainingBudget(prediction), 650000);
      expect(ForecastView.utilizationPercent(prediction), closeTo(67.5, 0.001));
      expect(ForecastView.utilizationLabel(prediction), '67.5%');
      expect(ForecastView.hasNoBudget(prediction), isFalse);
    });

    test('proyeksi tidak disamakan dengan sisa anggaran nyata', () {
      final prediction = FakeModels.mlPrediction();

      expect(ForecastView.mlPredictedExpense(prediction), 1500000);
      expect(ForecastView.projectedEndBalance(prediction), 2300000);
      expect(ForecastView.realRemainingBudget(prediction), 650000);
      expect(
        ForecastView.projectedEndBalance(prediction),
        isNot(ForecastView.realRemainingBudget(prediction)),
      );
    });

    test('porsi pemanfaatan dinormalkan ke 0–1 dan aman tanpa data', () {
      final prediction = FakeModels.mlPrediction();

      expect(
        ForecastView.utilizationFraction(prediction),
        closeTo(0.675, 1e-9),
      );
      expect(ForecastView.utilizationPercent(null), 0);
      expect(ForecastView.utilizationFraction(null), 0);
      expect(ForecastView.hasNoBudget(null), isTrue);
    });
  });

  group('ForecastView proyeksi tujuh hari', () {
    test('total, rentang, dan toleransi berasal dari backend', () {
      final prediction = FakeModels.mlPrediction();

      expect(ForecastView.projected7dExpense(prediction), 900000);
      expect(ForecastView.lowerBound(prediction), 800000);
      expect(ForecastView.upperBound(prediction), 1100000);
      expect(ForecastView.tolerance(prediction), 150000);
      expect(
        ForecastView.intervalLabel(prediction),
        'Rp 800.000 – Rp 1.100.000',
      );
      expect(ForecastView.toleranceLabel(prediction), '± Rp 150.000');
      expect(ForecastView.recentWeeklyPace(prediction), 960000);
      expect(ForecastView.deviationLabel(prediction), '-6.0%');
      expect(ForecastView.level(prediction), 'normal');
      expect(ForecastView.levelRule(prediction), isNotNull);
    });

    test('tanpa batas bawah/atas tidak ada rentang', () {
      final prediction = FakeModels.mlPrediction(
        lowerBound: null,
        upperBound: null,
        tolerance: null,
      );

      expect(ForecastView.intervalLabel(prediction), isNull);
      expect(ForecastView.toleranceLabel(prediction), isNull);
    });

    test('deviasi positif diberi tanda plus', () {
      final prediction = FakeModels.mlPrediction(deviationPct: 12.44);

      expect(ForecastView.deviationLabel(prediction), '+12.4%');
    });

    test('riwayat kurang menyembunyikan proyeksi 7 hari', () {
      final prediction = FakeModels.mlPrediction(
        modelStatus: ModelStatus.insufficientHistory,
        projected7dExpense: null,
      );

      expect(ForecastView.projected7dExpense(prediction), isNull);
      expect(ForecastView.recentWeeklyPace(prediction), 960000);
    });
  });

  group('ForecastView analisis kategori', () {
    test('membaca list category_predictions dan mengurutkan realisasi', () {
      final prediction = FakeModels.mlPrediction(
        categoryPredictions: FakeModels.mlCategoryPredictions(),
      );
      final rows = ForecastView.categoryRows(prediction);

      expect(rows, hasLength(3));
      expect(rows.first.kategori, 'Makanan & Minuman');
      expect(rows.first.actualExpense, 600000);
      expect(rows.first.predictedExpense, 700000);
      expect(rows.last.kategori, 'Hiburan');
      expect(ForecastView.hasCategoryRows(prediction), isTrue);
      expect(ForecastView.categoryActualTotal(prediction), 1350000);
      expect(ForecastView.categoryPredictedTotal(prediction), 1500000);
    });

    test('share_percent backend dipakai untuk label porsi', () {
      final prediction = FakeModels.mlPrediction(
        categoryPredictions: FakeModels.mlCategoryPredictions(),
      );
      final rows = ForecastView.categoryRows(prediction);

      expect(ForecastView.categoryShare(prediction, rows.first), 44.4);
      expect(ForecastView.categoryShareLabel(prediction, rows.first), '44.4%');
    });

    test('kategori tanpa realisasi tidak ditampilkan', () {
      final prediction = FakeModels.mlPrediction(
        categoryPredictions: const [
          CategoryPredictionItem(
            kategori: 'Transportasi',
            actualExpense: 0,
            predictedExpense: 100000,
            sharePercent: 0,
          ),
        ],
      );

      expect(ForecastView.categoryRows(prediction), isEmpty);
      expect(ForecastView.hasCategoryRows(prediction), isFalse);
    });

    test('list kategori kosong aman', () {
      final prediction = FakeModels.mlPrediction();

      expect(ForecastView.categoryRows(prediction), isEmpty);
      expect(ForecastView.categoryActualTotal(prediction), 0);
      expect(ForecastView.categoryPredictedTotal(prediction), 0);
    });
  });

  group('ForecastView keterangan kualitas data', () {
    test('merangkum riwayat, transaksi, dan tanggal basis', () {
      final note = ForecastView.dataQualityNote(FakeModels.mlPrediction());

      expect(note, contains('Riwayat 45 hari'));
      expect(note, contains('120 transaksi'));
      expect(note, contains('31 Okt 2024'));
    });

    test('tanpa prediksi tidak ada keterangan', () {
      expect(ForecastView.dataQualityNote(null), isNull);
    });
  });
}
