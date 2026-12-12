import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finmind/common/widgets/cards/metric_card.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/common/widgets/scaffold_with_navbar.dart';
import 'package:finmind/common/widgets/state_view.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/budget_prediction.dart';
import 'package:finmind/data/models/dashboard_summary.dart';
import 'package:finmind/data/models/ml_prediction.dart';
import 'package:finmind/presentation/bloc/budget/budget_cubit.dart';
import 'package:finmind/presentation/bloc/budget/budget_state.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_state.dart';
import 'package:finmind/presentation/bloc/ml/ml_cubit.dart';
import 'package:finmind/presentation/bloc/ml/ml_state.dart';
import 'package:finmind/presentation/forecasting/pages/expense_forecasting_page.dart';
import 'package:finmind/presentation/helpers/recommendation_view.dart';

import 'pola_konsumsi_page.dart';

/// Halaman Rekomendasi Keuangan: informasi keuangan yang diturunkan dari data
/// **aktual** backend.
///
/// Backend FinMind **tidak** memiliki endpoint rekomendasi naratif. Seluruh isi
/// halaman disusun di sisi Flutter oleh [RecommendationView] dari:
/// - `GET /api/dashboard/summary` lewat [DashboardCubit] â€” realisasi, anggaran,
///   risiko, dan rincian kategori.
/// - `GET /api/ml/predictions/{YYYY-MM}` lewat [MlCubit] â€” status model,
///   kesegaran snapshot, dan estimasi akhir bulan.
/// - `GET /api/budgets` lewat [BudgetCubit] â€” `usage_warning` arsip anggaran.
///
/// Tidak ada skor 0â€“100, potensi penghematan rupiah, target jumlah kategori,
/// maupun batas anggaran per kategori: backend tidak menyediakan field tersebut,
/// jadi halaman ini tidak menampilkannya.
///
/// Cubit dibaca dari `context` (disediakan `AppDependencies`). Bila tidak ada
/// cubit di atas widget â€” mis. pada tes tata letak â€” halaman tetap dapat
/// dibangun dan menampilkan keadaan kosong yang jujur.
class RekomendasiKeuanganPage extends StatefulWidget {
  const RekomendasiKeuanganPage({super.key});

  @override
  State<RekomendasiKeuanganPage> createState() =>
      _RekomendasiKeuanganPageState();
}

class _RekomendasiKeuanganPageState extends State<RekomendasiKeuanganPage> {
  /// Mencegah permintaan awal berulang setiap kali halaman dibuka kembali.
  bool _hasRequestedInitialLoad = false;

