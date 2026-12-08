import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/ml_prediction.dart';

void main() {
  Map<String, dynamic> fullPayload() => {
    'periode_bulan': '2024-10',
    'model_mode': 'model',
    'algorithm': 'RandomForestRegressor',
    'training_samples': 480,
    'monthly_budget': 1500000,
    'current_expense': 900000,
    'ml_predicted_expense': 1620000,
    'projected_7d_expense': 378000,
    'lower_bound': 1500000,
    'upper_bound': 1750000,
    'tolerance': 125000,
    'recent_weekly_pace': 315000,
    'deviation_pct': 20.0,
    'level': 'tinggi',
    'level_rule': 'rasio > 1.15',
    'recent_window_days': 28,
    'rules_version': 'v1',
    'real_remaining_budget': 600000,
    'projected_end_balance': -120000,
    'risk_status': 'overbudget',
    'prediction_state': 'fresh',
    'prediction_basis_expense': 880000,
    'prediction_basis_budget': 1500000,
    'prediction_synced_at': '2024-10-29T20:00:00',
    'predicted_risk_status': 'overbudget',
    'real_risk_status': 'warning',
    'model_status': 'OK',
    'usage_warning': null,
    'as_of_date': '2024-10-29',
    'history_days': 42,
    'transaction_count': 57,
    'amounts_consistent': true,
    'category_predictions': [
      {
        'kategori': 'Makanan & Minuman',
        'actual_expense': 600000,
        'predicted_expense': 1080000,
        'share_percent': 66.67,
      },
      {
        'kategori': 'Transportasi',
        'actual_expense': 300000,
        'predicted_expense': 540000,
        'share_percent': 33.33,
      },
    ],
  };

  test('fromJson memetakan seluruh field', () {
    final prediction = MlPrediction.fromJson(fullPayload());

    expect(prediction.periodeBulan, '2024-10');
    expect(prediction.modelMode, 'model');
    expect(prediction.algorithm, 'RandomForestRegressor');
    expect(prediction.trainingSamples, 480);
    expect(prediction.monthlyBudget, 1500000.0);
    expect(prediction.currentExpense, 900000.0);
    expect(prediction.mlPredictedExpense, 1620000.0);
    expect(prediction.projected7dExpense, 378000.0);
    expect(prediction.recentWeeklyPace, 315000.0);
    expect(prediction.deviationPct, 20.0);
    expect(prediction.recentWindowDays, 28);
    expect(prediction.realRemainingBudget, 600000.0);
    expect(prediction.projectedEndBalance, -120000.0);
    expect(prediction.riskStatus, RiskStatus.overbudget);
    expect(prediction.modelStatus, ModelStatus.ok);
    expect(prediction.predictionState, PredictionState.fresh);
    expect(prediction.predictionSyncedAt, DateTime(2024, 10, 29, 20));
    expect(prediction.historyDays, 42);
    expect(prediction.transactionCount, 57);
    expect(prediction.amountsConsistent, isTrue);
  });

  test('category_predictions di sini berupa daftar, bukan objek', () {
    final prediction = MlPrediction.fromJson(fullPayload());

    expect(prediction.categoryPredictions, hasLength(2));
    expect(prediction.categoryPredictions.first.kategori, 'Makanan & Minuman');
    expect(prediction.categoryPredictions.first.actualExpense, 600000.0);
    expect(
      prediction.categoryPredictions.first.sharePercent,
      closeTo(66.67, 0.01),
    );
    expect(prediction.categoryPredictions.first.hasActual, isTrue);
    expect(prediction.categoryPredictions.last.kategori, 'Transportasi');
  });

  test(
    'category_predictions berbentuk objek diabaikan menjadi daftar kosong',
    () {
      final payload = fullPayload()
        ..['category_predictions'] = {'breakdown': []};
      final prediction = MlPrediction.fromJson(payload);

      expect(prediction.categoryPredictions, isEmpty);
    },
  );

  test('isPredictionAvailable hanya benar untuk model OK', () {
    expect(MlPrediction.fromJson(fullPayload()).isPredictionAvailable, isTrue);

    final down = fullPayload()..['model_status'] = 'ML_UNAVAILABLE';
    final unavailable = MlPrediction.fromJson(down);
    expect(unavailable.isPredictionAvailable, isFalse);
    expect(unavailable.modelStatus.message, isNotEmpty);
  });

  test('needsMoreHistory benar saat riwayat belum cukup', () {
    final payload = fullPayload()
      ..['model_status'] = 'INSUFFICIENT_HISTORY'
      ..['projected_7d_expense'] = null
      ..['history_days'] = 12;
    final prediction = MlPrediction.fromJson(payload);

    expect(prediction.needsMoreHistory, isTrue);
    expect(prediction.has7dProjection, isFalse);
  });

  test('default aman bila prediksi belum pernah dibuat', () {
    final prediction = MlPrediction.fromJson({
      'periode_bulan': '2024-11',
      'model_mode': 'baseline',
      'model_status': 'ML_DISABLED',
    });

    expect(prediction.algorithm, '');
    expect(prediction.trainingSamples, 0);
    expect(prediction.monthlyBudget, 0.0);
    expect(prediction.currentExpense, 0.0);
    expect(prediction.mlPredictedExpense, 0.0);
    expect(prediction.riskStatus, RiskStatus.safe);
    expect(prediction.predictionState, PredictionState.never);
    expect(prediction.historyDays, 0);
    expect(prediction.transactionCount, 0);
    expect(prediction.amountsConsistent, isTrue);
    expect(prediction.categoryPredictions, isEmpty);
    expect(prediction.hasInterval, isFalse);
  });

  test('hasInterval butuh kedua batas, has7dProjection butuh angka 7d', () {
    final full = MlPrediction.fromJson(fullPayload());
    expect(full.hasInterval, isTrue);
    expect(full.has7dProjection, isTrue);

    final half = fullPayload()..['upper_bound'] = null;
    final partial = MlPrediction.fromJson(half);
    expect(partial.hasInterval, isFalse);
    expect(partial.has7dProjection, isTrue);
  });

  test('utilizationPercent dan remainingBudget mengikuti backend', () {
    final prediction = MlPrediction.fromJson(fullPayload());

    expect(prediction.utilizationPercent, closeTo(60.0, 0.001));
    expect(prediction.remainingBudget, 600000.0);

    final noBudget = MlPrediction.fromJson({
      'periode_bulan': '2024-11',
      'model_mode': 'base',
      'monthly_budget': 0,
    });
    expect(noBudget.utilizationPercent, 0.0);
  });

  test('isStale mengikuti prediction_state', () {
    final stale = MlPrediction.fromJson(
      fullPayload()..['prediction_state'] = 'stale',
    );
    expect(stale.isStale, isTrue);

    final fresh = MlPrediction.fromJson(fullPayload());
    expect(fresh.isStale, isFalse);
  });

  test('requestJson memakai kunci target_month sesuai backend', () {
    expect(MlPrediction.requestJson(periodeBulan: ' 2024-11 '), {
      'target_month': '2024-11',
    });
  });
}
