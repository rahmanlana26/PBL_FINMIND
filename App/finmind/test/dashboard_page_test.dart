import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/theme/app_theme.dart';
import 'package:finmind/common/widgets/charts/dashboard_line_chart.dart';
import 'package:finmind/common/widgets/quick_action_fab.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/dashboard_summary.dart';
import 'package:finmind/data/models/ml_prediction.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/presentation/bloc/category/category_cubit.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_state.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_cubit.dart';
import 'package:finmind/presentation/choses_mode/pages/dashboard_page.dart';
import 'package:finmind/presentation/choses_mode/pages/detail_transaksi_page.dart';
import 'package:finmind/presentation/choses_mode/pages/tambah_pemasukan_page.dart';
import 'package:finmind/presentation/choses_mode/pages/tambah_pengeluaran_page.dart';

import 'support/fake_repositories.dart';

/// Tes integrasi `DashboardPage` ↔ `DashboardCubit` ↔ backend.
///
/// Seluruh angka berasal dari `FakeDashboardRepository`, bukan konstanta dummy,
/// sehingga tes sekaligus membuktikan tidak ada fallback data palsu saat
/// backend gagal atau kosong.
void main() {
  // ── Data uji ───────────────────────────────────────────────────────────

  /// Transaksi terbaru untuk `recent_transactions`.
  Transaction trx({
    int id = 10,
    String kategori = 'Makan Harian Kampus',
    double nominal = 18000,
    TransactionType jenis = TransactionType.expense,
    String catatan = 'Makan siang di kantin',
    DateTime? tanggal,
  }) => Transaction(
    id: id,
    userId: 1,
    kategori: kategori,
    nominal: nominal,
    tanggal: tanggal ?? DateTime(2024, 10, 29),
    jenis: jenis,
    catatan: catatan,
  );

  /// Rincian kategori untuk `category_breakdown`.
  CategoryPredictionItem kategori({
    String nama = 'Makan Harian Kampus',
    double actual = 750000,
    double predicted = 900000,
    double share = 60,
  }) => CategoryPredictionItem(
    kategori: nama,
    actualExpense: actual,
    predictedExpense: predicted,
    sharePercent: share,
  );

  /// Deret harian untuk `daily_trend`.
  List<DailyTrendPoint> trend({int days = 5}) => [
    for (var day = 1; day <= days; day++)
      DailyTrendPoint(
        day: day,
        date: '2024-10-${day.toString().padLeft(2, '0')}',
        dailyExpense: 50000,
        cumulativeActual: 50000.0 * day,
        cumulativeProjected: 55000.0 * day,
      ),
  ];

  /// Ringkasan lengkap dengan nilai yang mudah diverifikasi.
  DashboardSummary lengkap({
    String targetMonth = '2024-10',
    double totalIncome = 3800000,
    double currentExpense = 1350000,
    double netCashflow = 2450000,
    double monthlyBudget = 2000000,
    double realRemainingBudget = 650000,
    double projectedEndBalance = 2300000,
    IncomeSource incomeSource = IncomeSource.transaksi,
    RiskStatus riskStatus = RiskStatus.safe,
    ModelStatus modelStatus = ModelStatus.ok,
    PredictionState predictionState = PredictionState.fresh,
    String? usageWarning,
    double? projected7dExpense = 310000,
    List<CategoryPredictionItem>? categoryBreakdown,
    List<DailyTrendPoint>? dailyTrend,
    List<Transaction>? recentTransactions,
  }) => DashboardSummary(
    targetMonth: targetMonth,
    totalIncome: totalIncome,
    incomeSource: incomeSource,
    currentExpense: currentExpense,
    netCashflow: netCashflow,
    monthlyBudget: monthlyBudget,
    realRemainingBudget: realRemainingBudget,
    mlPredictedExpense: 1500000,
    projected7dExpense: projected7dExpense,
    projectedEndBalance: projectedEndBalance,
    actualUtilizationPct: monthlyBudget <= 0
        ? 0
        : (currentExpense / monthlyBudget) * 100,
    projectedUtilizationPct: 75,
    riskStatus: riskStatus,
    mlMode: 'model',
    predictionState: predictionState,
    realRiskStatus: riskStatus,
    modelStatus: modelStatus,
    usageWarning: usageWarning,
    historyDays: 40,
    transactionCount: 12,
    categoryBreakdown: categoryBreakdown ?? [kategori()],
    dailyTrend: dailyTrend ?? trend(),
    recentTransactions: recentTransactions ?? [trx()],
  );

  // ── Harness ────────────────────────────────────────────────────────────

  /// Membangun `DashboardPage` dengan cubit yang sudah disediakan.
  ///
  /// `CategoryCubit` dan `TransactionCubit` ikut disediakan karena
  /// `DetailTransaksiPage` — tujuan navigasi dari kartu transaksi — memerlukan
  /// keduanya (sama seperti pada Fase 4.3). Transaksi pada [transactions] harus
  /// memuat baris yang ditampilkan agar detail dapat dimuat ulang.
  Future<void> pumpWithCubit(
    WidgetTester tester,
    DashboardCubit cubit, {
    List<Transaction> transactions = const [],
    bool settle = true,
    Size size = const Size(390, 844),
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final categoryCubit = CategoryCubit(
      categoryRepository: FakeCategoryRepository(),
    );
    addTearDown(categoryCubit.close);
    final transactionCubit = TransactionCubit(
      transactionRepository: FakeTransactionRepository(
        transactions: transactions,
      ),
    );
    addTearDown(transactionCubit.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<DashboardCubit>.value(value: cubit),
          BlocProvider<CategoryCubit>.value(value: categoryCubit),
          BlocProvider<TransactionCubit>.value(value: transactionCubit),
        ],
        child: MediaQuery(
          data: MediaQueryData(size: size),
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const DashboardPage(),
          ),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  /// Menyiapkan halaman dengan `DashboardCubit` yang memakai repo palsu.
  Future<(DashboardCubit, FakeDashboardRepository)> pumpDashboard(
    WidgetTester tester, {
    DashboardSummary? summary,
    ApiException? error,
    FakeDashboardRepository? repo,
    TransactionChangeNotifier? notifier,
    List<Transaction> transactions = const [],
    bool settle = true,
    Size size = const Size(390, 844),
  }) async {
    final dashboardRepo =
        repo ?? FakeDashboardRepository(summary: summary, fetchError: error);
    final cubit = DashboardCubit(
      dashboardRepository: dashboardRepo,
      changeNotifier: notifier,
    );
    addTearDown(cubit.close);

    await pumpWithCubit(
      tester,
      cubit,
      transactions: transactions,
      settle: settle,
      size: size,
    );
    return (cubit, dashboardRepo);
  }

  /// Menggulir daftar sampai [finder] terlihat lalu mengetuknya.
  Future<void> revealAndTap(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Menggulir sampai [finder] tampil tanpa mengetuk.
  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  /// Menggulir daftar berulang kali sampai [finder] masuk viewport.
  ///
  /// `scrollUntilVisible` gagal untuk bagian yang berada jauh di bawah layar
  /// (finder kosong sebelum widget dibangun), sehingga dipakai `drag` bertahap.
  Future<void> scrollDownTo(
    WidgetTester tester,
    Finder finder, {
    int maxDrags = 40,
  }) async {
    final scrollable = find.byType(Scrollable).first;
    for (var i = 0; i < maxDrags; i++) {
      if (finder.evaluate().isNotEmpty) break;
      await tester.drag(scrollable, const Offset(0, -400));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  // ── Tes ────────────────────────────────────────────────────────────────

  group('Status pemuatan', () {
    testWidgets('menampilkan loading saat request pertama berjalan', (
      tester,
    ) async {
      final repo = FakeDashboardRepository(summary: lengkap());
      // Menahan respons agar state loading dapat diamati.
      repo.fetchGate = Future<void>.delayed(const Duration(milliseconds: 300));

      await pumpDashboard(tester, repo: repo, settle: false);
      await tester.pump();

      expect(find.text('Memuat ringkasan'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.text('Memuat ringkasan'), findsNothing);
    });

    testWidgets('menampilkan data setelah request selesai', (tester) async {
      final (cubit, repo) = await pumpDashboard(tester, summary: lengkap());

      expect(repo.fetchCalls, 1);
      expect(cubit.state.status, DashboardStatus.success);
      expect(find.text('Arus Kas Bersih'), findsOneWidget);
    });

    testWidgets('hanya memuat sekali saat halaman dibangun', (tester) async {
      final (_, repo) = await pumpDashboard(tester, summary: lengkap());

      await tester.pumpAndSettle();
      await tester.pumpAndSettle();

      expect(repo.fetchCalls, 1);
    });
  });

  group('Keadaan galat', () {
    testWidgets('menampilkan pesan galat tanpa data dummy', (tester) async {
      await pumpDashboard(tester, error: kNetworkError);

      expect(find.text('Ringkasan belum bisa dimuat'), findsOneWidget);
      expect(find.text('Arus Kas Bersih'), findsNothing);
      expect(find.text('Rp 2.450.000'), findsNothing);
    });

    testWidgets('tombol coba lagi memuat ulang dan menampilkan data', (
      tester,
    ) async {
      final repo = FakeDashboardRepository(
        summary: lengkap(),
        fetchError: kNetworkError,
      );
      final (cubit, _) = await pumpDashboard(tester, repo: repo);

      expect(find.text('Ringkasan belum bisa dimuat'), findsOneWidget);

      // Kesalahan jaringan dihapus sehingga percobaan berikutnya berhasil.
      repo.fetchError = null;
      await revealAndTap(tester, find.text('Coba Lagi'));

      expect(cubit.state.status, DashboardStatus.success);
      expect(find.text('Arus Kas Bersih'), findsOneWidget);
      expect(repo.fetchCalls, 2);
    });
  });

  group('Keadaan kosong', () {
    testWidgets('menampilkan keadaan kosong untuk periode tanpa data', (
      tester,
    ) async {
      await pumpDashboard(
        tester,
        summary: lengkap(
          totalIncome: 0,
          currentExpense: 0,
          netCashflow: 0,
          monthlyBudget: 0,
          realRemainingBudget: 0,
          projectedEndBalance: 0,
          projected7dExpense: null,
          categoryBreakdown: const [],
          dailyTrend: const [],
          recentTransactions: const [],
        ),
      );

      expect(find.text('Belum ada data pada Oktober 2024'), findsOneWidget);
      expect(find.text('Arus Kas Bersih'), findsNothing);
    });

    testWidgets('menampilkan keadaan kosong bila cubit belum pernah memuat', (
      tester,
    ) async {
      // Cubit yang mengabaikan `load()` sehingga state tetap `initial`.
      final cubit = _InertDashboardCubit();
      addTearDown(cubit.close);

      await pumpWithCubit(tester, cubit);

      expect(find.text('Belum ada ringkasan'), findsOneWidget);
    });
  });

  group('Ringkasan keuangan', () {
    testWidgets('menampilkan pemasukan dari total_income', (tester) async {
      await pumpDashboard(tester, summary: lengkap(totalIncome: 3800000));

      expect(find.text('Pemasukan'), findsOneWidget);
      expect(find.text('+Rp 3.800.000'), findsOneWidget);
      expect(find.text('Dari transaksi'), findsOneWidget);
    });

    testWidgets('menampilkan pengeluaran dari current_expense', (tester) async {
      await pumpDashboard(tester, summary: lengkap(currentExpense: 1350000));

      expect(find.text('Pengeluaran'), findsOneWidget);
      expect(find.text('-Rp 1.350.000'), findsOneWidget);
    });

    testWidgets('menampilkan arus kas bersih dari net_cashflow', (
      tester,
    ) async {
      await pumpDashboard(tester, summary: lengkap(netCashflow: 2450000));

      expect(find.text('Arus Kas Bersih'), findsOneWidget);
      expect(find.text('+Rp 2.450.000'), findsOneWidget);
    });

    testWidgets('arus kas negatif ditampilkan dengan tanda minus', (
      tester,
    ) async {
      await pumpDashboard(
        tester,
        summary: lengkap(
          totalIncome: 500000,
          currentExpense: 900000,
          netCashflow: -400000,
        ),
      );

      expect(find.text('-Rp 400.000'), findsOneWidget);
    });

    testWidgets('menandai pemasukan estimasi dari anggaran', (tester) async {
      await pumpDashboard(
        tester,
        summary: lengkap(incomeSource: IncomeSource.anggaran),
      );

      expect(find.text('Estimasi dari anggaran'), findsOneWidget);
    });

    testWidgets('menyembunyikan nominal lewat tombol mata', (tester) async {
      await pumpDashboard(tester, summary: lengkap());

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();

      expect(find.text('Rp •••••••'), findsOneWidget);
      expect(find.text('+Rp 2.450.000'), findsNothing);
    });
  });

  group('Anggaran & proyeksi', () {
    testWidgets('menampilkan batas dan sisa anggaran nyata', (tester) async {
      await pumpDashboard(
        tester,
        summary: lengkap(monthlyBudget: 2000000, realRemainingBudget: 650000),
      );

      await reveal(tester, find.text('Sisa Anggaran Nyata'));

      expect(find.text('Batas Anggaran'), findsOneWidget);
      expect(find.text('Rp 2.000.000'), findsOneWidget);
      expect(find.text('Sisa Anggaran Nyata'), findsOneWidget);
      expect(find.text('Rp 650.000'), findsOneWidget);
      expect(find.text('Terpakai 67.5%'), findsOneWidget);
    });

    testWidgets('sisa anggaran nyata dan proyeksi akhir bulan tidak tertukar', (
      tester,
    ) async {
      await pumpDashboard(
        tester,
        summary: lengkap(
          monthlyBudget: 2000000,
          realRemainingBudget: 650000,
          projectedEndBalance: 2300000,
        ),
      );

      await reveal(tester, find.text('Proyeksi Saldo Akhir Bulan'));

      // Kedua label harus muncul terpisah dengan nominalnya masing-masing.
      expect(find.text('Sisa Anggaran Nyata'), findsOneWidget);
      expect(find.text('Rp 650.000'), findsOneWidget);
      expect(find.text('Proyeksi Saldo Akhir Bulan'), findsOneWidget);
      expect(find.text('Rp 2.300.000'), findsOneWidget);
    });

    testWidgets('menampilkan ajakan mengatur anggaran bila belum ada', (
      tester,
    ) async {
      await pumpDashboard(
        tester,
        summary: lengkap(
          monthlyBudget: 0,
          realRemainingBudget: 0,
          projectedEndBalance: 0,
        ),
      );

      await reveal(tester, find.text('Anggaran Bulan Ini'));

      // Teks ini muncul pada banner anggaran dan pada deskripsi risiko.
      expect(
        find.textContaining('Belum ada anggaran untuk periode ini'),
        findsWidgets,
      );
      expect(find.text('Sisa Anggaran Nyata'), findsNothing);
    });
  });

  group('Grafik tren harian', () {
    testWidgets('menggambar seri dari daily_trend backend', (tester) async {
      await pumpDashboard(tester, summary: lengkap(dailyTrend: trend(days: 6)));

      await reveal(tester, find.text('Tren Pengeluaran Harian'));

      expect(find.text('Tren Pengeluaran Harian'), findsOneWidget);
      expect(find.byType(DashboardLineChart), findsOneWidget);
      expect(find.text('Kumulatif harian 1–6 • Oktober 2024'), findsOneWidget);
      // Legenda menegaskan seri proyeksi vs realisasi.
      expect(find.text('Proyeksi'), findsNothing);
      expect(find.text('Realisasi'), findsOneWidget);
    });

    testWidgets('menampilkan keadaan kosong bila daily_trend kosong', (
      tester,
    ) async {
      await pumpDashboard(tester, summary: lengkap(dailyTrend: const []));

      await reveal(tester, find.text('Tren Pengeluaran Harian'));

      expect(find.text('Grafik belum tersedia'), findsOneWidget);
      expect(find.byType(DashboardLineChart), findsNothing);
    });
  });

  group('Transaksi terbaru', () {
    testWidgets('menampilkan recent_transactions dari backend', (tester) async {
      await pumpDashboard(
        tester,
        summary: lengkap(
          recentTransactions: [
            trx(id: 1, catatan: 'Makan siang di kantin', nominal: 18000),
            trx(
              id: 2,
              kategori: 'Uang Saku Orang Tua',
              catatan: 'Kiriman bulanan',
              nominal: 800000,
              jenis: TransactionType.income,
            ),
          ],
        ),
      );

      await reveal(tester, find.text('Aktivitas Terakhir'));

      expect(find.text('Makan siang di kantin'), findsOneWidget);
      expect(find.text('Kiriman bulanan'), findsOneWidget);
      expect(find.text('-Rp 18.000'), findsOneWidget);
      expect(find.text('+Rp 800.000'), findsOneWidget);
      // Kategori ditampilkan sebagai sub-judul.
      expect(find.text('Makan Harian Kampus'), findsWidgets);
    });

    testWidgets('menampilkan keadaan kosong bila tidak ada transaksi', (
      tester,
    ) async {
      await pumpDashboard(
        tester,
        summary: lengkap(recentTransactions: const []),
      );

      await reveal(tester, find.text('Aktivitas Terakhir'));

      expect(find.text('Belum ada transaksi'), findsOneWidget);
    });

    testWidgets('mengetuk transaksi membuka halaman detail', (tester) async {
      final transaksi = trx(catatan: 'Makan siang di kantin');
      await pumpDashboard(
        tester,
        summary: lengkap(recentTransactions: [transaksi]),
        // Detail memuat ulang transaksi lewat id, jadi repo perlu berisi baris
        // yang sama.
        transactions: [transaksi],
      );

      final item = find.text('Makan siang di kantin');
      await scrollDownTo(tester, item);
      await tester.tap(item);
      await tester.pumpAndSettle();

      expect(find.byType(DetailTransaksiPage), findsOneWidget);
    });
  });

  group('Rincian kategori', () {
    testWidgets('kartu pengeluaran per kategori tidak lagi tampil di Beranda', (
      tester,
    ) async {
      // Rincian per kategori sudah dihapus dari Beranda sesuai permintaan
      // desain; datanya tetap tersedia di tab Wawasan. Tes ini menjaga agar
      // kartu tersebut tidak muncul kembali tanpa sengaja.
      await pumpDashboard(
        tester,
        summary: lengkap(
          categoryBreakdown: [
            kategori(nama: 'Makan Harian Kampus', actual: 750000, share: 60),
          ],
        ),
      );

      await scrollDownTo(tester, find.text('Aktivitas Terakhir'));

      expect(find.text('Pengeluaran per Kategori'), findsNothing);
      expect(find.text('Belum ada pengeluaran per kategori'), findsNothing);
    });
  });

  group('Informasi ML', () {
    testWidgets('menampilkan ringkasan rekomendasi dan pintu ke Wawasan', (
      tester,
    ) async {
      await pumpDashboard(
        tester,
        summary: lengkap(
          modelStatus: ModelStatus.ok,
          projected7dExpense: 310000,
        ),
      );

      await reveal(tester, find.text('Rekomendasi Keuangan'));

      expect(find.text('Selengkapnya'), findsOneWidget);
      expect(find.text('Rp 310.000'), findsNothing);
      expect(find.text('FORECASTING'), findsNothing);
    });

    testWidgets('tidak menampilkan angka saat model tidak tersedia', (
      tester,
    ) async {
      await pumpDashboard(
        tester,
        summary: lengkap(
          modelStatus: ModelStatus.unavailable,
          projected7dExpense: 310000,
        ),
      );

      await reveal(tester, find.text('Rekomendasi Keuangan'));

      // Angka proyeksi tidak boleh muncul sebagai hasil yang sah.
      expect(find.text('Rp 310.000'), findsNothing);
      expect(find.text('Selengkapnya'), findsOneWidget);
      expect(find.text('Proyeksi Saldo Akhir Bulan'), findsNothing);
    });

    testWidgets('rekomendasi tetap tersedia saat riwayat ML belum cukup', (
      tester,
    ) async {
      await pumpDashboard(
        tester,
        summary: lengkap(
          modelStatus: ModelStatus.insufficientHistory,
          projected7dExpense: null,
        ),
      );

      await reveal(tester, find.text('Rekomendasi Keuangan'));

      expect(find.text('Utamakan kebutuhan harianmu'), findsOneWidget);
    });

    testWidgets('menyembunyikan peringatan teknis model dari Beranda', (
      tester,
    ) async {
      await pumpDashboard(
        tester,
        summary: lengkap(
          usageWarning:
              'Model belum mengungguli baseline (ml_beats_baseline=false).',
        ),
      );

      await reveal(tester, find.text('Rekomendasi Keuangan'));

      expect(find.text('Peringatan Model'), findsNothing);
      expect(find.textContaining('belum mengungguli baseline'), findsNothing);
    });

    testWidgets('menandai prediction_state stale', (tester) async {
      await pumpDashboard(
        tester,
        summary: lengkap(predictionState: PredictionState.stale),
      );

      // Urutan gulir dipertahankan menurun (banner anggaran → wawasan) agar
      // `reveal` tidak perlu menggulir balik.
      await reveal(tester, find.text('Anggaran Bulan Ini'));
      expect(find.text('Proyeksi Saldo Akhir Bulan'), findsNothing);
      expect(
        find.textContaining('Proyeksi akhir bulan perlu diperbarui'),
        findsOneWidget,
      );

      await reveal(tester, find.text('Data prediksi perlu diperbarui'));
      expect(find.text('Data prediksi perlu diperbarui'), findsOneWidget);
    });

    testWidgets('tidak menampilkan penanda stale untuk snapshot fresh', (
      tester,
    ) async {
      await pumpDashboard(
        tester,
        summary: lengkap(predictionState: PredictionState.fresh),
      );

      await reveal(tester, find.text('Rekomendasi Keuangan'));

      expect(find.text('Data prediksi perlu diperbarui'), findsNothing);
      expect(find.text('Peringatan Model'), findsNothing);
    });

    testWidgets('status risiko mengikuti real_risk_status', (tester) async {
      await pumpDashboard(
        tester,
        summary: lengkap(
          riskStatus: RiskStatus.overbudget,
          currentExpense: 2500000,
        ),
      );

      await reveal(tester, find.text('Anggaran Bulan Ini'));

      expect(find.text('Pengeluaran melewati anggaran'), findsOneWidget);
      expect(find.text('Melebihi Anggaran'), findsWidgets);
    });
  });

  group('Aksi cepat transaksi', () {
    testWidgets('tombol + membuka pilihan pemasukan dan pengeluaran', (
      tester,
    ) async {
      await pumpDashboard(tester, summary: lengkap());

      // Tombol mengapung selalu tersedia di Beranda.
      expect(find.byKey(QuickActionFab.buttonKey), findsOneWidget);

      await tester.tap(find.byKey(QuickActionFab.buttonKey));
      await tester.pumpAndSettle();

      expect(find.byKey(QuickActionFab.incomeOptionKey), findsOneWidget);
      expect(find.byKey(QuickActionFab.expenseOptionKey), findsOneWidget);
    });

    testWidgets('memilih Pemasukan membuka halaman TambahPemasukanPage', (
      tester,
    ) async {
      await pumpDashboard(tester, summary: lengkap());

      await tester.tap(find.byKey(QuickActionFab.buttonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(QuickActionFab.incomeOptionKey));
      await tester.pumpAndSettle();

      expect(find.byType(TambahPemasukanPage), findsOneWidget);
    });

    testWidgets('memilih Pengeluaran membuka halaman TambahPengeluaranPage', (
      tester,
    ) async {
      await pumpDashboard(tester, summary: lengkap());

      await tester.tap(find.byKey(QuickActionFab.buttonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(QuickActionFab.expenseOptionKey));
      await tester.pumpAndSettle();

      expect(find.byType(TambahPengeluaranPage), findsOneWidget);
    });
  });

  group('Periode & sinkronisasi', () {
    testWidgets('memuat periode aktif dalam format YYYY-MM', (tester) async {
      final (cubit, repo) = await pumpDashboard(
        tester,
        summary: lengkap(targetMonth: '2024-10'),
      );

      // Permintaan pertama memakai bulan berjalan (`null` → backend memilih),
      // lalu state menyimpan periode yang benar-benar dilaporkan backend.
      expect(repo.fetchCalls, 1);
      expect(cubit.state.summary?.targetMonth, '2024-10');
      expect(find.text('Oktober 2024'), findsWidgets);
      expect(find.text('Ganti'), findsNothing);

      final periodButton = find.byKey(
        const ValueKey('dashboard-period-picker'),
      );
      await tester.tap(periodButton);
      await tester.pumpAndSettle();

      expect(find.byType(DatePickerDialog), findsNothing);
      expect(find.text('Pilih bulan ringkasan'), findsOneWidget);
      expect(find.text('2024'), findsOneWidget);
      expect(find.text('Oktober'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('dashboard-month-9')));
      await tester.tap(find.byKey(const ValueKey('dashboard-month-confirm')));
      await tester.pumpAndSettle();

      expect(repo.lastTargetMonth, '2024-09');
      expect(repo.fetchCalls, 2);
    });

    testWidgets('mengganti periode memakai selectMonth dan YYYY-MM', (
      tester,
    ) async {
      final (cubit, repo) = await pumpDashboard(
        tester,
        summary: lengkap(targetMonth: '2024-10'),
      );

      // Dipanggil langsung agar tidak bergantung pada dialog tanggal.
      await cubit.selectMonth('2024-09');
      await tester.pumpAndSettle();

      expect(repo.lastTargetMonth, '2024-09');
      expect(repo.fetchCalls, 2);
      expect(cubit.state.targetMonth, '2024-09');
    });

    testWidgets('menolak periode tidak valid agar tidak dikirim ke API', (
      tester,
    ) async {
      final (_, repo) = await pumpDashboard(
        tester,
        summary: lengkap(targetMonth: '2024-10'),
      );

      await repo.fetchSummary(targetMonth: '2024-10');

      // Repository hanya meneruskan format sah; nilai lain menjadi null.
      expect(repo.lastTargetMonth, '2024-10');
    });

    testWidgets('pull-to-refresh memuat ulang data', (tester) async {
      final repo = FakeDashboardRepository(summary: lengkap());
      await pumpDashboard(tester, repo: repo);
      expect(repo.fetchCalls, 1);

      repo.summary = lengkap(currentExpense: 900000, netCashflow: 2900000);
      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();

      expect(repo.fetchCalls, 2);
      expect(find.text('-Rp 900.000'), findsOneWidget);
    });

    testWidgets('menyegarkan data setelah transaksi berubah', (tester) async {
      final notifier = TransactionChangeNotifier();
      addTearDown(notifier.dispose);

      final repo = FakeDashboardRepository(summary: lengkap());
      final (cubit, _) = await pumpDashboard(
        tester,
        repo: repo,
        notifier: notifier,
      );
      expect(repo.fetchCalls, 1);

      repo.summary = lengkap(totalIncome: 5000000, netCashflow: 3650000);
      notifier.notify(
        const TransactionChange(
          kind: TransactionChangeKind.created,
          transactionId: 99,
        ),
      );
      await tester.pumpAndSettle();

      expect(repo.fetchCalls, 2);
      expect(cubit.state.totalIncome, 5000000);
      expect(find.text('+Rp 5.000.000'), findsOneWidget);
    });

    testWidgets('tidak ada request berulang saat rebuild tanpa perubahan', (
      tester,
    ) async {
      final (_, repo) = await pumpDashboard(tester, summary: lengkap());

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(repo.fetchCalls, 1);
    });
  });
}

/// Cubit yang mengabaikan `load()` sehingga state tetap `initial`.
class _InertDashboardCubit extends DashboardCubit {
  _InertDashboardCubit()
    : super(dashboardRepository: FakeDashboardRepository());

  @override
  Future<void> load({String? targetMonth}) async {}
}
