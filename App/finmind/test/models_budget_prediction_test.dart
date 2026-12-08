import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/budget_prediction.dart';

void main() {
  Map<String, dynamic> fullPayload() => {
    'id': 4,
    'user_id': 1,
    'periode_bulan': '2024-10',
    'monthly_budget': 1500000,
    'current_expense': 900000,
    'ml_predicted_expense': 1620000,
    'projected_7d_expense': 378000,
    'lower_bound': 1500000,
    'upper_bound': 1750000,
    'tolerance': 125000,
    'model_status': 'OK',
    'usage_warning': null,
    'as_of_date': '2024-10-29',
    'history_days': 42,
    'transaction_count': 57,
    'amounts_consistent': true,
    'level': 'tinggi',
    'level_rule': 'rasio > 1.15',
    'rules_version': 'v1',
    'category_predictions': {
      'month': '2024-10',
      'total_actual': 900000,
      'total_projected': 1620000,
      'breakdown': [
        {
          'kategori': 'Makanan & Minuman',
          'actual_expense': 600000,
          'predicted_expense': 1080000,
          'share_percent': 66.67,
        },
      ],
      'by_category': {'Makanan & Minuman': 1080000},
    },
    'prediction_state': 'fresh',
    'prediction_basis_expense': 880000,
    'prediction_basis_budget': 1500000,
    'prediction_synced_at': '2024-10-29T20:00:00',
    'predicted_risk_status': 'overbudget',
    'real_risk_status': 'warning',
    'risk_status': 'overbudget',
    'real_remaining_budget': 600000,
    'projected_end_balance': -120000,
    'updated_at': '2024-10-29T20:00:00',
  };

  test('fromJson memetakan seluruh field prediksi', () {
    final budget = BudgetPrediction.fromJson(fullPayload());

    expect(budget.id, 4);
    expect(budget.userId, 1);
    expect(budget.periodeBulan, '2024-10');
    expect(budget.monthlyBudget, 1500000.0);
    expect(budget.currentExpense, 900000.0);
    expect(budget.mlPredictedExpense, 1620000.0);
    expect(budget.projected7dExpense, 378000.0);
    expect(budget.lowerBound, 1500000.0);
    expect(budget.upperBound, 1750000.0);
    expect(budget.modelStatus, ModelStatus.ok);
    expect(budget.predictionState, PredictionState.fresh);
    expect(budget.riskStatus, RiskStatus.overbudget);
    expect(budget.realRiskStatus, RiskStatus.warning);
    expect(budget.historyDays, 42);
    expect(budget.transactionCount, 57);
    expect(budget.amountsConsistent, isTrue);
    expect(budget.realRemainingBudget, 600000.0);
    expect(budget.projectedEndBalance, -120000.0);
    expect(budget.updatedAt, DateTime(2024, 10, 29, 20));
  });

  test('category_predictions berbentuk objek, bukan daftar', () {
    final budget = BudgetPrediction.fromJson(fullPayload());

    expect(budget.categoryPredictions, isA<Map<String, dynamic>>());
    expect(budget.categoryPredictions['total_actual'], 900000);
  });

  test('categoryBreakdown membaca baris dari kunci breakdown', () {
    final budget = BudgetPrediction.fromJson(fullPayload());
    final breakdown = budget.categoryBreakdown;

    expect(breakdown, hasLength(1));
    expect(breakdown.single.kategori, 'Makanan & Minuman');
    expect(breakdown.single.actualExpense, 600000.0);
    expect(breakdown.single.predictedExpense, 1080000.0);
  });

  test('byCategory membaca peta by_category', () {
    final budget = BudgetPrediction.fromJson(fullPayload());

    expect(budget.byCategory, {'Makanan & Minuman': 1080000.0});
  });

  test('bentuk category_predictions yang aneh tidak membuat parsing gagal', () {
    final asList = fullPayload()
      ..['category_predictions'] = [
        {'kategori': 'X'},
      ];
    final fromList = BudgetPrediction.fromJson(asList);
    expect(fromList.categoryPredictions, isEmpty);
    expect(fromList.categoryBreakdown, isEmpty);
    expect(fromList.byCategory, isEmpty);

    final asNull = fullPayload()..['category_predictions'] = null;
    expect(BudgetPrediction.fromJson(asNull).categoryPredictions, isEmpty);
  });

  test('budget baru tanpa prediksi memakai default yang aman', () {
    final budget = BudgetPrediction.fromJson({
      'id': 1,
      'user_id': 1,
      'periode_bulan': '2024-11',
      'monthly_budget': 1000000,
      'current_expense': 0,
      'ml_predicted_expense': 0,
    });

    expect(budget.modelStatus, ModelStatus.unknown);
    expect(budget.predictionState, PredictionState.never);
    expect(budget.riskStatus, RiskStatus.safe);
    expect(budget.realRemainingBudget, 0.0);
    expect(budget.projectedEndBalance, 0.0);
    expect(budget.projected7dExpense, isNull);
    expect(budget.hasProjection, isFalse);
    expect(budget.hasInterval, isFalse);
    expect(budget.isStale, isFalse);
  });

  test(
    'hasProjection mensyaratkan model OK, state bukan never, dan angka 7d',
    () {
      final full = BudgetPrediction.fromJson(fullPayload());
      expect(full.hasProjection, isTrue);

      final noHistory = fullPayload()
        ..['model_status'] = 'INSUFFICIENT_HISTORY';
      expect(BudgetPrediction.fromJson(noHistory).hasProjection, isFalse);

      final stale = fullPayload()..['prediction_state'] = 'stale';
      final staleBudget = BudgetPrediction.fromJson(stale);
      expect(staleBudget.hasProjection, isTrue);
      expect(staleBudget.isStale, isTrue);
      expect(staleBudget.shouldShowDisclaimer, isTrue);

      final noProjection = fullPayload()..['projected_7d_expense'] = null;
      expect(BudgetPrediction.fromJson(noProjection).hasProjection, isFalse);
    },
  );

  test('utilizationPercent dan hasNoBudget mengikuti anggaran', () {
    final budget = BudgetPrediction.fromJson(fullPayload());
    expect(budget.utilizationPercent, closeTo(60.0, 0.001));
    expect(budget.hasNoBudget, isFalse);

    final noBudget = BudgetPrediction.fromJson({
      'id': 2,
      'user_id': 1,
      'periode_bulan': '2024-11',
      'monthly_budget': 0,
      'current_expense': 50000,
      'ml_predicted_expense': 0,
    });
    expect(noBudget.utilizationPercent, 0.0);
    expect(noBudget.hasNoBudget, isTrue);
  });

  test('remainingBudget dihitung dari anggaran dikurangi realisasi', () {
    final budget = BudgetPrediction.fromJson(fullPayload());
    expect(budget.remainingBudget, 600000.0);
  });

  test('upsertJson memakai periode YYYY-MM dan nominal angka', () {
    final body = BudgetPrediction.upsertJson(
      periodeBulan: ' 2024-11 ',
      monthlyBudget: 1250000,
    );

    expect(body, {'periode_bulan': '2024-11', 'monthly_budget': 1250000.0});
    expect(body['monthly_budget'], isA<double>());
  });

  test('updateJson hanya mengirim monthly_budget', () {
    expect(BudgetPrediction.updateJson(monthlyBudget: 900000), {
      'monthly_budget': 900000.0,
    });
  });
}