  @override
  void initState() {
    super.initState();
    // Dijadwalkan setelah frame pertama agar `emit` dari cubit tidak terjadi
    // saat widget tree masih dibangun. Hanya membaca snapshot tersimpan
    // (`GET`), tidak pernah memicu `POST /api/ml/predict`.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _hasRequestedInitialLoad) return;
      _hasRequestedInitialLoad = true;
      unawaited(_loadInitialData());
    });
  }

  /// Periode `YYYY-MM` yang dipakai untuk request.
  ///
  /// Ikuti periode Beranda saat membuka ringkasan rekomendasinya.
  String _resolveMonth() =>
      context.read<DashboardCubit?>()?.state.summary?.targetMonth ??
      DatePeriod.currentApiMonth();

  /// Memuat data awal dari ketiga cubit tanpa permintaan ganda.
  ///
  /// Setiap cubit dilewati bila statusnya bukan `initial`, sehingga membuka
  /// ulang halaman tidak mengirim ulang request yang sudah berhasil.
  Future<void> _loadInitialData() async {
    final month = _resolveMonth();

    final dashboard = context.read<DashboardCubit?>();
    if (dashboard != null &&
        dashboard.state.status == DashboardStatus.initial) {
      unawaited(dashboard.load(targetMonth: month));
    }

    final budget = context.read<BudgetCubit?>();
    if (budget != null && budget.state.status == BudgetStatus.initial) {
      unawaited(budget.load());
    }

    final ml = context.read<MlCubit?>();
    if (ml != null &&
        (ml.state.status == MlStatus.initial ||
            ml.state.targetMonth != month)) {
      await ml.loadSaved(month);
    }
  }

  /// Memuat ulang seluruh sumber data (dipakai tombol "Coba Lagi").
  Future<void> _retry() async {
    final month = _resolveMonth();
    final futures = <Future<void>>[];
    final dashboard = context.read<DashboardCubit?>();
    if (dashboard != null) futures.add(dashboard.load(targetMonth: month));
    final budget = context.read<BudgetCubit?>();
    if (budget != null) futures.add(budget.load());
    final ml = context.read<MlCubit?>();
    if (ml != null) futures.add(ml.loadSaved(month));
    await Future.wait(futures);
  }

  /// Menarik data terbaru tanpa mengubah status menjadi loading penuh.
  Future<void> _refresh() async {
    final futures = <Future<void>>[];
    final dashboard = context.read<DashboardCubit?>();
    if (dashboard != null) futures.add(dashboard.refresh());
    final ml = context.read<MlCubit?>();
    if (ml != null) futures.add(ml.refresh());
    await Future.wait(futures);
  }

  // â”€â”€ Navigasi â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  void _openForecasting() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ExpenseForecastingPage()),
    );
  }

  void _openPolaKonsumsi() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PolaKonsumsiPage()),
    );
  }

  // ── Bangun tampilan ────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final dashboardState = context.watch<DashboardCubit?>()?.state;
    final mlState = context.watch<MlCubit?>()?.state;
    final budgetState = context.watch<BudgetCubit?>()?.state;

    final summary = dashboardState?.summary;
    final prediction = mlState?.prediction;
    final budget = budgetState?.activeBudget;

    final horizontalPad = AppConstants.responsiveHorizontalPadding(
      MediaQuery.sizeOf(context).width,
    );

    // Isi tab Wawasan di dalam `MainShell`: AppBar & bilah menu disediakan
    // shell, jadi halaman ini hanya mengembalikan konten yang dapat digulir.
    return TabPageSurface(
      child: ScrollConfiguration(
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
            children: _buildBody(
              dashboardState: dashboardState,
              mlState: mlState,
              summary: summary,
              prediction: prediction,
              budget: budget,
            ),
          ),
        ),
      ),
    );
  }

  /// Memilih isi halaman sesuai status ketiga cubit.
  List<Widget> _buildBody({
    required DashboardState? dashboardState,
    required MlState? mlState,
    required DashboardSummary? summary,
    required MlPrediction? prediction,
    required BudgetPrediction? budget,
  }) {
    // Tidak ada cubit sama sekali (mis. tes tata letak tanpa provider).
    if (dashboardState == null && mlState == null) {
      return [
        _buildHeader(summary, prediction),
        const SizedBox(height: 14),
        _buildNavigationBanners(),
        const SizedBox(height: 16),
        const StateView.empty(
          key: ValueKey('rekomendasi-no-cubit'),
          title: 'Data keuangan belum tersedia',
          message:
              'Masuk ke akun Anda untuk melihat ringkasan pengeluaran '
              'dan saran keuangan.',
          icon: Icons.auto_awesome,
        ),
      ];
    }

    final isFirstLoad =
        summary == null &&
        prediction == null &&
        ((dashboardState?.isLoading ?? false) || (mlState?.isLoading ?? false));

    if (isFirstLoad) {
      return [
        _buildHeader(summary, prediction),
        const SizedBox(height: 14),
        const StateView.loading(
          key: ValueKey('rekomendasi-loading'),
          title: 'Menyusun rekomendasi',
          message: 'Menyiapkan ringkasan keuangan Anda...',
        ),
      ];
    }

    // Gagal total: belum ada data apa pun untuk disusun.
    final hasNoData = summary == null && prediction == null;
    if (hasNoData && (dashboardState?.hasError ?? false)) {
      return [
        _buildHeader(summary, prediction),
        const SizedBox(height: 14),
        StateView.error(
          key: const ValueKey('rekomendasi-error'),
          title: 'Rekomendasi belum bisa dimuat',
          message:
              dashboardState?.error?.message ??
              'Periksa koneksi lalu coba lagi.',
          onRetry: () => unawaited(_retry()),
        ),
      ];
    }

    if (hasNoData) {
      return [
        _buildHeader(summary, prediction),
        const SizedBox(height: 14),
        _buildNavigationBanners(),
        const SizedBox(height: 16),
        StateView.empty(
          key: const ValueKey('rekomendasi-empty'),
          title: 'Belum ada data untuk dianalisis',
          message:
              'Catat transaksi dan atur anggaran bulanan agar FinMind dapat '
              'menyusun informasi keuangan periode ini.',
          icon: Icons.auto_awesome,
          actionLabel: 'Muat Ulang',
          onAction: () => unawaited(_retry()),
        ),
      ];
    }

    final items = RecommendationView.items(
      summary: summary,
      prediction: prediction,
      budget: budget,
    );

    return [
      _buildHeader(summary, prediction),
      if (dashboardState?.error != null) ...[
        const SizedBox(height: 10),
        _buildNote(
          key: const ValueKey('rekomendasi-inline-error'),
          text: dashboardState!.error!.message,
          icon: Icons.error_outline_rounded,
          color: AppColors.dangerDark,
          background: AppColors.dangerLight,
        ),
      ],
      const SizedBox(height: 14),
      _buildNavigationBanners(),
      const SizedBox(height: 16),
      _buildSummaryCard(summary, prediction),
      const SizedBox(height: 18),
      _buildListHeader(items.length),
      const SizedBox(height: 12),
      if (items.isEmpty)
        const StateView.empty(
          key: ValueKey('rekomendasi-items-empty'),
          title: 'Belum ada informasi yang bisa disusun',
          message: 'Catat transaksi dan atur anggaran untuk mulai melihat ringkasan keuangan.',
          icon: Icons.info_outline_rounded,
          compact: true,
        )
      else
        ..._buildItemCards(items),
      const SizedBox(height: 8),
      _buildFooterNote(),
    ];
  }

  // ── Header ─────────────────────────────────────────────────────────────

  /// Judul halaman + label periode yang benar-benar dimuat dari backend.
  Widget _buildHeader(DashboardSummary? summary, MlPrediction? prediction) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Icon(Icons.auto_awesome, color: AppColors.primaryDark, size: 20),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Rekomendasi Keuangan',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Ringkasan Anda • ${RecommendationView.periodeLabel(summary, prediction)}',
                key: const ValueKey('rekomendasi-periode-label'),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Banner navigasi (fungsi nyata) ─────────────────────────────────────

  /// Dua pintasan yang benar-benar membuka halaman lain.
  ///
  /// Hanya navigasi yang punya tujuan nyata yang dipertahankan; tombol aksi
  /// tanpa endpoint pendukung tidak lagi ditampilkan.
  Widget _buildNavigationBanners() {
    return Container(
      key: const ValueKey('rekomendasi-navigation-banners'),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          _buildShortcut(
            key: const ValueKey('rekomendasi-open-forecasting'),
            icon: Icons.auto_graph_rounded,
            title: 'Perkiraan pengeluaran',
            subtitle: 'Rencanakan kebutuhan 7 hari ke depan',
            onTap: _openForecasting,
          ),
          const Divider(height: 1, indent: 58, endIndent: 16),
          _buildShortcut(
            key: const ValueKey('rekomendasi-open-pola-konsumsi'),
            icon: Icons.donut_small_outlined,
            title: 'Pola pengeluaran',
            subtitle: 'Kenali kebiasaan belanja Anda',
            onTap: _openPolaKonsumsi,
          ),
        ],
      ),
    );
  }

  Widget _buildShortcut({
    required Key key,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: key,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 24),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) {
    final risk = RecommendationView.riskStatus(summary, prediction);
    final riskVariant = switch (risk) {
      RiskStatus.safe => PillTagVariant.success,
      RiskStatus.warning => PillTagVariant.warning,
      RiskStatus.overbudget => PillTagVariant.danger,
    };
    final hasBudget = !RecommendationView.hasNoBudget(summary, prediction);
    final overBudget = RecommendationView.isOverBudget(summary, prediction);
    final percent = RecommendationView.utilizationPercent(summary, prediction);

    return Container(
      key: const ValueKey('rekomendasi-summary-card'),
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
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Kondisi Anggaran',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      RecommendationView.monthlyBudgetLabel(
                        summary,
                        prediction,
                      ),
                      key: const ValueKey('rekomendasi-monthly-budget-value'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      RecommendationView.monthlyBudgetSubtitle(
                        summary,
                        prediction,
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              PillTag(
                key: const ValueKey('rekomendasi-risk-chip'),
                label: hasBudget ? risk.label : 'Belum diatur',
                variant: hasBudget ? riskVariant : PillTagVariant.neutral,
                fontSize: 11,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 10,
              child: LinearProgressIndicator(
                key: const ValueKey('rekomendasi-utilization-bar'),
                value: hasBudget ? (percent / 100).clamp(0.0, 1.0) : 0,
                backgroundColor: AppColors.surfaceSecondary,
                valueColor: AlwaysStoppedAnimation<Color>(switch (risk) {
                  RiskStatus.safe => AppColors.successDark,
                  RiskStatus.warning => AppColors.warningDark,
                  RiskStatus.overbudget => AppColors.dangerDark,
                }),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasBudget
                ? '${percent.toStringAsFixed(1)}% anggaran terpakai'
                : 'Anggaran bulan ini belum diatur',
            key: const ValueKey('rekomendasi-utilization-label'),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: hasBudget ? AppColors.textSecondary : AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 14),
          _buildMetricRow(summary, prediction, overBudget: overBudget),
        ],
      ),
    );
  }

  /// Dua kartu metrik: sisa anggaran nyata dan realisasi pengeluaran.
  Widget _buildMetricRow(
    DashboardSummary? summary,
    MlPrediction? prediction, {
    required bool overBudget,
  }) {
    return Row(
      children: [
        Expanded(
          child: MetricCard(
            key: const ValueKey('rekomendasi-remaining-card'),
            compact: true,
            label: 'Sisa Anggaran',
            value: RecommendationView.remainingLabel(summary, prediction),
            icon: overBudget
                ? Icons.trending_down_rounded
                : Icons.savings_outlined,
            iconColor: overBudget
                ? AppColors.dangerDark
                : AppColors.stepIndicator,
            subtitle: RecommendationView.remainingSubtitle(summary, prediction),
            backgroundColor: AppColors.background,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: MetricCard(
            key: const ValueKey('rekomendasi-expense-card'),
            compact: true,
            label: 'Pengeluaran',
            value: formatRupiah(
              RecommendationView.currentExpense(summary, prediction),
            ),
            icon: Icons.receipt_long_outlined,
            iconColor: AppColors.primary,
            subtitle: 'Dari transaksi tercatat',
            backgroundColor: AppColors.background,
          ),
        ),
      ],
    );
  }

  // ── Daftar informasi rekomendasi ───────────────────────────────────────

  /// Judul bagian + jumlah kartu yang benar-benar ditampilkan.
  Widget _buildListHeader(int count) {
    return Row(
      key: const ValueKey('rekomendasi-list-header'),
      children: [
        const Expanded(
          child: Text(
            'Catatan untuk Anda',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDark,
            ),
          ),
        ),
        const SizedBox(width: 8),
        PillTag(
          key: const ValueKey('rekomendasi-item-count'),
          label: '$count catatan',
          variant: PillTagVariant.primary,
          fontSize: 10,
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        ),
      ],
    );
  }

  /// Kartu dengan judul, angka utama, dan penjelasan singkat.
  List<Widget> _buildItemCards(List<RecommendationItem> items) {
    return [
      for (final item in items)
        Container(
          key: ValueKey('rekomendasi-item-${item.id}'),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: item.iconBackgroundColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(item.icon, size: 20, color: item.accentColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.subtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (item.highlightText != null &&
                      item.highlightText != item.badgeLabel)
                    Text(
                      item.highlightText!,
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        color: item.accentColor,
                        letterSpacing: -0.5,
                      ),
                    ),
                  PillTag(
                    label: item.badgeLabel,
                    variant: item.badgeVariant,
                    fontSize: 11,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                item.description,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.6,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
    ];
  }

  /// Catatan kaki: menjelaskan asal data tanpa klaim palsu.
  Widget _buildFooterNote() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 6.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.sync, size: 12, color: AppColors.textMuted),
            SizedBox(width: 6),
            Flexible(
              child: Text(
                'Berdasarkan transaksi dan anggaran Anda. Perkiraan dapat berubah.',
                key: ValueKey('rekomendasi-footer-note'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Kotak keterangan kecil berikon.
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
}
