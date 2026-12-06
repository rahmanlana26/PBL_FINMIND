import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finmind/core/configs/theme/app_theme.dart';
import 'package:finmind/presentation/choses_mode/pages/anggaran_page.dart';
import 'package:finmind/presentation/choses_mode/pages/dashboard_page.dart';
import 'package:finmind/presentation/choses_mode/pages/login_page.dart';
import 'package:finmind/presentation/choses_mode/pages/profile_page.dart';
import 'package:finmind/presentation/choses_mode/pages/rekomendasi_keuangan_page.dart';
import 'package:finmind/presentation/choses_mode/pages/splash.dart';
import 'package:finmind/presentation/choses_mode/pages/transaksi_page.dart';
import 'package:finmind/presentation/forecasting/pages/expense_forecasting_page.dart';

void main() {
  Future<void> pumpMobilePage(WidgetTester tester, Widget page) async {
    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(375, 812)),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: page,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('SplashPage renders brand, CTA button, and navigates to LoginPage',
      (WidgetTester tester) async {
    await pumpMobilePage(tester, const SplashPage());

    expect(find.text('FinMind'), findsOneWidget);
    expect(find.text('Mulai Sekarang'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Mulai Sekarang'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('Main pages render without overflow at 375x812',
      (WidgetTester tester) async {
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
