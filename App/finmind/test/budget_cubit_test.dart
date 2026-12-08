import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/presentation/bloc/budget/budget_cubit.dart';
import 'package:finmind/presentation/bloc/budget/budget_state.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';

import 'support/fake_repositories.dart';

void main() {
  group('BudgetCubit.load', () {
    test('state awal adalah initial tanpa anggaran', () {
      final cubit = BudgetCubit(budgetRepository: FakeBudgetRepository());

      expect(cubit.state.status, BudgetStatus.initial);
      expect(cubit.state.budgets, isEmpty);
      expect(cubit.state.activeBudget, isNull);
      expect(cubit.state.hasNoBudget, isTrue);
      expect(cubit.listensToTransactionChanges, isFalse);
    });

    test('memuat riwayat dan memakai periode pertama sebagai aktif', () async {
      final repo = FakeBudgetRepository(
        budgets: [
          FakeModels.budget(periodeBulan: '2024-10', monthlyBudget: 2000000),
          FakeModels.budget(periodeBulan: '2024-09', monthlyBudget: 1800000),
        ],
      );
      final cubit = BudgetCubit(budgetRepository: repo);

      await cubit.load();

      expect(cubit.state.status, BudgetStatus.success);
      expect(cubit.state.budgets, hasLength(2));
      expect(cubit.state.activeBudget?.periodeBulan, '2024-10');
      expect(cubit.state.monthlyBudget, 2000000);
      expect(cubit.state.currentExpense, 1350000);
      expect(cubit.state.remainingBudget, 650000);
      expect(cubit.state.riskStatus, RiskStatus.safe);
      expect(cubit.state.hasNoBudget, isFalse);
      expect(repo.fetchAllCalls, 1);
    });

    test('memancarkan loading sebelum success', () async {
      final cubit = BudgetCubit(budgetRepository: FakeBudgetRepository());
      final statuses = <BudgetStatus>[];
      final sub = cubit.stream.listen((s) => statuses.add(s.status));

      await cubit.load();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(statuses, [BudgetStatus.loading, BudgetStatus.success]);
    });

    test('riwayat kosong tetap success dan menandai isEmpty', () async {
      final cubit = BudgetCubit(
        budgetRepository: FakeBudgetRepository(budgets: []),
      );

      await cubit.load();

      expect(cubit.state.status, BudgetStatus.success);
      expect(cubit.state.isEmpty, isTrue);
      expect(cubit.state.activeBudget, isNull);
      expect(cubit.state.hasNoBudget, isTrue);
    });

    test('kegagalan jaringan menjadi failure + error', () async {
      final cubit = BudgetCubit(
        budgetRepository: FakeBudgetRepository(fetchError: kNetworkError),
      );

      await cubit.load();

      expect(cubit.state.status, BudgetStatus.failure);
      expect(cubit.state.hasError, isTrue);
      expect(cubit.state.error?.type, ApiErrorType.network);
    });

    test('401 ditandai sessionExpired', () async {
      final cubit = BudgetCubit(
        budgetRepository: FakeBudgetRepository(fetchError: kUnauthorizedError),
      );

      await cubit.load();

      expect(cubit.state.error?.sessionExpired, isTrue);
      expect(cubit.state.error?.statusCode, 401);
    });

    test('findByMonth mengembalikan periode yang cocok atau null', () async {
      final cubit = BudgetCubit(
        budgetRepository: FakeBudgetRepository(
          budgets: [
            FakeModels.budget(periodeBulan: '2024-10'),
            FakeModels.budget(periodeBulan: '2024-09'),
          ],
        ),
      );
      await cubit.load();

      expect(cubit.state.findByMonth('2024-09')?.periodeBulan, '2024-09');
      expect(cubit.state.findByMonth('2024-01'), isNull);
    });
  });

  group('BudgetCubit.loadMonth & selectMonth', () {
    test('loadMonth mengambil periode lalu menjadikannya aktif', () async {
      final repo = FakeBudgetRepository(
        budgets: [FakeModels.budget(periodeBulan: '2024-10')],
      );
      final cubit = BudgetCubit(budgetRepository: repo);
      await cubit.load();

      final budget = await cubit.loadMonth('2024-11');

      expect(budget, isNotNull);
      expect(budget!.periodeBulan, '2024-11');
      expect(repo.fetchByMonthCalls, 1);
      expect(repo.lastPeriodeBulan, '2024-11');
      expect(cubit.state.activeMonth, '2024-11');
      expect(cubit.state.budgets, hasLength(2));
      expect(cubit.state.isSubmitting, isFalse);
    });

    test(
      'loadMonth menggantikan periode yang sudah ada tanpa duplikat',
      () async {
        final repo = FakeBudgetRepository(
          budgets: [FakeModels.budget(periodeBulan: '2024-10')],
        );
        final cubit = BudgetCubit(budgetRepository: repo);
        await cubit.load();

        await cubit.loadMonth('2024-10');

        expect(cubit.state.budgets, hasLength(1));
        expect(cubit.state.activeMonth, '2024-10');
      },
    );

    test(
      'loadMonth gagal menyimpan error dan mempertahankan periode aktif',
      () async {
        final repo = FakeBudgetRepository(
          budgets: [FakeModels.budget(periodeBulan: '2024-10')],
        );
        final cubit = BudgetCubit(budgetRepository: repo);
        await cubit.load();
        expect(cubit.state.activeBudget?.periodeBulan, '2024-10');

        repo.fetchError = kNetworkError;
        final budget = await cubit.loadMonth('2024-11');

        expect(budget, isNull);
        expect(cubit.state.error?.type, ApiErrorType.network);
        expect(cubit.state.isSubmitting, isFalse);
        expect(cubit.state.activeBudget?.periodeBulan, '2024-10');
      },
    );

    test(
      'selectMonth tidak memanggil server bila periode sudah dimuat',
      () async {
        final repo = FakeBudgetRepository(
          budgets: [
            FakeModels.budget(periodeBulan: '2024-10'),
            FakeModels.budget(periodeBulan: '2024-09'),
          ],
        );
        final cubit = BudgetCubit(budgetRepository: repo);
        await cubit.load();

        await cubit.selectMonth('2024-09');

        expect(repo.fetchByMonthCalls, 0);
        expect(cubit.state.activeMonth, '2024-09');
        expect(cubit.state.activeBudget?.periodeBulan, '2024-09');
      },
    );

    test('selectMonth mengambil data bila periode belum dimuat', () async {
      final repo = FakeBudgetRepository(
        budgets: [FakeModels.budget(periodeBulan: '2024-10')],
      );
      final cubit = BudgetCubit(budgetRepository: repo);
      await cubit.load();

      await cubit.selectMonth('2024-12');

      expect(repo.fetchByMonthCalls, 1);
      expect(cubit.state.activeMonth, '2024-12');
    });
  });

  group('BudgetCubit.save & updateMonthlyBudget', () {
    test('save menyimpan lalu memuat ulang riwayat', () async {
      final repo = FakeBudgetRepository();
      final cubit = BudgetCubit(budgetRepository: repo);
      await cubit.load();

      final saved = await cubit.save(
        periodeBulan: '2024-11',
        monthlyBudget: 2500000,
      );

      expect(saved, isNotNull);
      expect(saved!.monthlyBudget, 2500000);
      expect(repo.upsertCalls, 1);
      expect(repo.lastPeriodeBulan, '2024-11');
      expect(repo.lastMonthlyBudget, 2500000);
      expect(repo.fetchAllCalls, 2);
      expect(cubit.state.activeMonth, '2024-11');
      expect(cubit.state.isSubmitting, isFalse);
    });

    test('save gagal validasi menyimpan error', () async {
      final repo = FakeBudgetRepository()..upsertError = kValidationError;
      final cubit = BudgetCubit(budgetRepository: repo);

      final saved = await cubit.save(
        periodeBulan: '2024-11',
        monthlyBudget: -1,
      );

      expect(saved, isNull);
      expect(cubit.state.error?.type, ApiErrorType.validation);
      expect(cubit.state.isSubmitting, isFalse);
    });

    test('updateMonthlyBudget mengubah nominal dan memuat ulang', () async {
      final repo = FakeBudgetRepository();
      final cubit = BudgetCubit(budgetRepository: repo);
      await cubit.load();

      final updated = await cubit.updateMonthlyBudget(
        '2024-10',
        monthlyBudget: 1750000,
      );

      expect(updated, isNotNull);
      expect(repo.updateCalls, 1);
      expect(repo.lastMonthlyBudget, 1750000);
      expect(repo.fetchAllCalls, 2);
      expect(cubit.state.activeMonth, '2024-10');
    });

    test('operasi simpan kedua diabaikan selama masih submitting', () async {
      final repo = FakeBudgetRepository();
      final cubit = BudgetCubit(budgetRepository: repo);

      final first = cubit.save(periodeBulan: '2024-11', monthlyBudget: 1000);
      final second = cubit.save(periodeBulan: '2024-12', monthlyBudget: 2000);
      await Future.wait([first, second]);

      expect(repo.upsertCalls, 1);
    });
  });

  group('BudgetCubit.refresh & auto-refresh', () {
    test('refresh memperbarui riwayat tanpa status loading', () async {
      final repo = FakeBudgetRepository(budgets: []);
      final cubit = BudgetCubit(budgetRepository: repo);
      await cubit.load();
      expect(cubit.state.isEmpty, isTrue);

      repo.budgets = [FakeModels.budget()];
      await cubit.refresh();

      expect(cubit.state.status, BudgetStatus.success);
      expect(cubit.state.budgets, hasLength(1));
    });

    test('refresh gagal hanya mencatat error', () async {
      final repo = FakeBudgetRepository();
      final cubit = BudgetCubit(budgetRepository: repo);
      await cubit.load();

      repo.fetchError = kNetworkError;
      await cubit.refresh();

      expect(cubit.state.status, BudgetStatus.success);
      expect(cubit.state.error?.type, ApiErrorType.network);
    });

    test('menyegarkan anggaran setelah transaksi berubah', () async {
      final notifier = TransactionChangeNotifier();
      addTearDown(notifier.dispose);
      final repo = FakeBudgetRepository();
      final cubit = BudgetCubit(
        budgetRepository: repo,
        changeNotifier: notifier,
      );
      addTearDown(cubit.close);
      await cubit.load();
      expect(repo.fetchAllCalls, 1);

      repo.budgets = [FakeModels.budget(currentExpense: 900000)];
      notifier.notify(
        const TransactionChange(kind: TransactionChangeKind.created),
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(repo.fetchAllCalls, 2);
      expect(cubit.state.currentExpense, 900000);
    });

    test('tidak menyegarkan bila anggaran belum pernah dimuat', () async {
      final notifier = TransactionChangeNotifier();
      addTearDown(notifier.dispose);
      final repo = FakeBudgetRepository();
      final cubit = BudgetCubit(
        budgetRepository: repo,
        changeNotifier: notifier,
      );
      addTearDown(cubit.close);

      notifier.notify(
        const TransactionChange(kind: TransactionChangeKind.deleted),
      );
      await Future<void>.delayed(Duration.zero);

      expect(repo.fetchAllCalls, 0);
    });

    test('clearError mengosongkan pesan kesalahan', () async {
      final cubit = BudgetCubit(
        budgetRepository: FakeBudgetRepository(fetchError: kNetworkError),
      );
      await cubit.load();
      expect(cubit.state.error, isNotNull);

      cubit.clearError();

      expect(cubit.state.error, isNull);
    });
  });
}
