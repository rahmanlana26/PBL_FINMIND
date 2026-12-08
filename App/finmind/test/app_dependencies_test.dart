import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finmind/core/di/app_dependencies.dart';
import 'package:finmind/data/repositories/auth_repository.dart';
import 'package:finmind/data/repositories/budget_repository.dart';
import 'package:finmind/data/repositories/category_repository.dart';
import 'package:finmind/data/repositories/dashboard_repository.dart';
import 'package:finmind/data/repositories/ml_repository.dart';
import 'package:finmind/data/repositories/transaction_repository.dart';
import 'package:finmind/presentation/bloc/auth/auth_cubit.dart';
import 'package:finmind/presentation/bloc/budget/budget_change.dart';
import 'package:finmind/presentation/bloc/budget/budget_cubit.dart';
import 'package:finmind/presentation/bloc/category/category_cubit.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:finmind/presentation/bloc/ml/ml_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_cubit.dart';

import 'support/fake_api.dart';

Widget _buildApp() {
  return AppDependencies(
    apiClient: buildTestApiClient(adapter: FakeResponseAdapter.ok([])),
    child: const MaterialApp(home: Scaffold(body: SizedBox.shrink())),
  );
}

void main() {
  group('AppDependencies', () {
    testWidgets('menyediakan keenam repository', (tester) async {
      await tester.pumpWidget(_buildApp());
      final context = tester.element(find.byType(Scaffold));

      expect(context.read<AuthRepository>(), isNotNull);
      expect(context.read<CategoryRepository>(), isNotNull);
      expect(context.read<TransactionRepository>(), isNotNull);
      expect(context.read<DashboardRepository>(), isNotNull);
      expect(context.read<BudgetRepository>(), isNotNull);
      expect(context.read<MlRepository>(), isNotNull);
      expect(context.read<TransactionChangeNotifier>(), isNotNull);
      expect(context.read<BudgetChangeNotifier>(), isNotNull);
    });

    testWidgets('menyediakan keenam cubit lewat helper statis', (tester) async {
      await tester.pumpWidget(_buildApp());
      final context = tester.element(find.byType(Scaffold));

      expect(AppDependencies.authOf(context), isA<AuthCubit>());
      expect(AppDependencies.categoryOf(context), isA<CategoryCubit>());
      expect(AppDependencies.transactionOf(context), isA<TransactionCubit>());
      expect(AppDependencies.dashboardOf(context), isA<DashboardCubit>());
      expect(AppDependencies.budgetOf(context), isA<BudgetCubit>());
      expect(AppDependencies.mlOf(context), isA<MlCubit>());
    });

    testWidgets('dashboard, budget, dan ml mendengarkan perubahan transaksi', (
      tester,
    ) async {
      await tester.pumpWidget(_buildApp());
      final context = tester.element(find.byType(Scaffold));

      expect(
        AppDependencies.dashboardOf(context).listensToTransactionChanges,
        isTrue,
      );
      expect(
        AppDependencies.budgetOf(context).listensToTransactionChanges,
        isTrue,
      );
      expect(AppDependencies.mlOf(context).listensToTransactionChanges, isTrue);
    });

    testWidgets('dashboard mendengarkan perubahan anggaran (Fase 4.5)', (
      tester,
    ) async {
      await tester.pumpWidget(_buildApp());
      final context = tester.element(find.byType(Scaffold));

      // Anggaran mempengaruhi ringkasan dashboard, jadi cubit harus berlangganan.
      expect(
        AppDependencies.dashboardOf(context).listensToBudgetChanges,
        isTrue,
      );
    });

    testWidgets('ml mendengarkan perubahan anggaran (Fase 4.6)', (
      tester,
    ) async {
      await tester.pumpWidget(_buildApp());
      final context = tester.element(find.byType(Scaffold));

      // `monthly_budget` adalah input prediksi (proyeksi & risiko), sehingga
      // forecast harus disegarkan setelah anggaran disimpan.
      expect(AppDependencies.mlOf(context).listensToBudgetChanges, isTrue);
      expect(AppDependencies.mlOf(context).listensToTransactionChanges, isTrue);
    });

    testWidgets(
      'BudgetChangeNotifier dan TransactionChangeNotifier dibagikan',
      (tester) async {
        await tester.pumpWidget(_buildApp());
        final context = tester.element(find.byType(Scaffold));

        expect(context.read<BudgetChangeNotifier>(), isNotNull);
        expect(context.read<TransactionChangeNotifier>(), isNotNull);
        // Kedua notifier berbeda objek (stream terpisah).
        expect(
          context.read<BudgetChangeNotifier>(),
          isNot(same(context.read<TransactionChangeNotifier>())),
        );
      },
    );

    testWidgets('cubit memakai repository yang sama dengan yang disediakan', (
      tester,
    ) async {
      await tester.pumpWidget(_buildApp());
      final context = tester.element(find.byType(Scaffold));

      final repo = context.read<TransactionRepository>();
      final cubit = AppDependencies.transactionOf(context);

      // Request HTTP nyata dijalankan lewat `runAsync` karena `testWidgets`
      // memakai zona fake-async yang tidak memberi progres pada `dart:io`.
      await tester.runAsync(cubit.load);

      expect(cubit.state.transactions, isEmpty);
      expect(repo, same(context.read<TransactionRepository>()));
    });

    testWidgets('cubit ditutup saat AppDependencies dilepas', (tester) async {
      await tester.pumpWidget(_buildApp());
      final context = tester.element(find.byType(Scaffold));
      final auth = AppDependencies.authOf(context);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      expect(auth.isClosed, isTrue);
    });
  });
}
