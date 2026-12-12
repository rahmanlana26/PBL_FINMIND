import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/theme/app_theme.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/budget_prediction.dart';
import 'package:finmind/presentation/bloc/budget/budget_change.dart';
import 'package:finmind/presentation/bloc/budget/budget_cubit.dart';
import 'package:finmind/presentation/choses_mode/pages/anggaran_page.dart';

import 'support/fake_repositories.dart';

/// Tes widget `AnggaranPage` ↔ `BudgetCubit` ↔ backend.
///
/// Semua angka berasal dari `FakeBudgetRepository`, sehingga tes sekaligus
/// membuktikan tidak ada data dummy maupun nilai cadangan saat backend gagal
/// atau kosong.
void main() {
  // ── Data uji ────────────────────────────────────────────────────────────

  /// Satu baris `category_predictions.breakdown`.
  Map<String, dynamic> breakdownRow({
    required String kategori,
    required double actual,
    required double predicted,
    double share = 0,
  }) => {
    'kategori': kategori,
    'actual_expense': actual,
    'predicted_expense': predicted,
    'share_percent': share,
  };

  /// Anggaran uji lengkap dengan rincian kategori.
  ///
  /// Nilai default: batas 2.000.000, realisasi 1.350.000 (67,5%), sisa nyata
  /// 650.000, proyeksi saldo akhir 500.000 — sengaja berbeda agar tertukar
  /// langsung ketahuan.
  BudgetPrediction budget({
    int id = 5,
    String periodeBulan = '2024-10',
    double monthlyBudget = 2000000,
    double currentExpense = 1350000,
    double realRemainingBudget = 650000,
    double projectedEndBalance = 500000,
    double mlPredictedExpense = 1500000,
    RiskStatus riskStatus = RiskStatus.safe,
    ModelStatus modelStatus = ModelStatus.ok,
    PredictionState predictionState = PredictionState.fresh,
    String? usageWarning,
    double? lowerBound = 1300000,
    double? upperBound = 1800000,
    bool withCategories = true,
  }) => FakeModels.budget(
    id: id,
    periodeBulan: periodeBulan,
    monthlyBudget: monthlyBudget,
    currentExpense: currentExpense,
    realRemainingBudget: realRemainingBudget,
    projectedEndBalance: projectedEndBalance,
    mlPredictedExpense: mlPredictedExpense,
    riskStatus: riskStatus,
    modelStatus: modelStatus,
    predictionState: predictionState,
    usageWarning: usageWarning,
    lowerBound: lowerBound,
    upperBound: upperBound,
    historyDays: 45,
    transactionCount: 32,
    asOfDate: '2024-10-29',
    amountsConsistent: true,
    categoryPredictions: withCategories
        ? FakeModels.categoryPredictions([
            breakdownRow(
              kategori: 'Makanan & Minuman',
              actual: 850000,
              predicted: 900000,
              share: 62.96,
            ),
            breakdownRow(
              kategori: 'Transportasi',
              actual: 500000,
              predicted: 600000,
              share: 37.04,
            ),
          ])
        : const {},
  );

  // ── Harness ─────────────────────────────────────────────────────────────

  /// Menyiapkan halaman dengan `BudgetCubit` yang memakai repository palsu.
  ///
  /// [settle] `false` dipakai untuk mengamati keadaan loading: pemanggil harus
  /// menyelesaikan `gate` sendiri lalu `pump` lagi.
  Future<(BudgetCubit, FakeBudgetRepository)> pumpPage(
    WidgetTester tester, {
    FakeBudgetRepository? repo,
    ApiException? error,
    List<BudgetPrediction>? budgets,
    BudgetChangeNotifier? budgetChangeNotifier,
    Future<void>? initialLoadGate,
    bool settle = true,
    Size size = const Size(390, 844),
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final fakeRepo =
        repo ??
        FakeBudgetRepository(budgets: budgets ?? [budget()], fetchError: error);
    final cubit = BudgetCubit(
      budgetRepository: fakeRepo,
      budgetChangeNotifier: budgetChangeNotifier,
    );
    addTearDown(cubit.close);

    await tester.pumpWidget(
      BlocProvider<BudgetCubit>.value(
        value: cubit,
        child: MediaQuery(
          data: MediaQueryData(size: size),
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AnggaranPage(),
          ),
        ),
      ),
    );

    if (initialLoadGate != null) {
      await initialLoadGate;
    }
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
    return (cubit, fakeRepo);
  }

  /// Menggulir daftar sampai [finder] terlihat.
  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  /// Menggulir sampai [finder] terlihat lalu mengetuknya.
  Future<void> revealAndTap(WidgetTester tester, Finder finder) async {
    await reveal(tester, finder);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  // ── 1. Data berhasil dimuat ─────────────────────────────────────────────

  group('Pemuatan data', () {
    testWidgets('menampilkan data anggaran setelah berhasil dimuat', (
      tester,
    ) async {
      final (cubit, repo) = await pumpPage(tester);

      expect(repo.fetchAllCalls, 1);
      expect(cubit.state.hasData, isTrue);
      expect(find.text('Rencana Anggaran'), findsOneWidget);
      expect(find.text('Anggaran Bulanan'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('anggaran-summary-card')),
        findsOneWidget,
      );
    });

    testWidgets('memuat data satu kali saja saat halaman dibangun ulang', (
      tester,
    ) async {
      final (_, repo) = await pumpPage(tester);
      await tester.pumpAndSettle();

      expect(repo.fetchAllCalls, 1);
    });
  });

  // ── 2. Loading state ────────────────────────────────────────────────────

  group('Loading state', () {
    testWidgets('menampilkan indikator saat pemuatan pertama', (tester) async {
      final gate = Completer<void>();
      final repo = FakeBudgetRepository(budgets: [budget()])
        ..fetchGate = gate.future;

      await pumpPage(tester, repo: repo, settle: false);
      await tester.pump();

      expect(find.text('Memuat anggaran'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsWidgets);

      gate.complete();
      await tester.pumpAndSettle();

      expect(find.text('Memuat anggaran'), findsNothing);
      expect(
        find.byKey(const ValueKey('anggaran-summary-card')),
        findsOneWidget,
      );
    });
  });

  // ── 3. Error & retry ────────────────────────────────────────────────────

  group('Error dan retry', () {
    testWidgets('menampilkan pesan error saat backend gagal', (tester) async {
      final (cubit, _) = await pumpPage(tester, error: kNetworkError);

      expect(cubit.state.hasError, isTrue);
      expect(find.text('Anggaran belum bisa dimuat'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
      // Tidak ada angka dummy sebagai fallback.
      expect(find.byKey(const ValueKey('anggaran-summary-card')), findsNothing);
    });

    testWidgets('retry memuat ulang dan menampilkan data', (tester) async {
      final repo = FakeBudgetRepository(fetchError: kNetworkError);
      final (cubit, _) = await pumpPage(tester, repo: repo);

      expect(cubit.state.hasError, isTrue);

      repo
        ..fetchError = null
        ..budgets = [budget()];
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(repo.fetchAllCalls, 2);
      expect(cubit.state.hasData, isTrue);
      expect(
        find.byKey(const ValueKey('anggaran-summary-card')),
        findsOneWidget,
      );
    });

    testWidgets('error validasi backend tampil apa adanya', (tester) async {
      await pumpPage(tester, error: kValidationError);

      expect(find.textContaining('Nominal harus lebih dari nol'), findsWidgets);
    });
  });

  // ── 4. Empty state ──────────────────────────────────────────────────────

  group('Empty state', () {
    testWidgets('riwayat kosong menampilkan CTA membuat anggaran', (
      tester,
    ) async {
      await pumpPage(tester, budgets: []);

      expect(
        find.byKey(const ValueKey('anggaran-empty-state')),
        findsOneWidget,
      );
      expect(find.text('Buat Anggaran'), findsOneWidget);
      expect(find.byKey(const ValueKey('anggaran-summary-card')), findsNothing);
    });

    testWidgets('periode tanpa batas anggaran menampilkan empty state', (
      tester,
    ) async {
      await pumpPage(
        tester,
        budgets: [budget(monthlyBudget: 0, currentExpense: 0)],
      );

      expect(
        find.byKey(const ValueKey('anggaran-empty-state')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('anggaran-summary-card')), findsNothing);
    });
  });

  // ── 5–8. Anggaran bulanan, realisasi, sisa, proyeksi ────────────────────

  group('Anggaran bulanan dan angka utama', () {
    testWidgets('menampilkan batas anggaran bulanan dari backend', (
      tester,
    ) async {
      await pumpPage(tester);

      final value = tester.widget<Text>(
        find.byKey(const ValueKey('anggaran-monthly-budget-value')),
      );
      expect(value.data, 'Rp 2.000.000');
    });

    testWidgets('menampilkan realisasi pengeluaran dari backend', (
      tester,
    ) async {
      await pumpPage(tester);

      final row = find.byKey(const ValueKey('anggaran-current-expense-row'));
      await reveal(tester, row);
      expect(row, findsOneWidget);
      expect(find.textContaining('Realisasi Rp 1.350.000'), findsOneWidget);
    });

    testWidgets('menampilkan sisa anggaran nyata dari backend', (tester) async {
      await pumpPage(tester);

      final row = find.byKey(const ValueKey('anggaran-remaining-row'));
      await reveal(tester, row);
      expect(row, findsOneWidget);
      expect(find.textContaining('Sisa anggaran Rp 650.000'), findsOneWidget);
    });

    testWidgets('sisa anggaran dan proyeksi saldo tidak tertukar', (
      tester,
    ) async {
      await pumpPage(tester);

      final remainingRow = find.byKey(const ValueKey('anggaran-remaining-row'));
      final projection = find.byKey(
        const ValueKey('anggaran-projected-end-balance-value'),
      );
      await reveal(tester, remainingRow);

      expect(remainingRow, findsOneWidget);
      expect(projection, findsOneWidget);

      // Sisa = 650.000, proyeksi saldo akhir = 500.000 — dua angka berbeda.
      expect(find.textContaining('Sisa anggaran Rp 650.000'), findsOneWidget);
      expect(tester.widget<Text>(projection).data, 'Rp 500.000');
      expect(
        find.descendant(
          of: remainingRow,
          matching: find.textContaining('Rp 500.000'),
        ),
        findsNothing,
      );
    });

    testWidgets('menampilkan persentase pemakaian dan status risiko', (
      tester,
    ) async {
      await pumpPage(tester);

      expect(find.text('67.5% terpakai'), findsOneWidget);
      expect(find.text('Aman'), findsWidgets);

      final bar = tester.widget<LinearProgressIndicator>(
        find.byKey(const ValueKey('anggaran-utilization-bar')),
      );
      expect(bar.value, closeTo(0.675, 0.001));
    });

    testWidgets('risiko overbudget memakai label backend', (tester) async {
      await pumpPage(
        tester,
        budgets: [
          budget(
            monthlyBudget: 2000000,
            currentExpense: 2400000,
            realRemainingBudget: -400000,
            riskStatus: RiskStatus.overbudget,
          ),
        ],
      );

      expect(find.textContaining('Melebihi Anggaran'), findsWidgets);
      await reveal(tester, find.byKey(const ValueKey('anggaran-remaining-row')));
      expect(find.textContaining('Kelebihan -Rp 400.000'), findsOneWidget);
    });
  });

  // ── 9. Rincian kategori ─────────────────────────────────────────────────

  group('Rincian pengeluaran per kategori', () {
    testWidgets('menampilkan baris kategori dari breakdown backend', (
      tester,
    ) async {
      await pumpPage(tester);

      // Bagian kategori berada di bawah layar; gulir dulu agar widget dibangun.
      await reveal(
        tester,
        find.byKey(const ValueKey('anggaran-category-row-Transportasi')),
      );

      expect(
        find.byKey(const ValueKey('anggaran-category-section')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('anggaran-category-row-Makanan & Minuman')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('anggaran-category-row-Transportasi')),
        findsOneWidget,
      );
    });

    testWidgets('label kategori menyebut pengeluaran, bukan batas anggaran', (
      tester,
    ) async {
      await pumpPage(tester);
      await reveal(tester, find.text('Pengeluaran per Kategori'));

      expect(find.text('Pengeluaran per Kategori'), findsOneWidget);
      expect(
        find.text('Realisasi & estimasi kategori, bukan batas anggaran'),
        findsOneWidget,
      );
      expect(find.textContaining('Batas: '), findsNothing);
    });

    testWidgets('menampilkan realisasi, porsi, dan estimasi kategori', (
      tester,
    ) async {
      await pumpPage(tester);

      final row = find.byKey(
        const ValueKey('anggaran-category-row-Makanan & Minuman'),
      );
      await reveal(tester, row);

      expect(
        find.descendant(of: row, matching: find.text('Rp 850.000')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: row,
          matching: find.text('Realisasi • 63.0% dari total'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.text('est. Rp 900.000')),
        findsOneWidget,
      );
    });

    testWidgets('total realisasi kategori ditampilkan', (tester) async {
      await pumpPage(tester);
      await reveal(
        tester,
        find.byKey(const ValueKey('anggaran-category-actual-total')),
      );

      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('anggaran-category-actual-total')),
            )
            .data,
        'Rp 1.350.000',
      );
    });

    testWidgets('breakdown kosong menampilkan keterangan, bukan angka nol', (
      tester,
    ) async {
      await pumpPage(tester, budgets: [budget(withCategories: false)]);
      await reveal(
        tester,
        find.byKey(const ValueKey('anggaran-category-empty')),
      );

      expect(
        find.byKey(const ValueKey('anggaran-category-empty')),
        findsOneWidget,
      );
      expect(
        find.text('Belum ada pengeluaran per kategori pada periode ini.'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('anggaran-category-actual-total')),
        findsNothing,
      );
    });
  });

  // ── 10–12. Status model, prediction_state, usage_warning ────────────────

  group('Status prediksi dan risiko ML', () {
    testWidgets('model OK menampilkan chip status dan angka proyeksi', (
      tester,
    ) async {
      await pumpPage(tester);

      final chip = find.byKey(const ValueKey('anggaran-model-status-chip'));
      expect(chip, findsOneWidget);
      expect(
        find.descendant(of: chip, matching: find.text('Model aktif')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('anggaran-projected-end-balance-value')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('anggaran-projection-unavailable')),
        findsNothing,
      );
    });

    testWidgets('model tidak tersedia menyembunyikan proyeksi + penjelasan', (
      tester,
    ) async {
      await pumpPage(
        tester,
        budgets: [budget(modelStatus: ModelStatus.unavailable)],
      );

      expect(
        find.byKey(const ValueKey('anggaran-projected-end-balance-value')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('anggaran-projection-unavailable')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Layanan prediksi tidak dapat dihubungi'),
        findsOneWidget,
      );
    });

    testWidgets('riwayat belum cukup memakai pesan 28 hari', (tester) async {
      await pumpPage(
        tester,
        budgets: [budget(modelStatus: ModelStatus.insufficientHistory)],
      );

      expect(
        find.byKey(const ValueKey('anggaran-projection-unavailable')),
        findsOneWidget,
      );
      expect(find.textContaining('28 hari'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('anggaran-projected-end-balance-value')),
        findsNothing,
      );
    });

    testWidgets('prediction_state stale menampilkan penanda dan disclaimer', (
      tester,
    ) async {
      await pumpPage(
        tester,
        budgets: [budget(predictionState: PredictionState.stale)],
      );

      final stateLabel = find.byKey(
        const ValueKey('anggaran-prediction-state-label'),
      );
      expect(stateLabel, findsOneWidget);
      expect(
        tester.widget<Text>(stateLabel).data,
        'Status prediksi: Perlu diperbarui',
      );
      // Proyeksi basi disembunyikan.
      expect(
        find.byKey(const ValueKey('anggaran-projected-end-balance-value')),
        findsNothing,
      );
      expect(find.textContaining('usang'), findsOneWidget);
    });

    testWidgets('snapshot fresh menampilkan status Terbaru tanpa disclaimer', (
      tester,
    ) async {
      await pumpPage(tester);

      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('anggaran-prediction-state-label')),
            )
            .data,
        'Status prediksi: Terbaru',
      );
      expect(
        find.byKey(const ValueKey('anggaran-projection-disclaimer')),
        findsNothing,
      );
    });

    testWidgets('usage_warning dari backend wajib tampil', (tester) async {
      await pumpPage(
        tester,
        budgets: [
          budget(usageWarning: 'Model belum mengalahkan baseline sederhana.'),
        ],
      );

      final warning = find.byKey(const ValueKey('anggaran-usage-warning'));
      expect(warning, findsOneWidget);
      expect(
        find.descendant(
          of: warning,
          matching: find.text('Model belum mengalahkan baseline sederhana.'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('tanpa usage_warning tidak ada kotak peringatan', (
      tester,
    ) async {
      await pumpPage(tester);

      expect(
        find.byKey(const ValueKey('anggaran-usage-warning')),
        findsNothing,
      );
    });

    testWidgets('interval keyakinan ditampilkan saat kedua batas ada', (
      tester,
    ) async {
      await pumpPage(tester);

      final interval = find.byKey(const ValueKey('anggaran-interval-label'));
      expect(interval, findsOneWidget);
      expect(
        tester.widget<Text>(interval).data,
        'Rentang keyakinan: Rp 1.300.000 – Rp 1.800.000',
      );
    });
  });

  // ── 13. Pemilihan bulan ─────────────────────────────────────────────────

  group('Pemilihan bulan', () {
    testWidgets('pemilih bulan hanya berisi periode yang tersedia', (
      tester,
    ) async {
      await pumpPage(
        tester,
        budgets: [
          budget(periodeBulan: '2024-10'),
          budget(id: 6, periodeBulan: '2024-09'),
        ],
      );

      await tester.tap(find.byKey(const ValueKey('anggaran-month-picker')));
      await tester.pumpAndSettle();

      expect(find.text('Oktober 2024'), findsWidgets);
      expect(find.text('September 2024'), findsOneWidget);
      expect(find.text('Agustus 2024'), findsNothing);
    });

    testWidgets('memilih bulan lain memuat periode tersebut', (tester) async {
      final repo = FakeBudgetRepository(
        budgets: [
          budget(periodeBulan: '2024-10'),
          budget(
            id: 6,
            periodeBulan: '2024-09',
            monthlyBudget: 1800000,
            currentExpense: 900000,
            realRemainingBudget: 900000,
            projectedEndBalance: 900000,
          ),
        ],
      );
      final (cubit, _) = await pumpPage(tester, repo: repo);

      await tester.tap(find.byKey(const ValueKey('anggaran-month-picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('September 2024').last);
      await tester.pumpAndSettle();

      expect(cubit.state.activeMonth, '2024-09');
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('anggaran-monthly-budget-value')),
            )
            .data,
        'Rp 1.800.000',
      );
    });

    testWidgets('memilih periode tersimpan tidak memanggil server lagi', (
      tester,
    ) async {
      final repo = FakeBudgetRepository(
        budgets: [
          budget(periodeBulan: '2024-10'),
          budget(id: 6, periodeBulan: '2024-09'),
        ],
      );
      final (_, fakeRepo) = await pumpPage(tester, repo: repo);

      await tester.tap(find.byKey(const ValueKey('anggaran-month-picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('September 2024').last);
      await tester.pumpAndSettle();

      expect(fakeRepo.fetchByMonthCalls, 0);
      expect(fakeRepo.fetchAllCalls, 1);
    });
  });

  // ── 14–17. Form tambah/ubah, validasi, double submit ────────────────────

  group('Form anggaran', () {
    testWidgets('membuat anggaran baru memakai POST lalu me-refresh', (
      tester,
    ) async {
      final (cubit, repo) = await pumpPage(tester, budgets: []);

      await revealAndTap(tester, find.text('Buat Anggaran'));
      // Riwayat kosong: periode default adalah bulan berjalan (`YYYY-MM`).
      final currentMonth = DatePeriod.currentApiMonth();
      expect(
        find.text(
          'Buat Anggaran ${DatePeriod.monthLabel(currentMonth, long: true)}',
        ),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const ValueKey('anggaran-form-amount-field')),
        '2500000',
      );
      await revealAndTap(tester, find.text('Simpan Anggaran'));

      expect(repo.upsertCalls, 1);
      expect(repo.updateCalls, 0);
      // Nominal dikirim sebagai angka, bukan string rupiah.
      expect(repo.lastMonthlyBudget, 2500000);
      // Periode selalu YYYY-MM.
      expect(repo.lastPeriodeBulan, currentMonth);
      // Data dimuat ulang setelah simpan.
      expect(repo.fetchAllCalls, 2);
      expect(cubit.state.findByMonth(currentMonth)?.monthlyBudget, 2500000);
      // Form tertutup.
      expect(
        find.byKey(const ValueKey('anggaran-form-amount-field')),
        findsNothing,
      );
    });

    testWidgets('mengubah anggaran memakai PUT, bukan POST', (tester) async {
      final (cubit, repo) = await pumpPage(tester);

      await revealAndTap(
        tester,
        find.byKey(const ValueKey('anggaran-edit-budget-button')),
      );
      expect(find.text('Ubah Anggaran Oktober 2024'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('anggaran-form-amount-field')),
        '1750000',
      );
      await revealAndTap(tester, find.text('Simpan Perubahan'));

      expect(repo.updateCalls, 1);
      expect(repo.upsertCalls, 0);
      expect(repo.lastMonthlyBudget, 1750000);
      expect(repo.lastPeriodeBulan, '2024-10');
      expect(repo.fetchAllCalls, 2);
      expect(cubit.state.findByMonth('2024-10')?.monthlyBudget, 1750000);
    });

    testWidgets('nominal nol ditolak tanpa memanggil backend', (tester) async {
      final (_, repo) = await pumpPage(tester);

      await revealAndTap(
        tester,
        find.byKey(const ValueKey('anggaran-edit-budget-button')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('anggaran-form-amount-field')),
        '0',
      );
      await revealAndTap(tester, find.text('Simpan Perubahan'));

      expect(
        find.text('Masukkan nominal anggaran lebih besar dari nol.'),
        findsOneWidget,
      );
      expect(repo.updateCalls, 0);
      expect(repo.upsertCalls, 0);
      // Form tetap terbuka agar pengguna dapat memperbaiki.
      expect(
        find.byKey(const ValueKey('anggaran-form-amount-field')),
        findsOneWidget,
      );
    });

    testWidgets('nominal kosong ditolak tanpa memanggil backend', (
      tester,
    ) async {
      final (_, repo) = await pumpPage(tester);

      await revealAndTap(
        tester,
        find.byKey(const ValueKey('anggaran-edit-budget-button')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('anggaran-form-amount-field')),
        '   ',
      );
      await revealAndTap(tester, find.text('Simpan Perubahan'));

      expect(
        find.text('Masukkan nominal anggaran lebih besar dari nol.'),
        findsOneWidget,
      );
      expect(repo.updateCalls, 0);
    });

    testWidgets('nominal bertitik ribuan diurai menjadi angka', (tester) async {
      final (_, repo) = await pumpPage(tester);

      await revealAndTap(
        tester,
        find.byKey(const ValueKey('anggaran-edit-budget-button')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('anggaran-form-amount-field')),
        '2.750.000',
      );
      await revealAndTap(tester, find.text('Simpan Perubahan'));

      expect(repo.lastMonthlyBudget, 2750000);
    });

    testWidgets('penyimpanan ganda diabaikan selama permintaan berjalan', (
      tester,
    ) async {
      final gate = Completer<void>();
      final repo = FakeBudgetRepository()..writeGate = gate.future;
      final (cubit, fakeRepo) = await pumpPage(tester, repo: repo);

      await revealAndTap(
        tester,
        find.byKey(const ValueKey('anggaran-edit-budget-button')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('anggaran-form-amount-field')),
        '1750000',
      );

      // Ketuk sekali; permintaan belum selesai karena `writeGate` ditahan.
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pump();
      await tester.pump();

      expect(cubit.state.isSubmitting, isTrue);
      expect(find.text('Menyimpan...'), findsOneWidget);

      // Ketukan kedua diabaikan: tombol nonaktif & form menjaga `_isSaving`.
      await tester.tap(find.text('Menyimpan...'), warnIfMissed: false);
      await tester.pump();
      expect(fakeRepo.updateCalls, 1);

      gate.complete();
      await tester.pumpAndSettle();

      expect(fakeRepo.updateCalls, 1);
      expect(cubit.state.isSubmitting, isFalse);
    });

    testWidgets('tombol simpan menampilkan status Menyimpan', (tester) async {
      final gate = Completer<void>();
      final repo = FakeBudgetRepository()..writeGate = gate.future;
      await pumpPage(tester, repo: repo);

      await revealAndTap(
        tester,
        find.byKey(const ValueKey('anggaran-edit-budget-button')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('anggaran-form-amount-field')),
        '1750000',
      );
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Menyimpan...'), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Menyimpan...'), findsNothing);
    });
  });

  // ── 18. Timeout / kegagalan ML ──────────────────────────────────────────

  group('Kegagalan ML dan timeout', () {
    testWidgets('timeout saat simpan menampilkan pesan tanpa crash', (
      tester,
    ) async {
      const timeoutError = ApiException(
        'Waktu tunggu habis.',
        type: ApiErrorType.timeout,
      );
      final repo = FakeBudgetRepository()..upsertError = timeoutError;
      await pumpPage(tester, repo: repo);

      await revealAndTap(
        tester,
        find.byKey(const ValueKey('anggaran-edit-budget-button')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('anggaran-form-amount-field')),
        '1750000',
      );
      await revealAndTap(tester, find.text('Simpan Perubahan'));

      // Pesan tampil di dalam form dan form tetap terbuka. SnackBar juga
      // menampilkan pesan yang sama, jadi cakupan pencarian dipersempit ke form.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('anggaran-form-amount-field')),
          matching: find.textContaining('Waktu tunggu habis'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('anggaran-form-amount-field')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('ML tidak tersedia saat simpan tidak membuat aplikasi crash', (
      tester,
    ) async {
      const mlError = ApiException(
        'Layanan prediksi tidak dapat dihubungi.',
        type: ApiErrorType.server,
        statusCode: 503,
      );
      final repo = FakeBudgetRepository()..upsertError = mlError;
      await pumpPage(tester, repo: repo);

      await revealAndTap(
        tester,
        find.byKey(const ValueKey('anggaran-edit-budget-button')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('anggaran-form-amount-field')),
        '1750000',
      );
      await revealAndTap(tester, find.text('Simpan Perubahan'));

      expect(
        find.textContaining('Layanan prediksi tidak dapat dihubungi'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      // Data lama tetap tampil; tidak ada angka dummy pengganti.
      expect(
        find.byKey(const ValueKey('anggaran-summary-card')),
        findsOneWidget,
      );
    });

    testWidgets('gagal simpan tidak mengubah data yang sudah tampil', (
      tester,
    ) async {
      final repo = FakeBudgetRepository()..upsertError = kNetworkError;
      final (cubit, _) = await pumpPage(tester, repo: repo);

      await revealAndTap(
        tester,
        find.byKey(const ValueKey('anggaran-edit-budget-button')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('anggaran-form-amount-field')),
        '1750000',
      );
      await revealAndTap(tester, find.text('Simpan Perubahan'));

      expect(cubit.state.isSubmitting, isFalse);
      expect(cubit.state.findByMonth('2024-10')?.monthlyBudget, 2000000);
    });
  });

  // ── 19–20. Refresh & sinkronisasi dashboard (Bagian G) ──────────────────

  group('Refresh dan sinkronisasi dashboard', () {
    testWidgets('pull-to-refresh memuat ulang anggaran', (tester) async {
      final (cubit, repo) = await pumpPage(tester);

      repo.budgets = [budget(monthlyBudget: 3000000, currentExpense: 500000)];

      await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();

      expect(repo.fetchAllCalls, 2);
      expect(cubit.state.monthlyBudget, 3000000);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('anggaran-monthly-budget-value')),
            )
            .data,
        'Rp 3.000.000',
      );
    });

    testWidgets('mengubah anggaran memancarkan BudgetChange updated', (
      tester,
    ) async {
      final notifier = BudgetChangeNotifier();
      addTearDown(notifier.dispose);
      final changes = <BudgetChange>[];
      final sub = notifier.stream.listen(changes.add);
      addTearDown(sub.cancel);

      final repo = FakeBudgetRepository();
      await pumpPage(tester, repo: repo, budgetChangeNotifier: notifier);

      await revealAndTap(
        tester,
        find.byKey(const ValueKey('anggaran-edit-budget-button')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('anggaran-form-amount-field')),
        '1750000',
      );
      await revealAndTap(tester, find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(changes, hasLength(1));
      expect(changes.single.kind, BudgetChangeKind.updated);
      expect(changes.single.periodeBulan, '2024-10');
    });

    testWidgets('membuat anggaran memancarkan BudgetChange created', (
      tester,
    ) async {
      final notifier = BudgetChangeNotifier();
      addTearDown(notifier.dispose);
      final changes = <BudgetChange>[];
      final sub = notifier.stream.listen(changes.add);
      addTearDown(sub.cancel);

      final repo = FakeBudgetRepository(budgets: []);
      await pumpPage(tester, repo: repo, budgetChangeNotifier: notifier);

      await revealAndTap(tester, find.text('Buat Anggaran'));
      await tester.enterText(
        find.byKey(const ValueKey('anggaran-form-amount-field')),
        '2500000',
      );
      await revealAndTap(tester, find.text('Simpan Anggaran'));
      await tester.pumpAndSettle();

      expect(changes, hasLength(1));
      expect(changes.single.kind, BudgetChangeKind.created);
    });

    testWidgets('simpan yang gagal tidak memancarkan BudgetChange', (
      tester,
    ) async {
      final notifier = BudgetChangeNotifier();
      addTearDown(notifier.dispose);
      final changes = <BudgetChange>[];
      final sub = notifier.stream.listen(changes.add);
      addTearDown(sub.cancel);

      final repo = FakeBudgetRepository()..upsertError = kNetworkError;
      await pumpPage(tester, repo: repo, budgetChangeNotifier: notifier);

      await revealAndTap(
        tester,
        find.byKey(const ValueKey('anggaran-edit-budget-button')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('anggaran-form-amount-field')),
        '1750000',
      );
      await revealAndTap(tester, find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(changes, isEmpty);
    });
  });
}
