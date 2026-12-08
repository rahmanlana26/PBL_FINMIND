import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finmind/common/widgets/button/basic_app_button.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/common/widgets/scaffold_with_navbar.dart';
import 'package:finmind/common/widgets/state_view.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/budget_prediction.dart';
import 'package:finmind/presentation/bloc/budget/budget_cubit.dart';
import 'package:finmind/presentation/bloc/budget/budget_state.dart';
import 'package:finmind/presentation/helpers/anggaran_view.dart';

import 'rekomendasi_keuangan_page.dart';

/// Halaman Anggaran (Rencana Anggaran) FinMind.
///
/// Seluruh angka berasal dari [BudgetCubit] (`GET /api/budgets` lewat
/// `BudgetRepository`) — tidak ada data dummy maupun nilai cadangan saat
/// backend gagal atau kosong. Backend hanya menyimpan **satu**
/// `monthly_budget` per periode `YYYY-MM`, sehingga halaman ini menampilkan
/// anggaran bulanan (bukan lima anggaran per kategori seperti desain lama).
///
/// Rincian per kategori diambil dari `category_predictions.breakdown`, yang
/// berisi **realisasi** dan **estimasi** pengeluaran kategori — bukan batas
/// anggaran kategori. Label UI mengikuti fakta tersebut.
///
/// Cubit dibaca dari `context` (disediakan `AppDependencies`). Bila tidak ada
/// `BudgetCubit` di atas widget — mis. pada tes yang hanya menguji tata letak —
/// halaman tetap dapat dibangun dan menampilkan keadaan kosong yang jujur.
class AnggaranPage extends StatefulWidget {
  const AnggaranPage({super.key});

  @override
  State<AnggaranPage> createState() => _AnggaranPageState();
}

class _AnggaranPageState extends State<AnggaranPage> {
  static const int _currentIndex = 2; // Tab Anggaran aktif

  /// Periode yang sedang dilihat (`YYYY-MM`); `null` berarti bulan berjalan.
  ///
  /// Disimpan di widget agar header tetap menampilkan bulan pilihan pengguna
  /// meski cubit belum selesai memuat atau balasan server belum tiba.
  String? _selectedMonth;

  /// Mencegah permintaan awal berulang setiap kali tab dibuka kembali.
  bool _hasRequestedInitialLoad = false;

