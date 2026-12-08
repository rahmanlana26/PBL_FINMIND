import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/api_endpoints.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/repositories/budget_repository.dart';

import 'support/fake_api.dart';

Map<String, dynamic> _budgetJson({
  int id = 5,
  String periode = '2024-10',
  num monthlyBudget = 1500000,
  num currentExpense = 400000,
  num mlPredicted = 600000,
  String modelStatus = 'ok',
  String riskStatus = 'safe',
  String predictionState = 'fresh',
  Object? categoryPredictions,
}) => {
  'id': id,
  'user_id': 1,
  'periode_bulan': periode,
  'monthly_budget': monthlyBudget,
  'current_expense': currentExpense,
  'ml_predicted_expense': mlPredicted,
  'projected_7d_expense': 900000,
  'lower_bound': 800000,
  'upper_bound': 1000000,
  'tolerance': 0.1,
  'model_status': modelStatus,
  'usage_warning': null,
  'as_of_date': '2024-10-29',
  'history_days': 40,
  'transaction_count': 12,
  'amounts_consistent': true,
  'level': 'sedang',
  'level_rule': 'pace',
  'rules_version': 'v1',
  'category_predictions':
      categoryPredictions ??
      {
        'month': periode,
        'total_actual': currentExpense,
        'total_projected': mlPredicted,
        'breakdown': [
          {
            'kategori': 'Makanan',
            'actual_expense': 200000,
            'predicted_expense': 300000,
            'share_percent': 50,
          },
        ],
        'by_category': {'Makanan': 200000},
      },
  'real_remaining_budget': monthlyBudget - currentExpense,
  'projected_end_balance': 900000,
  'risk_status': riskStatus,
  'prediction_state': predictionState,
  'prediction_basis_expense': currentExpense,
  'prediction_basis_budget': monthlyBudget,
  'prediction_synced_at': '2024-10-29T10:00:00',
  'predicted_risk_status': riskStatus,
  'real_risk_status': 'safe',
  'updated_at': '2024-10-29T10:00:00',
};

BudgetRepository _repo(FakeResponseAdapter adapter) =>
    BudgetRepository(apiClient: buildTestApiClient(adapter: adapter));

void main() {
  group('BudgetRepository.fetchAll', () {
    test('mengurai daftar anggaran dan objek category_predictions', () async {
      final adapter = FakeResponseAdapter.ok([
        _budgetJson(),
        _budgetJson(id: 6, periode: '2024-09'),
      ]);
      final list = await _repo(adapter).fetchAll();

      expect(adapter.lastRequest!.path, ApiEndpoints.budgets);
      expect(list, hasLength(2));
      expect(list.first.periodeBulan, '2024-10');
      expect(list.first.monthlyBudget, 1500000.0);
      expect(list.first.modelStatus, ModelStatus.ok);
      expect(list.first.categoryBreakdown, hasLength(1));
      expect(list.first.byCategory['Makanan'], 200000.0);
    });

    test('daftar kosong menjadi list kosong', () async {
      final adapter = FakeResponseAdapter.ok(<dynamic>[]);
      expect(await _repo(adapter).fetchAll(), isEmpty);
    });
  });

  group('BudgetRepository.fetchByMonth', () {
    test('memanggil path periode dan mengurai hasil', () async {
      final adapter = FakeResponseAdapter.ok(_budgetJson(periode: '2024-11'));
      final budget = await _repo(adapter).fetchByMonth(' 2024-11 ');

      expect(adapter.lastRequest!.path, ApiEndpoints.budget('2024-11'));
      expect(budget.periodeBulan, '2024-11');
      expect(budget.remainingBudget, 1100000.0);
      expect(budget.hasProjection, isTrue);
    });

    test('bulan tidak valid ditolak sebelum request', () async {
      final adapter = FakeResponseAdapter.ok(_budgetJson());
      await expectLater(
        _repo(adapter).fetchByMonth('2024-13'),
        throwsA(isA<ArgumentError>()),
      );
      expect(adapter.callCount, 0);
    });

    test('401 diteruskan sebagai unauthorized', () async {
      final adapter = FakeResponseAdapter.error(401, 'Sesi berakhir.');
      await expectLater(
        _repo(adapter).fetchByMonth('2024-10'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.unauthorized,
          ),
        ),
      );
    });
  });

  group('BudgetRepository.upsert & update', () {
    test('upsert mengirim periode_bulan + monthly_budget angka', () async {
      final adapter = FakeResponseAdapter.ok(_budgetJson());
      await _repo(adapter)
          .upsert(periodeBulan: '2024-10', monthlyBudget: 1500000);

      expect(adapter.lastRequest!.path, ApiEndpoints.budgets);
      expect(adapter.lastRequest!.method, 'POST');
      expect(adapter.lastRequest!.data, {
        'periode_bulan': '2024-10',
        'monthly_budget': 1500000.0,
      });
    });

    test('update mengirim hanya monthly_budget', () async {
      final adapter = FakeResponseAdapter.ok(
        _budgetJson(monthlyBudget: 2000000),
      );
      final budget = await _repo(adapter)
          .updateMonthlyBudget('2024-10', monthlyBudget: 2000000);

      expect(adapter.lastRequest!.path, ApiEndpoints.budget('2024-10'));
      expect(adapter.lastRequest!.method, 'PUT');
      expect(adapter.lastRequest!.data, {'monthly_budget': 2000000.0});
      expect(budget.monthlyBudget, 2000000.0);
    });

    test('422 anggaran negatif menjadi validation error', () async {
      final adapter = FakeResponseAdapter.error(422, 'monthly_budget: >= 0');
      await expectLater(
        _repo(adapter).upsert(periodeBulan: '2024-10', monthlyBudget: -1),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.validation,
          ),
        ),
      );
    });

    test('model status insufficient history tetap terurai aman', () async {
      final adapter = FakeResponseAdapter.ok(
        _budgetJson(
          modelStatus: 'insufficient_history',
          predictionState: 'never',
        ),
      );
      final budget = await _repo(adapter).fetchByMonth('2024-10');

      expect(budget.modelStatus, ModelStatus.insufficientHistory);
      expect(budget.hasProjection, isFalse);
      expect(budget.modelStatus.message, contains('28 hari'));
    });
  });
}
