import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:finmind/common/widgets/feature_tutorial.dart';
import 'package:finmind/data/tutorial_preferences.dart';
import 'package:finmind/presentation/bloc/auth/auth_cubit.dart';

import 'package:finmind/common/widgets/scaffold_with_navbar.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_theme.dart';
import 'package:finmind/data/models/dashboard_summary.dart';
import 'package:finmind/presentation/bloc/budget/budget_cubit.dart';
import 'package:finmind/presentation/bloc/category/category_cubit.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:finmind/presentation/bloc/ml/ml_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_cubit.dart';
import 'package:finmind/presentation/choses_mode/pages/anggaran_page.dart';
import 'package:finmind/presentation/choses_mode/pages/dashboard_page.dart';
import 'package:finmind/presentation/choses_mode/pages/rekomendasi_keuangan_page.dart';
import 'package:finmind/presentation/choses_mode/pages/transaksi_page.dart';

import 'support/fake_repositories.dart';

/// Tes `MainShell` — kerangka satu-route untuk keempat tab FinMind.
///
/// Fokus pengujian adalah perilaku perpindahan tab:
///
/// 1. Hanya isi halaman yang berganti; AppBar dan bilah menu tetap satu widget.
/// 2. `State` tab yang sudah dibuka dipertahankan (tidak ada pemuatan ulang).
/// 3. Tab yang belum dikunjungi belum dibangun (tidak ada request di awal).
/// 4. Berpindah tab tidak menambah entri pada tumpukan `Navigator`.
void main() {
  /// Membangun `MainShell` dengan seluruh cubit yang dibutuhkan halaman tab.
  Future<void> pumpShell(
    WidgetTester tester, {
    int initialIndex = 0,
    DashboardSummary? summary,
    AuthCubit? auth,
  }) async {
    final dashboard = DashboardCubit(
      dashboardRepository: FakeDashboardRepository(summary: summary),
    );
    final budget = BudgetCubit(budgetRepository: FakeBudgetRepository());
    final ml = MlCubit(mlRepository: FakeMlRepository());
    final transaksi = TransactionCubit(
      transactionRepository: FakeTransactionRepository(),
    );
    final kategori = CategoryCubit(
      categoryRepository: FakeCategoryRepository(),
    );
    addTearDown(() async {
      await dashboard.close();
      await budget.close();
      await ml.close();
      await transaksi.close();
      await kategori.close();
    });

    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          if (auth != null) BlocProvider<AuthCubit>.value(value: auth),
          BlocProvider<DashboardCubit>.value(value: dashboard),
          BlocProvider<BudgetCubit>.value(value: budget),
          BlocProvider<MlCubit>.value(value: ml),
          BlocProvider<TransactionCubit>.value(value: transaksi),
          BlocProvider<CategoryCubit>.value(value: kategori),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(size: Size(390, 844)),
            child: MainShell(initialIndex: initialIndex),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Mengetuk label tab pada bilah menu bawah.
  Future<void> tapTab(WidgetTester tester, int index) async {
    await tester.tap(find.text(AppConstants.bottomNavLabels[index]).last);
    await tester.pumpAndSettle();
  }

  testWidgets('tutorial pertama mengikuti fitur, selesai, dan bisa diulang', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final auth = AuthCubit(authRepository: FakeAuthRepository());
    addTearDown(auth.close);
    await auth.checkSession();
    await pumpShell(tester, auth: auth);
    expect(find.text('Kenali FinMind, yuk!'), findsOneWidget);
    final expectedTabs = [0, 0, 1, 2, 3, 0, 0];
    for (final tab in expectedTabs) {
      await tester.tap(find.widgetWithText(FilledButton, 'Lanjut'));
      await tester.pumpAndSettle();
      expect(
        tester.state<MainShellState>(find.byType(MainShell)).currentIndex,
        tab,
      );
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.widgetWithText(FilledButton, 'Mulai catat keuangan'));
    await tester.pumpAndSettle();
    expect(find.byType(FeatureTutorial), findsNothing);
    expect(
      await TutorialPreferences().isCompleted(auth.state.user!.id),
      isTrue,
    );
    expect(await TutorialPreferences().isCompleted(999), isFalse);
    await tester.tap(find.byTooltip('Panduan penggunaan'));
    await tester.pumpAndSettle();
    expect(find.text('Kenali FinMind, yuk!'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Lewati'));
    await tester.pumpAndSettle();
    expect(find.byType(FeatureTutorial), findsNothing);
  });

  testWidgets('akun yang sudah selesai tidak melihat tutorial otomatis', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({TutorialPreferences.key(1): true});
    final auth = AuthCubit(authRepository: FakeAuthRepository());
    addTearDown(auth.close);
    await auth.checkSession();
    await pumpShell(tester, auth: auth);
    expect(find.byType(FeatureTutorial), findsNothing);
  });

  testWidgets('tutorial bisa kembali dan tetap terbaca pada layar pendek', (
    tester,
  ) async {
    await pumpShell(tester);
    await tester.binding.setSurfaceSize(const Size(360, 640));
    await tester.tap(find.byTooltip('Panduan penggunaan'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Lanjut'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Kenali FinMind, yuk!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('MainShell perpindahan tab', () {
    testWidgets('Selengkapnya membuka Wawasan dengan periode rekomendasi', (
      tester,
    ) async {
      await pumpShell(
        tester,
        summary: DashboardSummary.fromJson({
          'target_month': '2026-11',
          'total_income': 2000000,
          'current_expense': 1510000,
        }),
      );
      await tester.scrollUntilVisible(
        find.text('Selengkapnya'),
        350,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Selengkapnya'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Selengkapnya'));
      await tester.pumpAndSettle();
      expect(find.byType(RekomendasiKeuanganPage), findsOneWidget);
      final context = tester.element(find.byType(RekomendasiKeuanganPage));
      expect(
        context.read<DashboardCubit>().state.summary?.targetMonth,
        '2026-11',
      );
      expect(context.read<MlCubit>().state.targetMonth, '2026-11');
    });

    testWidgets('hanya membangun tab yang dikunjungi', (tester) async {
      await pumpShell(tester);

      // Tab awal (Beranda) tampil, tab lain belum dibangun.
      expect(find.byType(DashboardPage), findsOneWidget);
      expect(find.byType(TransaksiPage), findsNothing);
      expect(find.byType(AnggaranPage), findsNothing);
      expect(find.byType(RekomendasiKeuanganPage), findsNothing);
    });

    testWidgets('mengetuk menu berpindah isi tanpa membangun ulang AppBar', (
      tester,
    ) async {
      await pumpShell(tester);

      // Satu AppBar dan satu bilah menu untuk seluruh shell; keduanya bukan
      // bagian dari halaman tab, sehingga tidak ikut ter-animasi.
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byType(FinMindBottomNavBar), findsOneWidget);
      expect(
        tester
            .widget<FinMindBottomNavBar>(find.byType(FinMindBottomNavBar))
            .currentIndex,
        0,
      );

      await tapTab(tester, 1);

      expect(find.byType(TransaksiPage), findsOneWidget);
      expect(find.byType(DashboardPage), findsNothing);
      // Bilah menu tetap satu instance, hanya indeks aktifnya berubah.
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byType(FinMindBottomNavBar), findsOneWidget);
      expect(
        tester
            .widget<FinMindBottomNavBar>(find.byType(FinMindBottomNavBar))
            .currentIndex,
        1,
      );
    });

    testWidgets('tab yang sudah dibuka tetap hidup saat kembali', (
      tester,
    ) async {
      await pumpShell(tester);

      final dashboardSebelum = tester.state(find.byType(DashboardPage));

      await tapTab(tester, 2);
      await tapTab(tester, 0);

      // `State` yang sama menandakan halaman tidak dibuang lalu dibangun ulang,
      // sehingga data dan posisi gulir tidak hilang.
      expect(tester.state(find.byType(DashboardPage)), same(dashboardSebelum));
    });

    testWidgets('berpindah tab tidak menambah entri Navigator', (tester) async {
      await pumpShell(tester);

      expect(
        tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
        isFalse,
      );

      await tapTab(tester, 3);

      // Satu route saja: tombol kembali akan menutup aplikasi, bukan menumpuk
      // halaman tab di belakangnya.
      expect(
        tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
        isFalse,
      );
    });

    testWidgets('mengetuk tab yang sama tidak mengubah apa pun', (
      tester,
    ) async {
      await pumpShell(tester);

      final sebelum = tester.state(find.byType(DashboardPage));
      await tapTab(tester, 0);

      expect(tester.state(find.byType(DashboardPage)), same(sebelum));
      expect(
        tester
            .widget<FinMindBottomNavBar>(find.byType(FinMindBottomNavBar))
            .currentIndex,
        0,
      );
    });

    testWidgets('selectTab dari halaman memindahkan tab aktif', (tester) async {
      await pumpShell(tester);

      final shell = tester.state<MainShellState>(find.byType(MainShell));
      shell.selectTab(2);
      await tester.pumpAndSettle();

      expect(shell.currentIndex, 2);
      expect(find.byType(AnggaranPage), findsOneWidget);
    });

    testWidgets('indeks di luar rentang diabaikan', (tester) async {
      await pumpShell(tester);

      final shell = tester.state<MainShellState>(find.byType(MainShell));
      shell.selectTab(-1);
      shell.selectTab(9);
      await tester.pumpAndSettle();

      expect(shell.currentIndex, 0);
      expect(find.byType(DashboardPage), findsOneWidget);
    });
  });

  group('TabPageSurface', () {
    testWidgets('membungkus isi dengan Scaffold saat berdiri sendiri', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const TabPageSurface(child: Text('isi')),
        ),
      );
      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.text('isi'), findsOneWidget);
    });

    testWidgets('tidak menambah Scaffold di dalam MainShell', (tester) async {
      await pumpShell(tester);

      // Hanya satu Scaffold: milik `MainShell`. Halaman tab tidak menambah
      // Scaffold bersarang yang membuat AppBar/bilah menu bergeser.
      expect(find.byType(Scaffold), findsOneWidget);
    });
  });
}
