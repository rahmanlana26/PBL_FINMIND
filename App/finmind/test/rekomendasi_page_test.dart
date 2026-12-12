import 'package:finmind/presentation/bloc/spending_pattern/spending_pattern_cubit.dart';

import 'spending_pattern_test.dart' show FakeSpendingRepository;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/theme/app_theme.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/budget_prediction.dart';
import 'package:finmind/data/models/dashboard_summary.dart';
import 'package:finmind/data/models/ml_prediction.dart';
import 'package:finmind/presentation/bloc/budget/budget_cubit.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:finmind/presentation/bloc/ml/ml_cubit.dart';
import 'package:finmind/presentation/choses_mode/pages/rekomendasi_keuangan_page.dart';

import 'support/fake_repositories.dart';

/// Tes widget `RekomendasiKeuanganPage` ↔ `DashboardCubit` + `MlCubit` +
/// `BudgetCubit` ↔ backend.
///
/// Semua angka berasal dari repository palsu, sehingga tes ini sekaligus
/// membuktikan tidak ada skor, penghematan, atau batas anggaran kategori yang
/// dikarang di sisi Flutter.
void main() {
  // ── Data uji ────────────────────────────────────────────────────────────

  /// Baris `category_breakdown` pada ringkasan dashboard (bentuk **list**).
  CategoryPredictionItem row({
    required String kategori,
    required double actual,
    double predicted = 0,
    double share = 0,
  }) => CategoryPredictionItem(
    kategori: kategori,
    actualExpense: actual,
    predictedExpense: predicted,
    sharePercent: share,
  );

  /// Ringkasan dashboard uji.
  ///
  /// Nilai default: anggaran 2.000.000, realisasi 1.350.000 (67,5%), sisa nyata
  /// 650.000 — sengaja berbeda dari angka proyeksi agar tertukar langsung
  /// ketahuan.
  DashboardSummary summary({
    double monthlyBudget = 2000000,
    double currentExpense = 1350000,
    RiskStatus riskStatus = RiskStatus.safe,
    RiskStatus? realRiskStatus,
    String? usageWarning,
    List<CategoryPredictionItem> categoryBreakdown = const [],
    int historyDays = 0,
    int transactionCount = 0,
  }) => DashboardSummary(
    targetMonth: '2024-10',
    totalIncome: 3800000,
    currentExpense: currentExpense,
    netCashflow: 3800000 - currentExpense,
    monthlyBudget: monthlyBudget,
    realRemainingBudget: monthlyBudget - currentExpense,
    mlPredictedExpense: 1500000,
    projectedEndBalance: 500000,
    actualUtilizationPct: monthlyBudget <= 0
        ? 0
        : (currentExpense / monthlyBudget) * 100,
    projectedUtilizationPct: 75,
    riskStatus: riskStatus,
    realRiskStatus: realRiskStatus ?? riskStatus,
    mlMode: 'linear',
    usageWarning: usageWarning,
    historyDays: historyDays,
    transactionCount: transactionCount,
    categoryBreakdown: categoryBreakdown,
  );

  /// Rincian kategori bawaan untuk tes.
  List<CategoryPredictionItem> defaultCategories() => [
    row(kategori: 'Makanan & Minuman', actual: 600000, share: 44.4),
    row(kategori: 'Transportasi', actual: 450000, share: 33.3),
    row(kategori: 'Hiburan', actual: 300000, share: 22.3),
  ];

  // ── Harness ─────────────────────────────────────────────────────────────

  /// Menyiapkan halaman dengan ketiga cubit memakai repository palsu.
  ///
  /// [settle] `false` dipakai untuk mengamati keadaan loading: pemanggil harus
  /// menyelesaikan gate sendiri lalu `pump` lagi.
  Future<
    ({
      DashboardCubit dashboard,
      MlCubit ml,
      FakeDashboardRepository dashboardRepo,
      FakeMlRepository mlRepo,
    })
  >
  pumpPage(
    WidgetTester tester, {
    DashboardSummary? dashboardSummary,
    MlPrediction? prediction,
    List<BudgetPrediction>? budgets,
    ApiException? dashboardError,
    ApiException? mlError,
    Completer<void>? dashboardGate,
    Completer<void>? mlGate,
    bool settle = true,
    Size size = const Size(390, 844),
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final dashboardRepo = FakeDashboardRepository(
      summary: dashboardSummary,
      fetchError: dashboardError,
    );
    if (dashboardGate != null) dashboardRepo.fetchGate = dashboardGate.future;

    final mlRepo = FakeMlRepository(
      prediction: prediction,
      fetchError: mlError,
    );
    if (mlGate != null) mlRepo.fetchGate = mlGate;

    final dashboardCubit = DashboardCubit(dashboardRepository: dashboardRepo);
    final mlCubit = MlCubit(mlRepository: mlRepo);
    final budgetCubit = BudgetCubit(
      budgetRepository: FakeBudgetRepository(budgets: budgets ?? const []),
    );
    addTearDown(dashboardCubit.close);
    addTearDown(mlCubit.close);
    addTearDown(budgetCubit.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<SpendingPatternCubit>(
            create: (_) =>
                SpendingPatternCubit(repository: FakeSpendingRepository()),
          ),
          BlocProvider<DashboardCubit>.value(value: dashboardCubit),
          BlocProvider<MlCubit>.value(value: mlCubit),
          BlocProvider<BudgetCubit>.value(value: budgetCubit),
        ],
        child: MediaQuery(
          data: MediaQueryData(size: size),
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const RekomendasiKeuanganPage(),
          ),
        ),
      ),
    );

    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }

    return (
      dashboard: dashboardCubit,
      ml: mlCubit,
      dashboardRepo: dashboardRepo,
      mlRepo: mlRepo,
    );
  }

  /// Menggulir daftar sampai [finder] terlihat.
  ///
  /// Bila kartu sudah terbangun (mis. setelah gulir sebelumnya), `dragUntilVisible`
  /// akan gagal karena `scrollUntilVisible` memanggil `element` pada finder yang
  /// belum tentu tunggal. Karena itu gulir hanya dilakukan saat belum terlihat.
  Future<void> reveal(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isNotEmpty) {
      await tester.ensureVisible(finder.first);
      await tester.pumpAndSettle();
      return;
    }
    await tester.dragUntilVisible(
      finder,
      find.byType(Scrollable).first,
      const Offset(0, -260),
    );
    await tester.pumpAndSettle();
  }

  // ── 1. Data berhasil dimuat ─────────────────────────────────────────────

  group('Pemuatan data', () {
    testWidgets('menampilkan ringkasan dan kartu setelah data dimuat', (
      tester,
    ) async {
      final ctx = await pumpPage(
        tester,
        dashboardSummary: summary(categoryBreakdown: defaultCategories()),
        prediction: FakeModels.mlPrediction(),
      );

      expect(ctx.dashboardRepo.fetchCalls, 1);
      expect(ctx.mlRepo.fetchCalls, 1);
      expect(ctx.dashboard.state.hasData, isTrue);
      expect(find.text('Rekomendasi Keuangan'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('rekomendasi-summary-card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('rekomendasi-monthly-budget-value')),
        findsOneWidget,
      );
    });

    testWidgets('memuat data satu kali saja saat halaman dibangun ulang', (
      tester,
    ) async {
      final ctx = await pumpPage(
        tester,
        dashboardSummary: summary(),
        prediction: FakeModels.mlPrediction(),
      );
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();

      expect(ctx.dashboardRepo.fetchCalls, 1);
      expect(ctx.mlRepo.fetchCalls, 1);
    });

    testWidgets('tidak memanggil POST /api/ml/predict otomatis', (
      tester,
    ) async {
      final ctx = await pumpPage(
        tester,
        dashboardSummary: summary(),
        prediction: FakeModels.mlPrediction(),
      );

      expect(ctx.mlRepo.predictCalls, 0);
      expect(ctx.mlRepo.fetchCalls, 1);
    });
  });

  // ── 20. Loading state ───────────────────────────────────────────────────

  group('Loading state', () {
    testWidgets('menampilkan indikator saat pemuatan pertama', (tester) async {
      final gate = Completer<void>();
      await pumpPage(
        tester,
        dashboardSummary: summary(),
        prediction: FakeModels.mlPrediction(),
        dashboardGate: gate,
        mlGate: Completer<void>(),
        settle: false,
      );
      await tester.pump();

      expect(find.byKey(const ValueKey('rekomendasi-loading')), findsOneWidget);
      expect(find.text('Menyusun rekomendasi'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsWidgets);

      gate.complete();
      await tester.pump();
    });
  });

  // ── 21. Error state & retry ─────────────────────────────────────────────

  group('Error dan retry', () {
    testWidgets('menampilkan pesan error saat backend gagal', (tester) async {
      final ctx = await pumpPage(
        tester,
        dashboardError: kNetworkError,
        mlError: kNetworkError,
      );

      expect(ctx.dashboard.state.hasError, isTrue);
      expect(find.text('Rekomendasi belum bisa dimuat'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
      // Tidak ada kartu angka dummy sebagai fallback.
      expect(
        find.byKey(const ValueKey('rekomendasi-summary-card')),
        findsNothing,
      );
    });

    testWidgets('retry memuat ulang dan menampilkan data', (tester) async {
      final ctx = await pumpPage(
        tester,
        dashboardError: kNetworkError,
        mlError: kNetworkError,
      );

      expect(find.text('Rekomendasi belum bisa dimuat'), findsOneWidget);

      ctx.dashboardRepo
        ..fetchError = null
        ..summary = summary(categoryBreakdown: defaultCategories());
      ctx.mlRepo
        ..fetchError = null
        ..prediction = FakeModels.mlPrediction();

      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(ctx.dashboardRepo.fetchCalls, 2);
      expect(
        find.byKey(const ValueKey('rekomendasi-summary-card')),
        findsOneWidget,
      );
    });

    testWidgets('error validasi backend tampil apa adanya', (tester) async {
      await pumpPage(
        tester,
        dashboardError: kValidationError,
        mlError: kValidationError,
      );

      expect(find.textContaining('Nominal harus lebih dari nol'), findsWidgets);
    });
  });

  // ── 22. Empty state ─────────────────────────────────────────────────────

  group('Empty state', () {
    testWidgets('ringkasan kosong tidak mengarang kartu apa pun', (
      tester,
    ) async {
      // Anggaran nol dan realisasi nol: backend tidak mengirim angka berarti,
      // sehingga halaman hanya menampilkan kartu ringkasan tanpa kartu rekomendasi.
      await pumpPage(
        tester,
        dashboardSummary: summary(monthlyBudget: 0, currentExpense: 0),
      );

      expect(
        find.byKey(const ValueKey('rekomendasi-summary-card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('rekomendasi-item-topCategory')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('rekomendasi-item-riskStatus')),
        findsNothing,
      );
      // Kartu prediksi tetap muncul karena `FakeMlRepository` mengirim snapshot
      // bawaan; yang penting tidak ada kartu kategori/risiko tanpa angka nyata.
      expect(
        find.byKey(const ValueKey('rekomendasi-item-prediction')),
        findsOneWidget,
      );
    });

    testWidgets('tanpa cubit menampilkan keadaan kosong yang jujur', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RekomendasiKeuanganPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('rekomendasi-no-cubit')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });

  // ── 4–7. Status risiko & sisa anggaran pada UI ─────────────────────────

  group('Status risiko pada kartu', () {
    testWidgets('risiko aman menampilkan chip Aman', (tester) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(
          currentExpense: 1350000,
          categoryBreakdown: defaultCategories(),
        ),
        prediction: FakeModels.mlPrediction(),
      );

      expect(
        find.byKey(const ValueKey('rekomendasi-risk-chip')),
        findsOneWidget,
      );
      expect(find.text('Aman'), findsWidgets);
    });

    testWidgets('risiko warning menampilkan chip Waspada', (tester) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(
          currentExpense: 1800000,
          realRiskStatus: RiskStatus.warning,
          categoryBreakdown: defaultCategories(),
        ),
        prediction: FakeModels.mlPrediction(riskStatus: RiskStatus.warning),
      );

      expect(find.text('Waspada'), findsWidgets);
      final card = find.byKey(const ValueKey('rekomendasi-item-riskStatus'));
      await reveal(tester, card);
      expect(card, findsOneWidget);
    });

    testWidgets('risiko overbudget menampilkan chip Melebihi Anggaran', (
      tester,
    ) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(
          monthlyBudget: 1000000,
          currentExpense: 1300000,
          realRiskStatus: RiskStatus.overbudget,
          categoryBreakdown: defaultCategories(),
        ),
        prediction: FakeModels.mlPrediction(riskStatus: RiskStatus.overbudget),
      );

      expect(find.text('Melebihi Anggaran'), findsWidgets);
      expect(find.text('-Rp 300.000'), findsWidgets);
    });

    testWidgets('sisa anggaran memakai real_remaining_budget', (tester) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(
          monthlyBudget: 2000000,
          currentExpense: 1350000,
        ),
        prediction: FakeModels.mlPrediction(),
      );

      expect(
        find.byKey(const ValueKey('rekomendasi-remaining-card')),
        findsOneWidget,
      );
      expect(find.text('Rp 650.000'), findsWidgets);
    });

    testWidgets('tanpa anggaran menampilkan tanda pisah, bukan nol', (
      tester,
    ) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(monthlyBudget: 0, currentExpense: 500000),
      );

      expect(find.text('—'), findsWidgets);
      expect(find.text('Anggaran bulan ini belum diatur'), findsOneWidget);
    });
  });

  // ── 8–19. Status ML & prediksi pada UI ─────────────────────────────────

  group('Status ML pada kartu', () {
    testWidgets('model ok menampilkan estimasi akhir bulan', (tester) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(categoryBreakdown: defaultCategories()),
        prediction: FakeModels.mlPrediction(modelStatus: ModelStatus.ok),
      );

      final card = find.byKey(const ValueKey('rekomendasi-item-prediction'));
      await reveal(tester, card);
      expect(find.text('Estimasi Akhir Bulan'), findsOneWidget);
      expect(find.text('Rp 1.500.000'), findsWidgets);
    });

    testWidgets('riwayat belum cukup menampilkan alasan, bukan angka', (
      tester,
    ) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(categoryBreakdown: defaultCategories()),
        prediction: FakeModels.mlPrediction(
          modelStatus: ModelStatus.insufficientHistory,
        ),
      );

      final card = find.byKey(const ValueKey('rekomendasi-item-prediction'));
      await reveal(tester, card);
      expect(find.text('Proyeksi Belum Tersedia'), findsOneWidget);
      expect(find.text('Riwayat belum cukup'), findsOneWidget);
    });

    testWidgets('ml tidak tersedia menampilkan alasan layanan', (tester) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(categoryBreakdown: defaultCategories()),
        prediction: FakeModels.mlPrediction(
          modelStatus: ModelStatus.unavailable,
        ),
      );

      final card = find.byKey(const ValueKey('rekomendasi-item-prediction'));
      await reveal(tester, card);
      expect(find.text('Model tidak tersedia'), findsOneWidget);
    });

    testWidgets('ml dinonaktifkan menampilkan alasan konfigurasi', (
      tester,
    ) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(categoryBreakdown: defaultCategories()),
        prediction: FakeModels.mlPrediction(modelStatus: ModelStatus.disabled),
      );

      final card = find.byKey(const ValueKey('rekomendasi-item-prediction'));
      await reveal(tester, card);
      expect(find.text('Model dinonaktifkan'), findsOneWidget);
    });

    testWidgets('ml input tidak valid menampilkan alasan data', (tester) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(categoryBreakdown: defaultCategories()),
        prediction: FakeModels.mlPrediction(
          modelStatus: ModelStatus.invalidInput,
        ),
      );

      final card = find.byKey(const ValueKey('rekomendasi-item-prediction'));
      await reveal(tester, card);
      expect(find.text('Data belum valid'), findsOneWidget);
    });

    testWidgets('snapshot stale menampilkan disclaimer perbarui', (
      tester,
    ) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(categoryBreakdown: defaultCategories()),
        prediction: FakeModels.mlPrediction(
          predictionState: PredictionState.stale,
        ),
      );

      final card = find.byKey(const ValueKey('rekomendasi-item-prediction'));
      await reveal(tester, card);
      expect(find.text('Prediksi Perlu Diperbarui'), findsOneWidget);
      expect(find.text('Usang'), findsOneWidget);
    });

    testWidgets('snapshot fresh menampilkan estimasi tanpa disclaimer', (
      tester,
    ) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(categoryBreakdown: defaultCategories()),
        prediction: FakeModels.mlPrediction(
          predictionState: PredictionState.fresh,
        ),
      );

      final card = find.byKey(const ValueKey('rekomendasi-item-prediction'));
      await reveal(tester, card);
      expect(find.text('Estimasi Akhir Bulan'), findsOneWidget);
      expect(find.text('Prediksi Perlu Diperbarui'), findsNothing);
    });

    testWidgets('usage warning ditampilkan apa adanya', (tester) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(categoryBreakdown: defaultCategories()),
        prediction: FakeModels.mlPrediction(
          usageWarning: 'Model belum mengalahkan baseline.',
        ),
      );

      final card = find.byKey(const ValueKey('rekomendasi-item-dataQuality'));
      await reveal(tester, card);
      expect(find.textContaining('belum mengalahkan baseline'), findsOneWidget);
    });
  });

  // ── 23–24. Tidak ada dummy & tidak ada duplikat ────────────────────────

  group('Tidak ada data dummy', () {
    testWidgets('tidak menampilkan skor, penghematan, atau tips karangan', (
      tester,
    ) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(
          currentExpense: 1350000,
          categoryBreakdown: defaultCategories(),
          usageWarning: 'Peringatan.',
        ),
        prediction: FakeModels.mlPrediction(),
      );

      // Nilai-nilai dummy lama harus benar-benar hilang.
      expect(find.text('82'), findsNothing);
      expect(find.text('/100'), findsNothing);
      expect(find.text('Sehat & Terkendali'), findsNothing);
      expect(find.text('Potensi Hemat'), findsNothing);
      expect(find.text('Rp 195.000'), findsNothing);
      expect(find.text('4 dari 5'), findsNothing);
      expect(find.text('Target terpenuhi'), findsNothing);
      expect(find.text('68% Rekan'), findsNothing);
      expect(find.text('TIP KOMUNITAS MAHASISWA'), findsNothing);
      expect(find.text('Optimalkan Belanja Makan Siang'), findsNothing);
      expect(find.text('Manfaatkan Fasilitas WiFi Kampus'), findsNothing);
      expect(find.text('Alokasi Dana Darurat Mingguan'), findsNothing);
    });

    testWidgets('tidak ada tombol aksi tanpa endpoint pendukung', (
      tester,
    ) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(categoryBreakdown: defaultCategories()),
        prediction: FakeModels.mlPrediction(),
      );

      expect(find.text('Telah Diterapkan'), findsNothing);
      expect(find.textContaining('Terapkan Batas Harian'), findsNothing);
      expect(find.textContaining('Buat Kantong Tabungan'), findsNothing);
      expect(find.textContaining('Ingatkan saat Tiba'), findsNothing);
    });

    testWidgets('tidak ada kartu duplikat dan jumlah badge sesuai', (
      tester,
    ) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(
          categoryBreakdown: defaultCategories(),
          usageWarning: 'Peringatan dashboard.',
        ),
        prediction: FakeModels.mlPrediction(
          categoryPredictions: FakeModels.mlCategoryPredictions(),
          usageWarning: 'Peringatan prediksi.',
        ),
      );

      // Setiap jenis kartu muncul tepat satu kali. `ListView` bersifat lazy,
      // sehingga daftar digulir bertahap; keberadaan dicatat per jenis (bukan
      // per frame) agar kartu yang bertahan di layar tidak terhitung ganda.
      const ids = [
        'spending',
        'budgetUtilization',
        'riskStatus',
        'topCategory',
        'prediction',
        'dataQuality',
      ];
      final seen = <String>{};
      final list = find.byType(Scrollable).first;
      for (var i = 0; i < 14; i++) {
        for (final id in ids) {
          if (find
              .byKey(ValueKey('rekomendasi-item-$id'))
              .evaluate()
              .isNotEmpty) {
            seen.add(id);
          }
        }
        await tester.drag(list, const Offset(0, -200));
        await tester.pumpAndSettle();
      }
      expect(seen, containsAll(ids));

      // Tidak ada kartu yang benar-benar terduplikasi pada satu frame.
      for (final id in ids) {
        expect(
          find.byKey(ValueKey('rekomendasi-item-$id')).evaluate().length,
          lessThanOrEqualTo(1),
          reason: 'kartu $id tidak boleh ganda',
        );
      }
    });

    testWidgets('kategori terbesar memakai realisasi backend', (tester) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(categoryBreakdown: defaultCategories()),
      );

      final card = find.byKey(const ValueKey('rekomendasi-item-topCategory'));
      await reveal(tester, card);
      expect(find.text('Pengeluaran Terbesar'), findsOneWidget);
      expect(find.text('Makanan & Minuman'), findsWidgets);
      expect(find.text('44.4%'), findsWidgets);
    });
  });

  // ── Navigasi yang benar-benar berfungsi ────────────────────────────────

  group('Navigasi', () {
    testWidgets('banner forecasting membuka Expense Forecasting', (
      tester,
    ) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(categoryBreakdown: defaultCategories()),
        prediction: FakeModels.mlPrediction(),
      );

      final banner = find.byKey(const ValueKey('rekomendasi-open-forecasting'));
      await tester.tap(banner);
      await tester.pumpAndSettle();

      expect(find.text('Expense Forecasting'), findsWidgets);
    });

    testWidgets('banner pola konsumsi membuka Pola Konsumsi', (tester) async {
      await pumpPage(
        tester,
        dashboardSummary: summary(categoryBreakdown: defaultCategories()),
        prediction: FakeModels.mlPrediction(),
      );

      final banner = find.byKey(
        const ValueKey('rekomendasi-open-pola-konsumsi'),
      );
      await tester.tap(banner);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Pola Konsumsi'), findsWidgets);
    });
  });
}
