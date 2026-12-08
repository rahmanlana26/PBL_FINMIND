import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/api_endpoints.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/repositories/dashboard_repository.dart';

import 'support/fake_api.dart';

Map<String, dynamic> _summaryJson({
  String targetMonth = '2024-10',
  String riskStatus = 'safe',
  String predictionState = 'fresh',
  String modelStatus = 'ok',
  String incomeSource = 'anggaran',
}) => {
  'target_month': targetMonth,
  'total_income': 1500000,
  'raw_transaction_income': 0,
  'income_source': incomeSource,
  'current_expense': 400000,
  'net_cashflow': 1100000,
  'monthly_budget': 1500000,
  'real_remaining_budget': 1100000,
  'ml_predicted_expense': 600000,
  'projected_7d_expense': 900000,
  'prediction_horizon_days': 7,
  'prediction_as_of': '2024-10-29',
  'projected_end_balance': 900000,
  'actual_utilization_pct': 26.67,
  'projected_utilization_pct': 40.0,
  'risk_status': riskStatus,
  'prediction_state': predictionState,
  'prediction_basis_expense': 400000,
  'prediction_basis_budget': 1500000,
  'prediction_synced_at': '2024-10-29T10:00:00',
  'predicted_risk_status': riskStatus,
  'real_risk_status': riskStatus,
  'ml_mode': 'remote',
  'model_status': modelStatus,
  'usage_warning': null,
  'history_days': 40,
  'lower_bound': 800000,
  'upper_bound': 1000000,
  'tolerance': 0.1,
  'transaction_count': 12,
  'amounts_consistent': true,
  'prediction_level': 'sedang',
  'level_rule': 'pace',
  'category_breakdown': [
    {
      'kategori': 'Makanan',
      'actual_expense': 200000,
      'predicted_expense': 300000,
      'share_percent': 50,
    },
  ],
  'daily_trend': [
    {
      'day': 1,
      'date': '2024-10-01',
      'daily_expense': 20000,
      'cumulative_actual': 20000,
      'cumulative_projected': 30000,
    },
  ],
  'recent_transactions': [
    {
      'id': 12,
      'user_id': 1,
      'category_id': 3,
      'kategori': 'Makanan',
      'nominal': 20000,
      'tanggal': '2024-10-29',
      'jenis': 'pengeluaran',
      'catatan': 'Makan siang',
      'created_at': '2024-10-29T13:45:00',
    },
  ],
};

DashboardRepository _repo(FakeResponseAdapter adapter) =>
    DashboardRepository(apiClient: buildTestApiClient(adapter: adapter));

void main() {
  group('DashboardRepository.fetchSummary', () {
    test('mengirim target_month dan mengurai seluruh bagian', () async {
      final adapter = FakeResponseAdapter.ok(_summaryJson());
      final summary = await _repo(adapter).fetchSummary(targetMonth: '2024-10');

      expect(adapter.lastRequest!.path, ApiEndpoints.dashboardSummary);
      expect(adapter.lastRequest!.queryParameters, {'target_month': '2024-10'});
      expect(summary.targetMonth, '2024-10');
      expect(summary.totalIncome, 1500000.0);
      expect(summary.incomeSource, IncomeSource.anggaran);
      expect(summary.riskStatus, RiskStatus.safe);
      expect(summary.modelStatus, ModelStatus.ok);
      expect(summary.categoryBreakdown, hasLength(1));
      expect(summary.dailyTrend.single.day, 1);
      expect(summary.recentTransactions.single.kategori, 'Makanan');
    });

    test('tanpa target_month tidak mengirim query', () async {
      final adapter = FakeResponseAdapter.ok(_summaryJson());
      await _repo(adapter).fetchSummary();

      expect(adapter.lastRequest!.queryParameters, isEmpty);
    });

    test('bulan tidak valid tidak dikirim ke backend', () async {
      final adapter = FakeResponseAdapter.ok(_summaryJson());
      await _repo(adapter).fetchSummary(targetMonth: '2024-13');

      expect(adapter.lastRequest!.queryParameters, isEmpty);
    });

    test('ringkasan tanpa data tetap aman (list kosong)', () async {
      final adapter = FakeResponseAdapter.ok({
        ..._summaryJson(),
        'category_breakdown': <dynamic>[],
        'daily_trend': <dynamic>[],
        'recent_transactions': <dynamic>[],
      });
      final summary = await _repo(adapter).fetchSummary();

      expect(summary.categoryBreakdown, isEmpty);
      expect(summary.dailyTrend, isEmpty);
      expect(summary.recentTransactions, isEmpty);
    });

    test('401 diteruskan sebagai unauthorized', () async {
      final adapter = FakeResponseAdapter.error(401, 'Sesi berakhir.');
      await expectLater(
        _repo(adapter).fetchSummary(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.unauthorized,
          ),
        ),
      );
    });

    test('respons kosong menjadi invalidResponse', () async {
      final adapter = FakeResponseAdapter(200, null);
      await expectLater(
        _repo(adapter).fetchSummary(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.invalidResponse,
          ),
        ),
      );
    });

    test('fetchAdminSummary memberi kesalahan yang jelas', () async {
      final adapter = FakeResponseAdapter.ok(_summaryJson());
      expect(
        () => _repo(adapter).fetchAdminSummary(),
        throwsA(isA<UnsupportedError>()),
      );
    });
  });
}
