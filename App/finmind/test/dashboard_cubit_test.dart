import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_state.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';

import 'support/fake_repositories.dart';

void main() {
  group('DashboardCubit.load', () {
    test('state awal adalah initial tanpa ringkasan', () {
      final cubit = DashboardCubit(
        dashboardRepository: FakeDashboardRepository(),
      );

      expect(cubit.state.status, DashboardStatus.initial);
      expect(cubit.state.summary, isNull);
      expect(cubit.state.hasData, isFalse);
      expect(cubit.state.totalIncome, 0);
      expect(cubit.state.recentTransactions, isEmpty);
      expect(cubit.listensToTransactionChanges, isFalse);
    });

    test('memuat ringkasan dan mengekspos angka turunan', () async {
      final repo = FakeDashboardRepository(
        summary: FakeModels.dashboardSummary(
          totalIncome: 3800000,
          currentExpense: 1350000,
          recentTransactions: [FakeModels.transaction(id: 1)],
        ),
      );
      final cubit = DashboardCubit(dashboardRepository: repo);

      await cubit.load();

      expect(cubit.state.status, DashboardStatus.success);
      expect(cubit.state.hasData, isTrue);
      expect(cubit.state.totalIncome, 3800000);
      expect(cubit.state.currentExpense, 1350000);
      expect(cubit.state.netCashflow, 2450000);
      expect(cubit.state.remainingBalance, 2450000);
      expect(cubit.state.monthlyBudget, 2000000);
      expect(cubit.state.remainingBudget, 650000);
      expect(cubit.state.riskStatus, RiskStatus.safe);
      expect(cubit.state.recentTransactions, hasLength(1));
      expect(cubit.state.incomeIsEstimated, isFalse);
      expect(cubit.state.isStale, isFalse);
    });

    test('meneruskan targetMonth ke repository', () async {
      final repo = FakeDashboardRepository();
      final cubit = DashboardCubit(dashboardRepository: repo);

      await cubit.load(targetMonth: '2024-09');

      expect(repo.lastTargetMonth, '2024-09');
      expect(cubit.state.targetMonth, '2024-09');
    });

    test('memancarkan loading sebelum success', () async {
      final cubit = DashboardCubit(
        dashboardRepository: FakeDashboardRepository(),
      );
      final statuses = <DashboardStatus>[];
      final sub = cubit.stream.listen((s) => statuses.add(s.status));

      await cubit.load();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(statuses, [DashboardStatus.loading, DashboardStatus.success]);
    });

    test('kegagalan jaringan menjadi failure + error tanpa data', () async {
      final cubit = DashboardCubit(
        dashboardRepository: FakeDashboardRepository(fetchError: kNetworkError),
      );

      await cubit.load();

      expect(cubit.state.status, DashboardStatus.failure);
      expect(cubit.state.hasError, isTrue);
      expect(cubit.state.summary, isNull);
      expect(cubit.state.error?.type, ApiErrorType.network);
    });

    test('401 ditandai sessionExpired', () async {
      final cubit = DashboardCubit(
        dashboardRepository: FakeDashboardRepository(
          fetchError: kUnauthorizedError,
        ),
      );

      await cubit.load();

      expect(cubit.state.error?.sessionExpired, isTrue);
      expect(cubit.state.error?.statusCode, 401);
    });

    test('selectMonth memuat ulang dengan bulan baru', () async {
      final repo = FakeDashboardRepository();
      final cubit = DashboardCubit(dashboardRepository: repo);
      await cubit.load(targetMonth: '2024-10');

      await cubit.selectMonth('2024-11');

      expect(repo.lastTargetMonth, '2024-11');
      expect(cubit.state.targetMonth, '2024-11');
      expect(repo.fetchCalls, 2);
    });

    test('selectMonth(null) kembali ke bulan berjalan', () async {
      final repo = FakeDashboardRepository();
      final cubit = DashboardCubit(dashboardRepository: repo);
      await cubit.load(targetMonth: '2024-10');

      await cubit.selectMonth(null);

      expect(repo.lastTargetMonth, isNull);
      expect(cubit.state.targetMonth, isNull);
    });
  });

  group('DashboardCubit.refresh', () {
    test('menyegarkan data tanpa status loading penuh', () async {
      final repo = FakeDashboardRepository();
      final cubit = DashboardCubit(dashboardRepository: repo);
      await cubit.load();

      repo.summary = FakeModels.dashboardSummary(currentExpense: 900000);
      await cubit.refresh();

      expect(cubit.state.status, DashboardStatus.success);
      expect(cubit.state.currentExpense, 900000);
      expect(cubit.state.isRefreshing, isFalse);
      expect(repo.fetchCalls, 2);
    });

    test('memancarkan isRefreshing true selama proses', () async {
      final cubit = DashboardCubit(
        dashboardRepository: FakeDashboardRepository(),
      );
      await cubit.load();
      final flags = <bool>[];
      final sub = cubit.stream.listen((s) => flags.add(s.isRefreshing));

      await cubit.refresh();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(flags.first, isTrue);
      expect(flags.last, isFalse);
    });

    test('gagal menyegarkan mempertahankan data lama', () async {
      final repo = FakeDashboardRepository();
      final cubit = DashboardCubit(dashboardRepository: repo);
      await cubit.load();
      final previous = cubit.state.summary;

      repo.fetchError = kNetworkError;
      await cubit.refresh();

      expect(cubit.state.summary, previous);
      expect(cubit.state.status, DashboardStatus.success);
      expect(cubit.state.error?.type, ApiErrorType.network);
      expect(cubit.state.isRefreshing, isFalse);
    });

    test('refresh kedua diabaikan selama masih menyegarkan', () async {
      final repo = FakeDashboardRepository();
      final cubit = DashboardCubit(dashboardRepository: repo);
      await cubit.load();
      final before = repo.fetchCalls;

      await Future.wait([cubit.refresh(), cubit.refresh()]);

      expect(repo.fetchCalls, before + 1);
    });

    test('clearError mengosongkan pesan kesalahan', () async {
      final cubit = DashboardCubit(
        dashboardRepository: FakeDashboardRepository(fetchError: kNetworkError),
      );
      await cubit.load();
      expect(cubit.state.error, isNotNull);

      cubit.clearError();

      expect(cubit.state.error, isNull);
    });
  });

  group('DashboardCubit auto-refresh dari perubahan transaksi', () {
    test('mendengarkan TransactionChangeNotifier saat diberikan', () async {
      final notifier = TransactionChangeNotifier();
      addTearDown(notifier.dispose);
      final cubit = DashboardCubit(
        dashboardRepository: FakeDashboardRepository(),
        changeNotifier: notifier,
      );
      addTearDown(cubit.close);

      expect(cubit.listensToTransactionChanges, isTrue);
    });

    test('menyegarkan ringkasan setelah transaksi dibuat', () async {
      final notifier = TransactionChangeNotifier();
      addTearDown(notifier.dispose);
      final repo = FakeDashboardRepository();
      final cubit = DashboardCubit(
        dashboardRepository: repo,
        changeNotifier: notifier,
      );
      addTearDown(cubit.close);
      await cubit.load();
      expect(repo.fetchCalls, 1);

      repo.summary = FakeModels.dashboardSummary(currentExpense: 500000);
      notifier.notify(
        const TransactionChange(
          kind: TransactionChangeKind.created,
          transactionId: 55,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(repo.fetchCalls, 2);
      expect(cubit.state.currentExpense, 500000);
    });

    test('tidak menyegarkan bila ringkasan belum pernah dimuat', () async {
      final notifier = TransactionChangeNotifier();
      addTearDown(notifier.dispose);
      final repo = FakeDashboardRepository();
      final cubit = DashboardCubit(
        dashboardRepository: repo,
        changeNotifier: notifier,
      );
      addTearDown(cubit.close);

      notifier.notify(
        const TransactionChange(kind: TransactionChangeKind.deleted),
      );
      await Future<void>.delayed(Duration.zero);

      expect(repo.fetchCalls, 0);
      expect(cubit.state.status, DashboardStatus.initial);
    });

    test(
      'close() melepas langganan sehingga tidak ada penyegaran lagi',
      () async {
        final notifier = TransactionChangeNotifier();
        addTearDown(notifier.dispose);
        final repo = FakeDashboardRepository();
        final cubit = DashboardCubit(
          dashboardRepository: repo,
          changeNotifier: notifier,
        );
        await cubit.load();

        await cubit.close();
        expect(cubit.listensToTransactionChanges, isFalse);

        notifier.notify(
          const TransactionChange(kind: TransactionChangeKind.updated),
        );
        await Future<void>.delayed(Duration.zero);

        expect(repo.fetchCalls, 1);
      },
    );
  });
}
