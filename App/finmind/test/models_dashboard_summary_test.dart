import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/dashboard_summary.dart';

void main() {
  Map<String, dynamic> fullPayload() => {
    'target_month': '2024-10',
    'total_income': 2000000,
    'raw_transaction_income': 500000,
    'income_source': 'anggaran',
    'current_expense': 900000,
    'net_cashflow': 1100000,
    'monthly_budget': 1500000,
    'real_remaining_budget': 600000,
    'ml_predicted_expense': 1620000,
    'projected_7d_expense': 378000,
    'prediction_horizon_days': 7,
    'prediction_as_of': '2024-10-29',
    'projected_end_balance': -120000,
    'actual_utilization_pct': 60.0,
    'projected_utilization_pct': 108.0,
    'risk_status': 'safe',
    'prediction_state': 'stale',
    'prediction_basis_expense': 880000,
    'prediction_basis_budget': 1500000,
    'prediction_synced_at': '2024-10-28T20:00:00',
    'predicted_risk_status': 'overbudget',
    'real_risk_status': 'warning',
    'ml_mode': 'model',
    'model_status': 'OK',
    'usage_warning': 'Model belum mengalahkan baseline.',
    'history_days': 42,
    'lower_bound': 1500000,
    'upper_bound': 1750000,
    'tolerance': 125000,
    'transaction_count': 57,
    'amounts_consistent': true,
    'prediction_level': 'tinggi',
    'level_rule': 'rasio > 1.15',
    'category_breakdown': [
      {
        'kategori': 'Transportasi',
        'actual_expense': 300000,
        'predicted_expense': 540000,
        'share_percent': 33.33,
      },
      {
        'kategori': 'Makanan & Minuman',
        'actual_expense': 600000,
        'predicted_expense': 1080000,
        'share_percent': 66.67,
      },
    ],
    'daily_trend': [
      {
        'day': 1,
        'date': '2024-10-01',
        'daily_expense': 30000,
        'cumulative_actual': 30000,
        'cumulative_projected': 52258,
      },
      {
        'day': 2,
        'date': '2024-10-02',
        'daily_expense': 30000,
        'cumulative_actual': 60000,
        'cumulative_projected': 104516,
      },
    ],
    'recent_transactions': [
      {
        'id': 12,
        'user_id': 1,
        'category_id': 3,
        'kategori': 'Makanan & Minuman',
        'nominal': 18000,
        'tanggal': '2024-10-29',
        'jenis': 'pengeluaran',
        'catatan': 'Makan siang',
        'created_at': '2024-10-29T13:45:00',
      },
    ],
  };

  test('fromJson memetakan ringkasan utama', () {
    final summary = DashboardSummary.fromJson(fullPayload());

    expect(summary.targetMonth, '2024-10');
    expect(summary.totalIncome, 2000000.0);
    expect(summary.rawTransactionIncome, 500000.0);
    expect(summary.incomeSource, IncomeSource.anggaran);
    expect(summary.currentExpense, 900000.0);
    expect(summary.netCashflow, 1100000.0);
    expect(summary.monthlyBudget, 1500000.0);
    expect(summary.realRemainingBudget, 600000.0);
    expect(summary.mlPredictedExpense, 1620000.0);
    expect(summary.projectedEndBalance, -120000.0);
    expect(summary.actualUtilizationPct, 60.0);
    expect(summary.projectedUtilizationPct, 108.0);
    expect(summary.mlMode, 'model');
    expect(summary.predictionHorizonDays, 7);
    expect(summary.predictionAsOf, '2024-10-29');
    expect(summary.usageWarning, 'Model belum mengalahkan baseline.');
    expect(summary.historyDays, 42);
    expect(summary.transactionCount, 57);
    expect(summary.amountsConsistent, isTrue);
    expect(summary.predictionLevel, 'tinggi');
  });

  test('fromJson memetakan status enum dan kesegaran snapshot', () {
    final summary = DashboardSummary.fromJson(fullPayload());

    expect(summary.riskStatus, RiskStatus.safe);
    expect(summary.predictedRiskStatus, RiskStatus.overbudget);
    expect(summary.realRiskStatus, RiskStatus.warning);
    expect(summary.predictionState, PredictionState.stale);
    expect(summary.modelStatus, ModelStatus.ok);
  });

  test('incomeIsEstimated benar saat pemasukan berasal dari anggaran', () {
    final summary = DashboardSummary.fromJson(fullPayload());
    expect(summary.incomeIsEstimated, isTrue);

    final real = DashboardSummary.fromJson(
      fullPayload()..['income_source'] = 'transaksi',
    );
    expect(real.incomeIsEstimated, isFalse);
  });

  test('effectiveRiskStatus memprioritaskan realRiskStatus', () {
    final summary = DashboardSummary.fromJson(fullPayload());
    expect(summary.effectiveRiskStatus, RiskStatus.warning);

    final withoutReal = DashboardSummary.fromJson(
      fullPayload()..['real_risk_status'] = null,
    );
    expect(withoutReal.realRiskStatus, isNull);
    expect(withoutReal.effectiveRiskStatus, RiskStatus.safe);
  });

  test('category_breakdown dan daily_trend dipetakan sebagai daftar', () {
    final summary = DashboardSummary.fromJson(fullPayload());

    expect(summary.categoryBreakdown, hasLength(2));
    expect(summary.categoryBreakdown.first.kategori, 'Transportasi');
    expect(summary.categoryBreakdown.first.actualExpense, 300000.0);

    expect(summary.dailyTrend, hasLength(2));
    final point = summary.dailyTrend.first;
    expect(point.day, 1);
    expect(point.date, '2024-10-01');
    expect(point.dailyExpense, 30000.0);
    expect(point.cumulativeActual, 30000.0);
    expect(point.cumulativeProjected, 52258.0);
  });

  test('topCategories mengurutkan menurun berdasarkan realisasi', () {
    final summary = DashboardSummary.fromJson(fullPayload());
    final top = summary.topCategories;

    expect(top.first.kategori, 'Makanan & Minuman');
    expect(top.first.actualExpense, 600000.0);
    expect(top.last.kategori, 'Transportasi');
  });

  test('recentTransactions dipetakan sebagai objek Transaction', () {
    final summary = DashboardSummary.fromJson(fullPayload());

    expect(summary.recentTransactions, hasLength(1));
    final tx = summary.recentTransactions.single;
    expect(tx.id, 12);
    expect(tx.nominal, 18000.0);
    expect(tx.jenis, TransactionType.expense);
    expect(tx.tanggal, DateTime(2024, 10, 29));
  });

  test('has7dProjection mensyaratkan model OK dan angka 7 hari', () {
    final summary = DashboardSummary.fromJson(fullPayload());
    expect(summary.has7dProjection, isTrue);

    final unavailable = DashboardSummary.fromJson(
      fullPayload()..['model_status'] = 'ML_UNAVAILABLE',
    );
    expect(unavailable.has7dProjection, isFalse);

    final noNumber = DashboardSummary.fromJson(
      fullPayload()..['projected_7d_expense'] = null,
    );
    expect(noNumber.has7dProjection, isFalse);
  });

  test(
    'shouldShowDisclaimer aktif karena snapshot usang dan pemasukan estimasi',
    () {
      final summary = DashboardSummary.fromJson(fullPayload());

      expect(summary.isStale, isTrue);
      expect(summary.shouldShowDisclaimer, isTrue);
    },
  );

  test('hasInterval dan hasNoBudget mengikuti nilai yang dikirim', () {
    final summary = DashboardSummary.fromJson(fullPayload());
    expect(summary.hasInterval, isTrue);
    expect(summary.hasNoBudget, isFalse);

    final noBudget = DashboardSummary.fromJson({
      'target_month': '2024-11',
      'monthly_budget': 0,
    });
    expect(noBudget.hasInterval, isFalse);
    expect(noBudget.hasNoBudget, isTrue);
  });

  test('respons minimal tidak melempar dan memakai default', () {
    final summary = DashboardSummary.fromJson({
      'target_month': '2024-11',
      'total_income': 0,
      'current_expense': 0,
      'net_cashflow': 0,
      'monthly_budget': 0,
      'real_remaining_budget': 0,
      'ml_predicted_expense': 0,
      'projected_end_balance': 0,
      'actual_utilization_pct': 0,
      'projected_utilization_pct': 0,
      'risk_status': 'tidak-dikenal',
      'ml_mode': '',
    });

    expect(summary.riskStatus, RiskStatus.safe);
    expect(summary.incomeSource, IncomeSource.transaksi);
    expect(summary.predictionState, PredictionState.never);
    expect(summary.modelStatus, ModelStatus.unknown);
    expect(summary.predictionHorizonDays, 7);
    expect(summary.categoryBreakdown, isEmpty);
    expect(summary.dailyTrend, isEmpty);
    expect(summary.recentTransactions, isEmpty);
  });
}
