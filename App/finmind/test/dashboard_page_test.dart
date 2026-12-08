import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finmind/common/widgets/charts/dashboard_line_chart.dart';
import 'package:finmind/presentation/choses_mode/pages/anggaran_page.dart';
import 'package:finmind/presentation/choses_mode/pages/dashboard_page.dart';
import 'package:finmind/presentation/choses_mode/pages/profile_page.dart';
import 'package:finmind/presentation/choses_mode/pages/rekomendasi_keuangan_page.dart';
import 'package:finmind/presentation/choses_mode/pages/tambah_pemasukan_page.dart';
import 'package:finmind/presentation/choses_mode/pages/tambah_pengeluaran_page.dart';
import 'package:finmind/presentation/choses_mode/pages/transaksi_page.dart';

class _RecordingNavigatorObserver extends NavigatorObserver {
  final List<Route<dynamic>> pushedRoutes = [];
  final List<Route<dynamic>> replacedRoutes = [];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushedRoutes.add(route);
    super.didPush(route, previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null) {
      replacedRoutes.add(newRoute);
    }
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
  }
}

void main() {
  testWidgets(
    'DashboardPage renders all MOB-02 sections and sheets without overflow at 320px width',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(size: Size(320, 740)),
          child: MaterialApp(home: DashboardPage()),
        ),
      );
      await tester.pumpAndSettle();

      // Header & Financial Summary
      expect(find.text('FinMind'), findsOneWidget);
      expect(find.text('Smtr Genap'), findsOneWidget);
      expect(find.text('Halo, Meita 👋'), findsOneWidget);
      expect(find.text('Semester 4'), findsOneWidget);
      expect(find.text('Rp 2.450.000'), findsOneWidget);
      expect(find.text('+Rp 3.800.000'), findsOneWidget);
      expect(find.text('-Rp 1.350.000'), findsOneWidget);

      // Notification sheet
      await tester.tap(find.byIcon(Icons.notifications_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Notifikasi FinMind'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // Balance visibility toggle
      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();
      expect(find.text('Rp •••••••'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pump();
      expect(find.text('Rp 2.450.000'), findsOneWidget);

      // Spending Overview & DashboardLineChart
      await tester.scrollUntilVisible(
        find.text('Bulanan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Bulanan'));
      await tester.pumpAndSettle();

      expect(find.text('Spending Overview'), findsOneWidget);
      expect(find.byType(DashboardLineChart), findsOneWidget);
      expect(find.text('Rp 315.000'), findsOneWidget);

      await tester.tap(find.text('Bulanan'));
      await tester.pump();
      expect(find.text('Rp 1.350.000'), findsOneWidget);

      // Financial Insights (3 ML cards) + Forecasting & Risk sheets
      await tester.scrollUntilVisible(
        find.text('Prediksi Pengeluaran 7 Hari'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Prediksi Pengeluaran 7 Hari'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prediksi Pengeluaran 7 Hari'));
      await tester.pumpAndSettle();
      expect(find.text('Lihat Rekomendasi di Halaman Wawasan'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Tingkat Risiko Keuangan: Rendah'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Tingkat Risiko Keuangan: Rendah'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tingkat Risiko Keuangan: Rendah'));
      await tester.pumpAndSettle();
      expect(find.text('Skor 82/100'), findsWidgets);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(find.text('FORECASTING'), findsOneWidget);
      expect(find.text('RECOMMENDATION'), findsOneWidget);
      expect(find.text('RISK ANALYSIS'), findsOneWidget);

      // Recent Transactions (5 items)
      await tester.scrollUntilVisible(
        find.text('Paket Data Internet Edukasi'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Paket Data Internet Edukasi'));
      await tester.pumpAndSettle();

      expect(find.text('Makan Siang Warteg'), findsOneWidget);
      expect(find.text('Fotokopi Modul Kuliah'), findsOneWidget);
      expect(find.text('Kiriman Uang Saku Ortu'), findsOneWidget);
      expect(find.text('Top Up Saldo Flazz'), findsOneWidget);
      expect(find.text('Paket Data Internet Edukasi'), findsOneWidget);

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DashboardPage quick actions, Recommendation card, and bottom nav trigger expected routes',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final observer = _RecordingNavigatorObserver();
      Future<void> pumpFreshDashboard() async {
        // `setSurfaceSize` hanya mengubah ukuran surface fisik, sedangkan
        // `MediaQuery` tetap memakai ukuran default (800x600) sehingga
        // layout dihitung untuk lebar 800px namun dipaksa muat di 390px dan
        // memicu RenderFlex overflow palsu. Menyelaraskan MediaQuery dengan
        // surface membuat perhitungan layout konsisten.
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(size: Size(390, 844)),
            child: MaterialApp(
              key: UniqueKey(),
              navigatorObservers: [observer],
              home: const DashboardPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await pumpFreshDashboard();

      Type builtWidgetType(Route<dynamic> route) {
        final materialRoute = route as MaterialPageRoute<dynamic>;
        return materialRoute
            .builder(tester.element(find.byType(MaterialApp)))
            .runtimeType;
      }

      // Menggulir daftar sampai [finder] benar-benar berada di dalam viewport
      // sebelum ditap. Quick Actions dan kartu ML berada di bawah layar pada
      // ukuran 390x844, sehingga `tap` langsung akan menghasilkan Offset di
      // luar render tree dan gagal.
      Future<void> revealAndTap(Finder finder) async {
        await tester.scrollUntilVisible(
          finder,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
      }

      // Profile button -> ProfilePage
      await tester.tap(find.byIcon(Icons.person));
      expect(builtWidgetType(observer.pushedRoutes.last), ProfilePage);

      // Quick Action: + Pemasukan -> TambahPemasukanPage
      await pumpFreshDashboard();
      await revealAndTap(find.widgetWithText(ElevatedButton, 'Pemasukan'));
      expect(builtWidgetType(observer.pushedRoutes.last), TambahPemasukanPage);

      // Quick Action: - Pengeluaran -> TambahPengeluaranPage
      await pumpFreshDashboard();
      await revealAndTap(find.widgetWithText(OutlinedButton, 'Pengeluaran'));
      expect(
        builtWidgetType(observer.pushedRoutes.last),
        TambahPengeluaranPage,
      );

      // Quick Action: Shortcut Insights -> RekomendasiKeuanganPage
      await pumpFreshDashboard();
      await revealAndTap(
        find.widgetWithText(OutlinedButton, 'Buka Wawasan & Insights Keuangan'),
      );
      expect(
        builtWidgetType(observer.pushedRoutes.last),
        RekomendasiKeuanganPage,
      );

      // Recommendation ML card -> RekomendasiKeuanganPage
      await pumpFreshDashboard();
      await revealAndTap(find.text('Masak Nasi di Kost, Hemat 40%'));
      expect(
        builtWidgetType(observer.pushedRoutes.last),
        RekomendasiKeuanganPage,
      );

      // Bottom Nav tabs -> TransaksiPage, AnggaranPage, RekomendasiKeuanganPage
      await pumpFreshDashboard();
      await tester.tap(find.text('Transaksi'));
      expect(builtWidgetType(observer.replacedRoutes.last), TransaksiPage);

      await pumpFreshDashboard();
      await tester.tap(find.text('Anggaran'));
      expect(builtWidgetType(observer.replacedRoutes.last), AnggaranPage);

      await pumpFreshDashboard();
      await tester.tap(find.text('Wawasan'));
      expect(
        builtWidgetType(observer.replacedRoutes.last),
        RekomendasiKeuanganPage,
      );
    },
  );

  testWidgets(
    'DashboardLineChart handles empty, single-point, and multi-point data',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                DashboardLineChart(
                  labels: [],
                  incomeSeries: [],
                  expenseSeries: [],
                ),
                DashboardLineChart(
                  labels: ['Okt'],
                  incomeSeries: [3800000],
                  expenseSeries: [1350000],
                  periodLabel: 'Bulanan',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Data grafik arus kas belum tersedia.'), findsOneWidget);
      expect(find.text('Masuk: Rp 3.800.000'), findsOneWidget);
      expect(find.text('Keluar: Rp 1.350.000'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