  @override
  void initState() {
    super.initState();
    // Dijadwalkan setelah frame pertama agar `emit` dari cubit tidak terjadi
    // saat widget tree masih dibangun.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _hasRequestedInitialLoad) return;
      _hasRequestedInitialLoad = true;
      final cubit = context.read<BudgetCubit?>();
      if (cubit == null) return;
      if (cubit.state.status == BudgetStatus.initial) {
        unawaited(cubit.load());
      }
    });
  }

  // ── Periode aktif ──────────────────────────────────────────────────────

  /// Bulan yang benar-benar ditampilkan: pilihan pengguna bila ada, jika tidak
  /// periode aktif cubit, jika tidak bulan berjalan.
  String _resolveActiveMonth(BudgetState? state) {
    final selected = _selectedMonth;
    if (AnggaranView.isValidApiMonth(selected)) return selected!.trim();
    final active = state?.activeBudget?.periodeBulan;
    if (AnggaranView.isValidApiMonth(active)) return active!.trim();
    final explicit = state?.activeMonth;
    if (AnggaranView.isValidApiMonth(explicit)) return explicit!.trim();
    return DatePeriod.currentApiMonth();
  }

  Future<void> _selectMonth(String month) async {
    if (!AnggaranView.isValidApiMonth(month)) return;
    setState(() => _selectedMonth = month.trim());
    await context.read<BudgetCubit?>()?.selectMonth(month.trim());
  }

  Future<void> _retry() async {
    final cubit = context.read<BudgetCubit?>();
    if (cubit == null) return;
    await cubit.load();
    if (!mounted) return;
    final month = _selectedMonth;
    if (AnggaranView.isValidApiMonth(month)) {
      await cubit.selectMonth(month!.trim());
    }
  }

  Future<void> _refresh() async {
    await context.read<BudgetCubit?>()?.refresh();
  }

  void _openRekomendasi() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RekomendasiKeuanganPage()),
    );
  }

  // ── Bangun tampilan ────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BudgetCubit?>()?.state;
    final activeBudget = state?.activeBudget;
    final horizontalPad = AppConstants.responsiveHorizontalPadding(
      MediaQuery.sizeOf(context).width,
    );

    return ScaffoldWithNavBar(
      currentIndex: _currentIndex,
      backgroundColor: AppColors.background,
      appBar: FinMindAppBar(
        badgeText: AppConstants.defaultSemesterBadge,
        hasUnreadNotification: state?.error != null,
        onNotificationTap: () {
          final error = state?.error;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                error?.message ?? 'Tidak ada pemberitahuan anggaran baru.',
              ),
            ),
          );
        },
      ),
      body: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          scrollbars: false,
          dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse},
        ),
        child: RefreshIndicator(
          onRefresh: _refresh,
          color: AppColors.primaryNavy,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: ClampingScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(
              horizontalPad,
              8.0,
              horizontalPad,
              AppConstants.bottomScrollPadding,
            ),
            children: _buildBody(state, activeBudget),
          ),
        ),
      ),
    );
  }

  /// Memilih isi halaman sesuai status [BudgetState] (Bagian H).
  List<Widget> _buildBody(BudgetState? state, BudgetPrediction? activeBudget) {
    final activeMonth = _resolveActiveMonth(state);

    // Cubit tidak tersedia (mis. tes tata letak tanpa provider).
    if (state == null) {
      return [
        _buildHeader(activeMonth, isBusy: false),
        const SizedBox(height: 14),
        const StateView.empty(
          title: 'Anggaran belum tersedia',
          message:
              'Data anggaran dimuat dari server. Hubungkan akun Anda untuk '
              'melihat dan mengatur anggaran bulanan.',
          icon: Icons.savings_outlined,
        ),
      ];
    }

    final isFirstLoad = state.isLoading && state.budgets.isEmpty;
    if (isFirstLoad) {
      return [
        _buildHeader(activeMonth, isBusy: true),
        const SizedBox(height: 14),
        const StateView.loading(
          title: 'Memuat anggaran',
          message: 'Mengambil data anggaran dari server...',
        ),
      ];
    }

    if (state.hasError) {
      return [
        _buildHeader(activeMonth, isBusy: false),
        const SizedBox(height: 14),
        StateView.error(
          title: 'Anggaran belum bisa dimuat',
          message: state.error?.message ?? 'Periksa koneksi lalu coba lagi.',
          onRetry: _retry,
        ),
      ];
    }

    // Riwayat kosong: backend belum punya anggaran sama sekali.
    if (state.budgets.isEmpty) {
      return [
        _buildHeader(activeMonth, isBusy: false),
        const SizedBox(height: 14),
        _buildEmptyState(activeMonth),
        const SizedBox(height: 16),
        _buildRekomendasiButton(),
      ];
    }

    // Periode dipilih tetapi belum punya anggaran.
    final isMissingBudget = activeBudget == null || activeBudget.hasNoBudget;
    return [
      _buildHeader(activeMonth, isBusy: state.isLoading),
      if (state.error != null) ...[
        const SizedBox(height: 10),
        _buildInlineError(state.error!.message),
      ],
      const SizedBox(height: 14),
      if (isMissingBudget) ...[
        _buildEmptyState(activeMonth),
      ] else ...[
        _buildMonthlyBudgetCard(activeBudget, state),
        const SizedBox(height: 14),
        _buildPredictionCard(activeBudget),
        const SizedBox(height: 18),
        _buildCategorySection(activeBudget),
        const SizedBox(height: 18),
        _buildHistorySection(state, activeMonth),
      ],
      const SizedBox(height: 16),
      _buildRekomendasiButton(),
    ];
  }

  // ── Header & pemilih periode (Bagian F) ────────────────────────────────

  /// Judul halaman + pemilih bulan.
  ///
  /// Label bulan berasal dari periode yang benar-benar dipakai untuk request
  /// (`YYYY-MM`), lalu diterjemahkan [DatePeriod.monthLabel] agar mudah dibaca.
  Widget _buildHeader(String activeMonth, {required bool isBusy}) {
    final label = DatePeriod.monthLabel(activeMonth, long: true);
    final isCurrent = activeMonth == DatePeriod.currentApiMonth();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Rencana Anggaran',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isCurrent
                    ? 'Kontrol pengeluaran bulan ini agar hemat & terarah'
                    : 'Riwayat anggaran $label',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        _buildMonthPicker(activeMonth, isBusy: isBusy),
      ],
    );
  }

  /// Tombol pemilih bulan dengan menu seluruh periode yang tersedia.
  Widget _buildMonthPicker(String activeMonth, {required bool isBusy}) {
    final state = context.read<BudgetCubit?>()?.state;
    final options = AnggaranView.monthOptions(
      state?.budgets ?? const <BudgetPrediction>[],
      extra: activeMonth,
    );

    return PopupMenuButton<String>(
      key: const ValueKey('anggaran-month-picker'),
      tooltip: 'Pilih periode anggaran',
      enabled: !isBusy,
      initialValue: activeMonth,
      onSelected: (value) => unawaited(_selectMonth(value)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      itemBuilder: (context) => [
        for (final month in options)
          PopupMenuItem<String>(
            value: month,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    DatePeriod.monthLabel(month, long: true),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: month == activeMonth
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: month == activeMonth
                          ? AppColors.primaryNavy
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                if (month == activeMonth)
                  const Icon(
                    Icons.check,
                    size: 15,
                    color: AppColors.primaryNavy,
                  ),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.lightBlueBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.primarySoft),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.calendar_today_outlined,
              size: 13,
              color: AppColors.stepIndicator,
            ),
            const SizedBox(width: 5),
            Text(
              DatePeriod.monthLabel(activeMonth),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.stepIndicator,
              ),
            ),
            const SizedBox(width: 2),
            const Icon(
              Icons.arrow_drop_down,
              size: 16,
              color: AppColors.stepIndicator,
            ),
          ],
        ),
      ),
    );
  }

  // ── Kartu anggaran bulanan (Bagian B) ──────────────────────────────────

  /// Kartu utama: batas anggaran, realisasi, sisa nyata, dan risiko.
  ///
  /// `real_remaining_budget` dan `projected_end_balance` sengaja ditampilkan
  /// pada baris terpisah dengan label berbeda: yang pertama adalah sisa uang
  /// nyata (`monthly_budget - current_expense`), yang kedua adalah proyeksi
  /// saldo akhir bulan dari model — hanya muncul bila model tersedia.
  Widget _buildMonthlyBudgetCard(BudgetPrediction budget, BudgetState state) {
    final risk = AnggaranView.riskStatus(budget);
    final riskVariant = switch (risk) {
      RiskStatus.safe => PillTagVariant.success,
      RiskStatus.warning => PillTagVariant.warning,
      RiskStatus.overbudget => PillTagVariant.danger,
    };
    final remaining = AnggaranView.realRemainingBudget(budget);

    return Container(
      key: const ValueKey('anggaran-summary-card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Anggaran Bulanan',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Satu batas untuk seluruh pengeluaran',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              PillTag(
                label: AnggaranView.riskLabel(budget),
                variant: riskVariant,
                fontSize: 10,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  formatRupiah(AnggaranView.monthlyBudget(budget)),
                  key: const ValueKey('anggaran-monthly-budget-value'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildEditBudgetButton(budget, state),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 10,
              child: LinearProgressIndicator(
                key: const ValueKey('anggaran-utilization-bar'),
                value: AnggaranView.utilizationFraction(budget),
                backgroundColor: AppColors.surfaceSecondary,
                valueColor: AlwaysStoppedAnimation<Color>(
                  AnggaranView.riskColor(budget),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${AnggaranView.utilizationLabel(budget)} terpakai',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AnggaranView.riskColor(budget),
            ),
          ),
          const SizedBox(height: 14),
          _buildValueRow(
            key: const ValueKey('anggaran-current-expense-row'),
            label: 'Realisasi pengeluaran',
            value: formatRupiah(AnggaranView.currentExpense(budget)),
            hint: 'Dihitung dari transaksi tercatat',
          ),
          const Divider(height: 18, color: AppColors.divider),
          _buildValueRow(
            key: const ValueKey('anggaran-remaining-row'),
            label: AnggaranView.remainingLabel(budget),
            value: formatRupiah(remaining),
            valueColor: remaining < 0
                ? AppColors.dangerDark
                : AppColors.primaryDark,
            hint: 'Anggaran dikurangi realisasi, tanpa angka prediksi',
          ),
        ],
      ),
    );
  }

  /// Baris label–nilai dengan keterangan kecil di bawah label.
  Widget _buildValueRow({
    Key? key,
    required String label,
    required String value,
    String? hint,
    Color? valueColor,
  }) {
    return Row(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              if (hint != null) ...[
                const SizedBox(height: 2),
                Text(
                  hint,
                  style: const TextStyle(
                    fontSize: 9.5,
                    height: 1.3,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: valueColor ?? AppColors.primaryDark,
          ),
        ),
      ],
    );
  }

  // ── Kartu prediksi & risiko (Bagian E) ─────────────────────────────────

  /// Kartu proyeksi model: estimasi akhir bulan, interval keyakinan, dan
  /// peringatan.
  ///
  /// Angka proyeksi **hanya** ditampilkan bila `model_status == OK` dan
  /// `prediction_state != stale` (lihat [AnggaranView.canShowProjection]).
  /// Selain itu kartu menampilkan alasan yang jelas, bukan angka karangan.
  Widget _buildPredictionCard(BudgetPrediction budget) {
    final prediction = AnggaranView.mlPredictedExpense(budget);
    final interval = AnggaranView.intervalLabel(budget);
    final disclaimer = AnggaranView.projectionDisclaimer(budget);
    final unavailable = AnggaranView.projectionUnavailableMessage(budget);
    final quality = AnggaranView.dataQualityNote(budget);
    final warning = AnggaranView.usageWarning(budget);
    final isStale = AnggaranView.isStale(budget);

    return Container(
      key: const ValueKey('anggaran-prediction-card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_graph_rounded,
                size: 17,
                color: AppColors.stepIndicator,
              ),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'Proyeksi Akhir Bulan',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              PillTag(
                key: const ValueKey('anggaran-model-status-chip'),
                label: AnggaranView.modelStatus(budget).label,
                variant: AnggaranView.projectionAvailable(budget)
                    ? PillTagVariant.info
                    : PillTagVariant.neutral,
                fontSize: 9.5,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Status prediksi: ${AnggaranView.predictionStateLabel(budget)}',
            key: const ValueKey('anggaran-prediction-state-label'),
            style: TextStyle(
              fontSize: 10.5,
              color: isStale ? AppColors.warningDark : AppColors.textSecondary,
              fontWeight: isStale ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
          const SizedBox(height: 12),
          ..._buildPredictionBody(
            budget,
            prediction: prediction,
            interval: interval,
            disclaimer: disclaimer,
            unavailable: unavailable,
          ),
          if (warning != null) ...[
            const SizedBox(height: 8),
            _buildNote(
              key: const ValueKey('anggaran-usage-warning'),
              text: warning,
              icon: Icons.warning_amber_rounded,
              color: AppColors.warningDark,
              background: AppColors.warningLight,
            ),
          ],
          if (quality != null) ...[
            const SizedBox(height: 10),
            Text(
              quality,
              style: const TextStyle(
                fontSize: 9.5,
                height: 1.35,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Isi kartu prediksi: angka proyeksi atau alasan ketidaktersediaan.
  List<Widget> _buildPredictionBody(
    BudgetPrediction budget, {
    required double? prediction,
    required String? interval,
    required String? disclaimer,
    required String unavailable,
  }) {
    if (prediction == null) {
      return [
        _buildNote(
          key: const ValueKey('anggaran-projection-unavailable'),
          text: unavailable,
          icon: Icons.info_outline_rounded,
          color: AppColors.info,
          background: AppColors.lightBlueBackground,
        ),
      ];
    }

    return [
      Text(
        formatRupiah(AnggaranView.projectedEndBalance(budget)),
        key: const ValueKey('anggaran-projected-end-balance-value'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: AppColors.primaryDark,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'Proyeksi saldo akhir • estimasi pengeluaran ${formatRupiah(prediction)}',
        style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
      ),
      if (interval != null) ...[
        const SizedBox(height: 8),
        Text(
          'Rentang keyakinan: $interval',
          key: const ValueKey('anggaran-interval-label'),
          style: const TextStyle(
            fontSize: 10.5,
            color: AppColors.textSecondary,
          ),
        ),
      ],
      if (disclaimer != null) ...[
        const SizedBox(height: 8),
        _buildNote(
          key: const ValueKey('anggaran-projection-disclaimer'),
          text: disclaimer,
          icon: Icons.info_outline_rounded,
          color: AppColors.info,
          background: AppColors.lightBlueBackground,
        ),
      ],
    ];
  }

  // ── Rincian pengeluaran per kategori (Bagian D) ────────────────────────

  /// Bagian rincian pengeluaran per kategori dari `category_predictions`.
  ///
  /// Label tegas menyebut **pengeluaran**, bukan "anggaran per kategori",
  /// karena backend tidak menyimpan batas anggaran per kategori. Daftar kosong
  /// ditampilkan sebagai keterangan, bukan angka nol karangan.
  Widget _buildCategorySection(BudgetPrediction budget) {
    final rows = AnggaranView.categoryRows(budget);
    final actualTotal = AnggaranView.categoryActualTotal(budget);
    final predictedTotal = AnggaranView.categoryPredictedTotal(budget);

    return Column(
      key: const ValueKey('anggaran-category-section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pengeluaran per Kategori',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Realisasi & estimasi kategori, bukan batas anggaran',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (rows.isNotEmpty)
              Text(
                formatRupiah(actualTotal),
                key: const ValueKey('anggaran-category-actual-total'),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDark,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (rows.isEmpty)
          _buildNote(
            key: const ValueKey('anggaran-category-empty'),
            text: 'Belum ada pengeluaran per kategori pada periode ini.',
            icon: Icons.pie_chart_outline_rounded,
            color: AppColors.textSecondary,
            background: AppColors.surfaceSecondary,
          )
        else ...[
          for (final row in rows) ...[
            _buildCategoryRow(budget, row),
            const SizedBox(height: 8),
          ],
          Text(
            'Total estimasi kategori: ${formatRupiah(predictedTotal)}',
            style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
          ),
        ],
      ],
    );
  }

  /// Satu baris kategori: ikon, nama, realisasi, porsi, dan estimasi.
  Widget _buildCategoryRow(BudgetPrediction budget, AnggaranCategoryRow row) {
    final share = AnggaranView.categoryShare(budget, row);

    return Container(
      key: ValueKey('anggaran-category-row-${row.kategori}'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: row.backgroundColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(row.icon, color: row.color, size: 17),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.kategori,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Realisasi • ${AnggaranView.categoryShareLabel(budget, row)} dari total',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatRupiah(row.actualExpense),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  if (row.hasPredictionGap) ...[
                    const SizedBox(height: 2),
                    Text(
                      'est. ${formatRupiah(row.predictedExpense)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: SizedBox(
              height: 5,
              child: LinearProgressIndicator(
                value: (share / 100).clamp(0.0, 1.0),
                backgroundColor: AppColors.surfaceSecondary,
                valueColor: AlwaysStoppedAnimation<Color>(row.color),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Riwayat periode (Bagian F) ─────────────────────────────────────────

  /// Daftar periode lain yang tersimpan, agar histori anggaran tetap terlihat.
  ///
  /// Baris periode aktif tidak diulang karena sudah ditampilkan kartu utama.
  Widget _buildHistorySection(BudgetState state, String activeMonth) {
    final others = state.budgets
        .where((b) => b.periodeBulan != activeMonth)
        .toList(growable: false);

    return Column(
      key: const ValueKey('anggaran-history-section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Riwayat Anggaran',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          others.isEmpty
              ? 'Belum ada periode lain yang tersimpan.'
              : '${others.length} periode lain tersimpan di server',
          style: const TextStyle(
            fontSize: 10.5,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 10),
        if (others.isEmpty)
          _buildNote(
            key: const ValueKey('anggaran-history-empty'),
            text:
                'Anggaran periode lain akan muncul di sini setelah Anda '
                'menyimpannya.',
            icon: Icons.history_rounded,
            color: AppColors.textSecondary,
            background: AppColors.surfaceSecondary,
          )
        else
          for (final budget in others) ...[
            _buildHistoryRow(budget),
            const SizedBox(height: 8),
          ],
      ],
    );
  }

  /// Satu baris riwayat: periode, anggaran, dan realisasi.
  Widget _buildHistoryRow(BudgetPrediction budget) {
    final variant = switch (AnggaranView.riskStatus(budget)) {
      RiskStatus.safe => PillTagVariant.success,
      RiskStatus.warning => PillTagVariant.warning,
      RiskStatus.overbudget => PillTagVariant.danger,
    };
    final hasBudget = !AnggaranView.hasNoBudget(budget);

    return InkWell(
      key: ValueKey('anggaran-history-row-${budget.periodeBulan}'),
      borderRadius: BorderRadius.circular(12),
      onTap: () => unawaited(_selectMonth(budget.periodeBulan)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AnggaranView.periodeLabel(budget),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hasBudget
                        ? 'Realisasi ${formatRupiah(AnggaranView.currentExpense(budget))}'
                        : 'Belum diatur',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  hasBudget
                      ? formatRupiah(AnggaranView.monthlyBudget(budget))
                      : '—',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 3),
                PillTag(
                  label: AnggaranView.riskLabel(budget),
                  variant: variant,
                  fontSize: 8.5,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 1,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Keadaan kosong, error inline, dan tombol ────────────────────────────

  /// Kotak catatan kecil berwarna untuk disclaimer/peringatan/kesalahan.
  Widget _buildNote({
    Key? key,
    required String text,
    required IconData icon,
    required Color color,
    required Color background,
  }) {
    return Container(
      key: key,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 10.5, height: 1.35, color: color),
            ),
          ),
        ],
      ),
    );
  }

  /// Anggaran tersimpan untuk [month], atau `null` bila belum ada.
  ///
  /// Baris dengan `monthly_budget <= 0` dianggap belum diatur sehingga form
  /// memakai `POST` (upsert) alih-alih `PUT`.
  BudgetPrediction? _activeBudgetFor(String month) {
    final state = context.read<BudgetCubit?>()?.state;
    final found = state?.findByMonth(month);
    if (found == null || found.hasNoBudget) return null;
    return found;
  }

  /// Tombol kecil untuk mengubah batas anggaran periode aktif.
  Widget _buildEditBudgetButton(BudgetPrediction budget, BudgetState state) {
    final isBusy = state.isSubmitting;
    return TextButton.icon(
      key: const ValueKey('anggaran-edit-budget-button'),
      onPressed: isBusy ? null : () => unawaited(_openBudgetForm(budget)),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        visualDensity: VisualDensity.compact,
        foregroundColor: AppColors.stepIndicator,
      ),
      icon: isBusy
          ? const SizedBox(
              width: 13,
              height: 13,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.edit_note, size: 17),
      label: Text(
        isBusy ? 'Menyimpan' : 'Ubah',
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  /// Keadaan kosong untuk periode tanpa anggaran, lengkap dengan CTA membuat.
  Widget _buildEmptyState(String activeMonth) {
    final label = DatePeriod.monthLabel(activeMonth, long: true);
    final existing = _activeBudgetFor(activeMonth);

    return StateView(
      key: const ValueKey('anggaran-empty-state'),
      type: StateViewType.empty,
      title: 'Belum ada anggaran $label',
      message:
          'Tetapkan satu batas anggaran bulanan agar FinMind dapat memantau '
          'pengeluaran dan risiko Anda.',
      icon: Icons.savings_outlined,
      actionLabel: existing == null ? 'Buat Anggaran' : 'Atur Anggaran',
      onAction: () => unawaited(_openBudgetForm(existing)),
    );
  }

  /// Pesan kesalahan ringkas saat data lama masih ditampilkan.
  Widget _buildInlineError(String message) {
    return _buildNote(
      key: const ValueKey('anggaran-inline-error'),
      text: message,
      icon: Icons.error_outline_rounded,
      color: AppColors.dangerDark,
      background: AppColors.dangerLight,
    );
  }

  // ── Form tambah & edit anggaran (Bagian C) ─────────────────────────────

  /// Membuka bottom sheet form anggaran.
  ///
  /// [existing] `null` berarti membuat anggaran baru (`POST /api/budgets`);
  /// selain itu batas anggaran diubah (`PUT /api/budgets/{YYYY-MM}`).
  ///
  /// Nominal dikirim sebagai **angka** ([BudgetPrediction.upsertJson] /
  /// [BudgetPrediction.updateJson]), bukan string rupiah, dan periode selalu
  /// berformat `YYYY-MM`.
  Future<void> _openBudgetForm(BudgetPrediction? existing) async {
    final cubit = context.read<BudgetCubit?>();
    if (cubit == null) {
      _showSnackBar('Anggaran belum dapat disimpan: sesi data belum siap.');
      return;
    }
    if (cubit.state.isSubmitting) return;

    final activeMonth = _resolveActiveMonth(cubit.state);
    final targetMonth =
        existing != null && AnggaranView.isValidApiMonth(existing.periodeBulan)
        ? existing.periodeBulan.trim()
        : activeMonth;
    final isEdit = existing != null && !existing.hasNoBudget;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _AnggaranFormSheet(
        periodeBulan: targetMonth,
        initialBudget: isEdit ? existing.monthlyBudget : null,
        isEdit: isEdit,
        onSubmit: (value) => _submitBudget(
          cubit,
          periodeBulan: targetMonth,
          monthlyBudget: value,
          isEdit: isEdit,
        ),
      ),
    );
  }

  /// Menyimpan anggaran lalu menutup form bila berhasil.
  ///
  /// Mengembalikan pesan kesalahan untuk ditampilkan di dalam form, atau `null`
  /// bila berhasil. Kegagalan tidak membuat aplikasi crash: `ApiException`
  /// sudah diterjemahkan cubit menjadi [BudgetState.error].
  Future<String?> _submitBudget(
    BudgetCubit cubit, {
    required String periodeBulan,
    required double monthlyBudget,
    required bool isEdit,
  }) async {
    if (cubit.state.isSubmitting) return null;
    final saved = isEdit
        ? await cubit.updateMonthlyBudget(
            periodeBulan,
            monthlyBudget: monthlyBudget,
          )
        : await cubit.save(
            periodeBulan: periodeBulan,
            monthlyBudget: monthlyBudget,
          );

    if (!mounted) return null;
    if (saved == null) {
      return cubit.state.error?.message ??
          'Anggaran gagal disimpan. Silakan coba lagi.';
    }

    _showSnackBar(
      'Anggaran ${DatePeriod.monthLabel(periodeBulan, long: true)} '
      'berhasil disimpan.',
    );
    return null;
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// Tombol menuju halaman rekomendasi keuangan.
  Widget _buildRekomendasiButton() {
    return BasicAppButton(
      title: 'Optimasi Alokasi dengan AI',
      height: 48,
      isOutlined: true,
      icon: Icons.tune,
      iconSize: 18,
      backgroundColor: AppColors.lightBlueBackground,
      foregroundColor: AppColors.stepIndicator,
      borderColor: AppColors.primarySoft,
      borderRadius: 16,
      textStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.bold,
        color: AppColors.stepIndicator,
      ),
      onPressed: _openRekomendasi,
    );
  }
}

/// Bottom sheet form anggaran bulanan (tambah / ubah).
///
/// Memvalidasi nominal > 0 sebelum memanggil [onSubmit], mencegah pengiriman
/// ganda ([_isSaving]), dan menampilkan pesan kesalahan dari `ApiException`
/// tanpa menutup sheet. Nominal diurai dari input pengguna (titik ribuan
/// diabaikan) lalu dikirim sebagai `double`.
class _AnggaranFormSheet extends StatefulWidget {
  const _AnggaranFormSheet({
    required this.periodeBulan,
    required this.initialBudget,
    required this.isEdit,
    required this.onSubmit,
  });

  /// Periode target `YYYY-MM`.
  final String periodeBulan;

  /// Nominal awal saat mengubah anggaran; `null` saat membuat baru.
  final double? initialBudget;

  /// `true` berarti `PUT /api/budgets/{YYYY-MM}`; `false` berarti `POST`.
  final bool isEdit;

  /// Dipanggil dengan nominal valid. Mengembalikan pesan galat atau `null`.
  final Future<String?> Function(double value) onSubmit;

  @override
  State<_AnggaranFormSheet> createState() => _AnggaranFormSheetState();
}

class _AnggaranFormSheetState extends State<_AnggaranFormSheet> {
  late final TextEditingController _controller;
  String? _errorText;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialBudget;
    _controller = TextEditingController(
      text: initial == null || initial <= 0 ? '' : initial.toInt().toString(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Mengurai input nominal menjadi angka murni.
  ///
  /// Titik dan spasi dibuang agar `2.500.000` terbaca 2500000; koma diterima
  /// sebagai pemisah desimal. Nilai tak valid menghasilkan `null`.
  double? _parseAmount(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[.\s]'), '').replaceAll(',', '.');
    if (cleaned.isEmpty) return null;
    final value = double.tryParse(cleaned);
    if (value == null || value.isNaN || value.isInfinite) return null;
    return value;
  }

  Future<void> _handleSubmit() async {
    if (_isSaving) return;
    final value = _parseAmount(_controller.text);
    if (value == null || value <= 0) {
      setState(() {
        _errorText = 'Masukkan nominal anggaran lebih besar dari nol.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final error = await widget.onSubmit(value);
    if (!mounted) return;

    if (error != null) {
      setState(() {
        _isSaving = false;
        _errorText = error;
      });
      return;
    }

    setState(() => _isSaving = false);
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final label = DatePeriod.monthLabel(widget.periodeBulan, long: true);
    final title = widget.isEdit
        ? 'Ubah Anggaran $label'
        : 'Buat Anggaran $label';

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 20,
        right: 20,
        top: 16,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                widget.isEdit
                    ? 'Satu batas anggaran berlaku untuk seluruh pengeluaran '
                          'bulan ini.'
                    : 'FinMind hanya menyimpan satu batas anggaran per bulan. '
                          'Rincian kategori dihitung otomatis dari transaksi.',
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.4,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Batas Anggaran Bulanan (Rp)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                key: const ValueKey('anggaran-form-amount-field'),
                controller: _controller,
                enabled: !_isSaving,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _handleSubmit(),
                decoration: InputDecoration(
                  hintText: 'Contoh: 2000000',
                  prefixText: 'Rp ',
                  prefixStyle: const TextStyle(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.bold,
                  ),
                  errorText: _errorText,
                  labelText: 'Periode $label',
                  labelStyle: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              BasicAppButton(
                title: _isSaving
                    ? 'Menyimpan...'
                    : (widget.isEdit ? 'Simpan Perubahan' : 'Simpan Anggaran'),
                height: 48,
                backgroundColor: AppColors.primaryNavy,
                onPressed: _isSaving ? null : _handleSubmit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
