import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/theme/app_theme.dart';
import 'package:finmind/presentation/bloc/budget/budget_change.dart';
import 'package:finmind/presentation/bloc/ml/ml_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';
import 'package:finmind/presentation/forecasting/pages/expense_forecasting_page.dart';

import 'support/fake_repositories.dart';

void main() {
  /// Membangun halaman dengan kedua notifier perubahan tersambung ke cubit.
  Future<({MlCubit cubit, FakeMlRepository repository})> pumpWithNotifiers(
    WidgetTester tester, {
    TransactionChangeNotifier? transactionNotifier,
    BudgetChangeNotifier? budgetNotifier,
    FakeMlRepository? repository,
  }) async {
    await tester.binding.setSurfaceSize(const Size(390, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = repository ?? FakeMlRepository();
    final cubit = MlCubit(
      mlRepository: repo,
      changeNotifier: transactionNotifier,
      budgetChangeNotifier: budgetNotifier,
    );
    addTearDown(cubit.close);

    await tester.pumpWidget(
      BlocProvider<MlCubit>.value(
        value: cubit,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(390, 1400)),
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ExpenseForecastingPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (cubit: cubit, repository: repo);
  }

  group('ExpenseForecastingPage sinkronisasi transaksi', () {
    testWidgets('memuat ulang snapshot setelah transaksi berubah', (
      tester,
    ) async {
      final transactionNotifier = TransactionChangeNotifier();
      addTearDown(transactionNotifier.dispose);
      final session = await pumpWithNotifiers(
        tester,
        transactionNotifier: transactionNotifier,
      );
      expect(session.repository.fetchCalls, 1);

      transactionNotifier.notify(
        const TransactionChange(kind: TransactionChangeKind.created),
      );
      await tester.pumpAndSettle();

      expect(session.repository.fetchCalls, 2);
      expect(
        session.repository.lastPeriodeBulan,
        session.cubit.state.targetMonth,
      );
      // Penyegaran memakai GET snapshot, bukan POST.
      expect(session.repository.predictCalls, 0);
    });

    testWidgets('angka terbaru tampil setelah transaksi berubah', (
      tester,
    ) async {
      final transactionNotifier = TransactionChangeNotifier();
      addTearDown(transactionNotifier.dispose);
      final repository = FakeMlRepository();
      await pumpWithNotifiers(
        tester,
        transactionNotifier: transactionNotifier,
        repository: repository,
      );
      expect(find.text('Rp 1.350.000'), findsWidgets);

      // Backend kini melaporkan data berbeda setelah transaksi baru.
      repository.prediction = FakeModels.mlPrediction(
        usageWarning: 'riwayat_diperbarui',
      );
      transactionNotifier.notify(
        const TransactionChange(kind: TransactionChangeKind.updated),
      );
      await tester.pumpAndSettle();

      expect(find.text('riwayat_diperbarui'), findsOneWidget);
    });
  });

  group('ExpenseForecastingPage sinkronisasi anggaran', () {
    testWidgets('memuat ulang snapshot setelah anggaran berubah', (
      tester,
    ) async {
      final budgetNotifier = BudgetChangeNotifier();
      addTearDown(budgetNotifier.dispose);
      final session = await pumpWithNotifiers(
        tester,
        budgetNotifier: budgetNotifier,
      );
      expect(session.repository.fetchCalls, 1);

      budgetNotifier.notify(
        const BudgetChange(
          kind: BudgetChangeKind.updated,
          periodeBulan: '2024-10',
        ),
      );
      await tester.pumpAndSettle();

      expect(session.repository.fetchCalls, 2);
      expect(session.repository.predictCalls, 0);
    });

    testWidgets('anggaran baru juga menyegarkan proyeksi', (tester) async {
      final budgetNotifier = BudgetChangeNotifier();
      addTearDown(budgetNotifier.dispose);
      final session = await pumpWithNotifiers(
        tester,
        budgetNotifier: budgetNotifier,
      );

      budgetNotifier.notify(
        const BudgetChange(
          kind: BudgetChangeKind.created,
          periodeBulan: '2024-10',
        ),
      );
      await tester.pumpAndSettle();

      expect(session.repository.fetchCalls, 2);
    });

    testWidgets('tidak ada request saat notifier berubah sebelum dimuat', (
      tester,
    ) async {
      final transactionNotifier = TransactionChangeNotifier();
      final budgetNotifier = BudgetChangeNotifier();
      addTearDown(transactionNotifier.dispose);
      addTearDown(budgetNotifier.dispose);
      final repository = FakeMlRepository();
      final cubit = MlCubit(
        mlRepository: repository,
        changeNotifier: transactionNotifier,
        budgetChangeNotifier: budgetNotifier,
      );
      addTearDown(cubit.close);

      transactionNotifier.notify(
        const TransactionChange(kind: TransactionChangeKind.created),
      );
      budgetNotifier.notify(const BudgetChange(kind: BudgetChangeKind.created));
      await tester.pumpAndSettle();

      expect(repository.fetchCalls, 0);
      expect(repository.predictCalls, 0);
    });
  });

  group('ExpenseForecastingPage konsistensi proyeksi & anggaran', () {
    testWidgets('sisa nyata dan proyeksi saldo akhir tidak tertukar', (
      tester,
    ) async {
      await pumpWithNotifiers(tester);

      // `real_remaining_budget` = 650.000, proyeksi saldo = 2.300.000.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('forecast-remaining-row')),
          matching: find.text('Rp 650.000'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('forecast-projected-balance-row')),
          matching: find.text('Rp 2.300.000'),
        ),
        findsOneWidget,
      );
      // Estimasi pengeluaran akhir bulan terpisah dari proyeksi saldo.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('forecast-ml-predicted-row')),
          matching: find.text('Rp 1.500.000'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('porsi anggaran terpakai dihitung dari realisasi', (
      tester,
    ) async {
      await pumpWithNotifiers(tester);

      expect(find.textContaining('67.5% terpakai'), findsOneWidget);
    });

    testWidgets('informasi periode mengikuti periode backend', (tester) async {
      final repository = FakeMlRepository(
        prediction: FakeModels.mlPrediction(periodeBulan: '2024-09'),
      );
      final session = await pumpWithNotifiers(tester, repository: repository);

      expect(find.text('September 2024'), findsOneWidget);
      expect(session.repository.fetchCalls, 1);
    });
  });
}
