import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/api_exception.dart';
import 'package:finmind/presentation/bloc/budget/budget_change.dart';
import 'package:finmind/presentation/bloc/budget/budget_cubit.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_state.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';

import 'support/fake_repositories.dart';

/// Tes sinkronisasi anggaran ↔ dashboard (Bagian G Fase 4.5).
///
/// Memastikan `BudgetCubit` memancarkan [BudgetChange] setiap kali anggaran
/// berhasil ditulis, dan `DashboardCubit` menyegarkan ringkasannya tanpa
/// request ganda saat cubit masih `initial`.
void main() {
  group('BudgetChangeNotifier', () {
    test('menyampaikan event ke seluruh pendengar', () async {
      final notifier = BudgetChangeNotifier();
      addTearDown(notifier.dispose);

      final first = <BudgetChange>[];
      final second = <BudgetChange>[];
      final subA = notifier.stream.listen(first.add);
      final subB = notifier.stream.listen(second.add);
      addTearDown(subA.cancel);
      addTearDown(subB.cancel);

      notifier.notify(
        const BudgetChange(
          kind: BudgetChangeKind.created,
          periodeBulan: '2024-10',
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(first, hasLength(1));
      expect(second, hasLength(1));
      expect(first.single.periodeBulan, '2024-10');
    });

    test('notify setelah dispose tidak melempar', () async {
      final notifier = BudgetChangeNotifier();
      await notifier.dispose();

      expect(
        () =>
            notifier.notify(const BudgetChange(kind: BudgetChangeKind.updated)),
        returnsNormally,
      );
    });
  });

  group('BudgetCubit memancarkan BudgetChange', () {
    test('save memancarkan created setelah berhasil', () async {
      final notifier = BudgetChangeNotifier();
      addTearDown(notifier.dispose);
      final changes = <BudgetChange>[];
      final sub = notifier.stream.listen(changes.add);
      addTearDown(sub.cancel);

      final cubit = BudgetCubit(
        budgetRepository: FakeBudgetRepository(),
        budgetChangeNotifier: notifier,
      );
      addTearDown(cubit.close);
      await cubit.load();

      await cubit.save(periodeBulan: '2024-11', monthlyBudget: 2500000);
      await Future<void>.delayed(Duration.zero);

      expect(changes, hasLength(1));
      expect(changes.single.kind, BudgetChangeKind.created);
      expect(changes.single.periodeBulan, '2024-11');
    });

    test('updateMonthlyBudget memancarkan updated setelah berhasil', () async {
      final notifier = BudgetChangeNotifier();
      addTearDown(notifier.dispose);
      final changes = <BudgetChange>[];
      final sub = notifier.stream.listen(changes.add);
      addTearDown(sub.cancel);

      final cubit = BudgetCubit(
        budgetRepository: FakeBudgetRepository(),
        budgetChangeNotifier: notifier,
      );
      addTearDown(cubit.close);
      await cubit.load();

      await cubit.updateMonthlyBudget('2024-10', monthlyBudget: 1750000);
      await Future<void>.delayed(Duration.zero);

      expect(changes, hasLength(1));
      expect(changes.single.kind, BudgetChangeKind.updated);
      expect(changes.single.periodeBulan, '2024-10');
    });

    test('save yang gagal tidak memancarkan apa pun', () async {
      final notifier = BudgetChangeNotifier();
      addTearDown(notifier.dispose);
      final changes = <BudgetChange>[];
      final sub = notifier.stream.listen(changes.add);
      addTearDown(sub.cancel);

      final repo = FakeBudgetRepository()..upsertError = kNetworkError;
      final cubit = BudgetCubit(
        budgetRepository: repo,
        budgetChangeNotifier: notifier,
      );
      addTearDown(cubit.close);

      await cubit.save(periodeBulan: '2024-11', monthlyBudget: 1000);
      await Future<void>.delayed(Duration.zero);

      expect(changes, isEmpty);
      expect(cubit.state.error?.type, ApiErrorType.network);
    });

    test('load & selectMonth tidak memancarkan BudgetChange', () async {
      final notifier = BudgetChangeNotifier();
      addTearDown(notifier.dispose);
      final changes = <BudgetChange>[];
      final sub = notifier.stream.listen(changes.add);
      addTearDown(sub.cancel);

      final cubit = BudgetCubit(
        budgetRepository: FakeBudgetRepository(
          budgets: [
            FakeModels.budget(periodeBulan: '2024-10'),
            FakeModels.budget(periodeBulan: '2024-09'),
          ],
        ),
        budgetChangeNotifier: notifier,
      );
      addTearDown(cubit.close);

      await cubit.load();
      await cubit.selectMonth('2024-09');
      await Future<void>.delayed(Duration.zero);

      expect(changes, isEmpty);
    });
  });

  group('DashboardCubit mendengarkan BudgetChange', () {
    test('mendengarkan perubahan anggaran bila notifier diberikan', () {
      final cubit = DashboardCubit(
        dashboardRepository: FakeDashboardRepository(),
        budgetChangeNotifier: BudgetChangeNotifier(),
      );
      addTearDown(cubit.close);

      expect(cubit.listensToBudgetChanges, isTrue);
      expect(cubit.listensToTransactionChanges, isFalse);
    });

    test('menyegarkan ringkasan setelah anggaran berubah', () async {
      final notifier = BudgetChangeNotifier();
      addTearDown(notifier.dispose);
      final repo = FakeDashboardRepository();
      final cubit = DashboardCubit(
        dashboardRepository: repo,
        budgetChangeNotifier: notifier,
      );
      addTearDown(cubit.close);

      await cubit.load();
      expect(repo.fetchCalls, 1);

      repo.summary = FakeModels.dashboardSummary(currentExpense: 900000);
      notifier.notify(
        const BudgetChange(
          kind: BudgetChangeKind.updated,
          periodeBulan: '2024-10',
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(repo.fetchCalls, 2);
      expect(cubit.state.summary?.currentExpense, 900000);
    });

    test('tidak memuat bila ringkasan belum pernah dimuat', () async {
      final notifier = BudgetChangeNotifier();
      addTearDown(notifier.dispose);
      final repo = FakeDashboardRepository();
      final cubit = DashboardCubit(
        dashboardRepository: repo,
        budgetChangeNotifier: notifier,
      );
      addTearDown(cubit.close);

      expect(cubit.state.status, DashboardStatus.initial);
      notifier.notify(const BudgetChange(kind: BudgetChangeKind.created));
      await Future<void>.delayed(Duration.zero);

      // Tidak ada request ganda saat cubit masih initial.
      expect(repo.fetchCalls, 0);
      expect(cubit.state.status, DashboardStatus.initial);
    });

    test('hanya satu request untuk satu event anggaran', () async {
      final notifier = BudgetChangeNotifier();
      addTearDown(notifier.dispose);
      final transactionNotifier = TransactionChangeNotifier();
      addTearDown(transactionNotifier.dispose);
      final repo = FakeDashboardRepository();

      final cubit = DashboardCubit(
        dashboardRepository: repo,
        changeNotifier: transactionNotifier,
        budgetChangeNotifier: notifier,
      );
      addTearDown(cubit.close);
      await cubit.load();
      expect(repo.fetchCalls, 1);

      notifier.notify(const BudgetChange(kind: BudgetChangeKind.updated));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(repo.fetchCalls, 2);
    });

    test('close melepas langganan anggaran', () async {
      final notifier = BudgetChangeNotifier();
      addTearDown(notifier.dispose);
      final repo = FakeDashboardRepository();
      final cubit = DashboardCubit(
        dashboardRepository: repo,
        budgetChangeNotifier: notifier,
      );
      await cubit.load();
      expect(repo.fetchCalls, 1);

      await cubit.close();

      notifier.notify(const BudgetChange(kind: BudgetChangeKind.updated));
      await Future<void>.delayed(Duration.zero);

      expect(repo.fetchCalls, 1);
    });
  });

  group('BudgetCubit tetap responsif pada perubahan transaksi', () {
    test('menyegarkan anggaran saat transaksi berubah', () async {
      final notifier = TransactionChangeNotifier();
      addTearDown(notifier.dispose);
      final repo = FakeBudgetRepository();
      final cubit = BudgetCubit(
        budgetRepository: repo,
        changeNotifier: notifier,
      );
      addTearDown(cubit.close);
      await cubit.load();

      repo.budgets = [FakeModels.budget(currentExpense: 1700000)];
      notifier.notify(
        const TransactionChange(kind: TransactionChangeKind.created),
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(repo.fetchAllCalls, 2);
      expect(cubit.state.currentExpense, 1700000);
    });
  });
}
