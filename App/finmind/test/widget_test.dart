import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finmind/core/configs/theme/app_theme.dart';
import 'package:finmind/presentation/bloc/auth/auth_cubit.dart';
import 'package:finmind/presentation/bloc/category/category_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_cubit.dart';
import 'package:finmind/presentation/choses_mode/pages/anggaran_page.dart';
import 'package:finmind/presentation/choses_mode/pages/dashboard_page.dart';
import 'package:finmind/presentation/choses_mode/pages/login_page.dart';
import 'package:finmind/presentation/choses_mode/pages/profile_page.dart';
import 'package:finmind/presentation/choses_mode/pages/rekomendasi_keuangan_page.dart';
import 'package:finmind/presentation/choses_mode/pages/splash.dart';
import 'package:finmind/presentation/choses_mode/pages/transaksi_page.dart';
import 'package:finmind/presentation/forecasting/pages/expense_forecasting_page.dart';

import 'support/fake_repositories.dart';

void main() {
  /// Membungkus halaman dengan cubit yang dibutuhkan (`AuthCubit` untuk
  /// `LoginPage`, `CategoryCubit` untuk `TransaksiPage` yang memuat filter
  /// kategori dari backend).
  Future<void> pumpMobilePage(WidgetTester tester, Widget page) async {
    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final authCubit = AuthCubit(authRepository: FakeAuthRepository());
    addTearDown(authCubit.close);
    final categoryCubit = CategoryCubit(
      categoryRepository: FakeCategoryRepository(),
    );
    addTearDown(categoryCubit.close);
    // `TransaksiPage` memuat daftar dari `GET /api/transactions` lewat cubit ini.
    final transactionCubit = TransactionCubit(
      transactionRepository: FakeTransactionRepository(transactions: const []),
    );
    addTearDown(transactionCubit.close);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: authCubit),
          BlocProvider<CategoryCubit>.value(value: categoryCubit),
          BlocProvider<TransactionCubit>.value(value: transactionCubit),
        ],
        child: MediaQuery(
          data: const MediaQueryData(size: Size(375, 812)),
          child: MaterialApp(theme: AppTheme.lightTheme, home: page),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'SplashPage menampilkan merek tanpa tombol maupun titik-titik',
    (WidgetTester tester) async {
      await pumpMobilePage(tester, const SplashPage());

      expect(find.text('FinMind'), findsOneWidget);
      expect(find.text('Kelola keuangan kuliahmu'), findsOneWidget);
      // Splash hanya menampilkan merek; navigasi dilakukan `RootGate` setelah
      // jeda minimum, sehingga tidak ada CTA yang perlu ditekan pengguna.
      expect(find.text('Mulai Sekarang'), findsNothing);
      expect(find.byType(LoginPage), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Main pages render without overflow at 375x812', (
    WidgetTester tester,
  ) async {
    final pages = <Widget>[
      const DashboardPage(),
      const TransaksiPage(),
      const AnggaranPage(),
      const RekomendasiKeuanganPage(),
      const ExpenseForecastingPage(),
      const ProfilePage(),
    ];

    for (final page in pages) {
      await pumpMobilePage(tester, page);
      expect(tester.takeException(), isNull);
    }
  });
}
