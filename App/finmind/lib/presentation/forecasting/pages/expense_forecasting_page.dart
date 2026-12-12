import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finmind/common/widgets/button/basic_app_button.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/common/widgets/state_view.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/ml_prediction.dart';
import 'package:finmind/presentation/bloc/ml/ml_cubit.dart';
import 'package:finmind/presentation/bloc/ml/ml_state.dart';
import 'package:finmind/presentation/helpers/forecast_view.dart';

/// Halaman Expense Forecasting: hasil prediksi FinMind-ML untuk satu periode.
///
/// Seluruh angka berasal dari [MlCubit]:
/// - `GET /api/ml/predictions/{YYYY-MM}` lewat [MlCubit.loadSaved] — snapshot
///   tersimpan, dipakai saat halaman dibuka dan saat periode diganti.
/// - `POST /api/ml/predict?target_month=YYYY-MM` lewat [MlCubit.predict] —
///   **hanya** saat pengguna menekan tombol "Jalankan Prediksi".
///
/// Halaman tidak pernah memanggil API sendiri: pemuatan awal dijadwalkan sekali
/// setelah frame pertama dan dilewati bila cubit sudah punya status selain
/// [MlStatus.initial], sehingga rebuild tidak memicu request berulang.
///
/// Tidak ada data dummy maupun fallback. Backend hanya mengirim **total**
/// proyeksi 7 hari (`projected_7d_expense`), jadi halaman **tidak** membuat
/// rincian prediksi harian (Senin–Minggu) dengan pembagian rata-rata atau
/// interpolasi. Setiap besaran ditampilkan terpisah sesuai asalnya: realisasi,
/// prediksi akhir bulan, proyeksi 7 hari, sisa anggaran nyata, dan proyeksi
/// saldo akhir.
///
/// Cubit dibaca dari `context` (disediakan `AppDependencies`). Bila tidak ada
/// `MlCubit` di atas widget — mis. pada tes tata letak — halaman tetap dapat
/// dibangun dan menampilkan keadaan kosong yang jujur.
class ExpenseForecastingPage extends StatefulWidget {
  const ExpenseForecastingPage({super.key});

  @override
  State<ExpenseForecastingPage> createState() => _ExpenseForecastingPageState();
}

class _ExpenseForecastingPageState extends State<ExpenseForecastingPage> {
  /// Periode yang sedang dilihat (`YYYY-MM`); `null` berarti bulan berjalan.
  String? _selectedMonth;

  /// Mencegah permintaan awal berulang setiap kali halaman dibuka kembali.
  bool _hasRequestedInitialLoad = false;

  @override
  void initState() {
    super.initState();
    // Dijadwalkan setelah frame pertama agar `emit` dari cubit tidak terjadi saat
    // widget tree masih dibangun. Hanya memuat snapshot tersimpan — `POST`
    // tidak pernah dipanggil otomatis.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _hasRequestedInitialLoad) return;
      _hasRequestedInitialLoad = true;
      final cubit = context.read<MlCubit?>();
      if (cubit == null) return;
      if (cubit.state.status != MlStatus.initial) return;
      unawaited(cubit.loadSaved(_resolveActiveMonth(cubit.state)));
    });
  }

  // ── Periode aktif ──────────────────────────────────────────────────────

  /// Bulan yang ditampilkan: pilihan pengguna, lalu periode cubit, lalu bulan
  /// berjalan.
  String _resolveActiveMonth(MlState? state) {
    final selected = _selectedMonth;
    if (ForecastView.isValidApiMonth(selected)) return selected!.trim();
    final active = state?.targetMonth;
    if (ForecastView.isValidApiMonth(active)) return active!.trim();
    final fromPrediction = ForecastView.apiMonth(state?.prediction);
    if (fromPrediction != null) return fromPrediction;
    return ForecastView.currentMonth();
  }

  /// Mengganti periode lalu memuat snapshot periode tersebut.
  Future<void> _selectMonth(String month) async {
    if (!ForecastView.isValidApiMonth(month)) return;
    setState(() => _selectedMonth = month.trim());
    await context.read<MlCubit?>()?.loadSaved(month.trim());
  }

  /// Memuat ulang snapshot periode aktif (dipakai tombol coba lagi).
  Future<void> _retry() async {
    final cubit = context.read<MlCubit?>();
    if (cubit == null) return;
    await cubit.loadSaved(_resolveActiveMonth(cubit.state));
  }

  /// Menarik data terbaru tanpa mengubah status menjadi loading penuh.
  Future<void> _refresh() async {
    await context.read<MlCubit?>()?.refresh();
  }

  /// Menjalankan `POST /api/ml/predict?target_month=YYYY-MM`.
  ///
  /// Double submission dicegah dua lapis: tombol dinonaktifkan selama
  /// [MlState.isPredicting], dan [MlCubit.predict] sendiri mengabaikan
  /// panggilan kedua selama request berjalan.
  Future<void> _runPrediction() async {
    final cubit = context.read<MlCubit?>();
    if (cubit == null) {
      _showSnackBar('Prediksi belum dapat dijalankan: sesi data belum siap.');
      return;
    }
    if (cubit.state.isPredicting) return;

    final month = _resolveActiveMonth(cubit.state);
    final prediction = await cubit.predict(targetMonth: month);
    if (!mounted) return;

    if (prediction == null || !prediction.modelStatus.isAvailable) {
      final error = cubit.state.error;
      _showSnackBar(
        error?.message ??
            prediction?.modelStatus.message ??
            'Prediksi gagal dijalankan. Silakan coba lagi.',
      );
      return;
    }

    setState(() => _selectedMonth = month);
    _showSnackBar(
      'Prediksi ${DatePeriod.monthLabel(month, long: true)} berhasil diperbarui.',
    );
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ── Bangun tampilan ────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MlCubit?>()?.state;
    final activeMonth = _resolveActiveMonth(state);
    final horizontalPad = AppConstants.responsiveHorizontalPadding(
      MediaQuery.sizeOf(context).width,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const FinMindAppBar.subPage(
        title: 'Expense Forecasting',
        pageIcon: Icons.auto_graph_rounded,
      ),
      body: SafeArea(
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
                24,
              ),
              children: _buildBody(state, activeMonth),
            ),
          ),
        ),
      ),
    );
  }

  /// Memilih isi halaman sesuai [MlState].
  List<Widget> _buildBody(MlState? state, String activeMonth) {
    // Cubit tidak tersedia (mis. tes tata letak tanpa provider).
    if (state == null) {
      return [
        _buildHeader(activeMonth, isBusy: false),
        const SizedBox(height: 14),
        const StateView.empty(
          title: 'Prediksi belum tersedia',
          message:
              'Hasil prediksi dimuat dari server. Hubungkan akun Anda untuk '
              'melihat proyeksi pengeluaran.',
          icon: Icons.auto_graph_rounded,
        ),
      ];
    }

    final isFirstLoad = state.isLoading && state.prediction == null;
    if (isFirstLoad) {
      return [
        _buildHeader(activeMonth, isBusy: true),
        const SizedBox(height: 14),
        const StateView.loading(
          title: 'Memuat prediksi',
          message: 'Mengambil hasil prediksi dari server...',
        ),
      ];
    }

    if (state.hasError) {
      return [
        _buildHeader(activeMonth, isBusy: false),
        const SizedBox(height: 14),
        StateView.error(
          title: 'Prediksi belum bisa dimuat',
          message: state.error?.message ?? 'Periksa koneksi lalu coba lagi.',
          onRetry: _retry,
        ),
      ];
    }

    final prediction = state.prediction;
    if (prediction == null) {
      return [
        _buildHeader(activeMonth, isBusy: false),
        const SizedBox(height: 14),
        _buildEmptyState(activeMonth),
      ];
    }

    return [
      _buildHeader(activeMonth, isBusy: state.isLoading),
      if (state.error != null) ...[
        const SizedBox(height: 10),
        _buildNote(
          key: const ValueKey('forecast-inline-error'),
          text: state.error!.message,
          icon: Icons.error_outline_rounded,
          color: AppColors.dangerDark,
          background: AppColors.dangerLight,
        ),
      ],
      const SizedBox(height: 14),
      _buildStatusBanner(prediction),
      const SizedBox(height: 14),
      _buildSummaryCard(prediction),
      const SizedBox(height: 14),
      _buildSevenDayCard(prediction),
      const SizedBox(height: 14),
      _buildPredictionCard(prediction),
      const SizedBox(height: 18),
      _buildCategorySection(prediction),
      const SizedBox(height: 18),
      _buildRunPredictionButton(state, activeMonth),
    ];
  }

  // ── Header & pemilih periode ───────────────────────────────────────────

  /// Judul halaman + pemilih bulan.
  ///
  /// Label bulan berasal dari periode yang benar-benar dipakai untuk request
  /// (`YYYY-MM`), lalu diterjemahkan [DatePeriod.monthLabel] agar mudah dibaca.
  Widget _buildHeader(String activeMonth, {required bool isBusy}) {
    final label = DatePeriod.monthLabel(activeMonth, long: true);
    final isCurrent = activeMonth == ForecastView.currentMonth();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Expense Forecasting',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isCurrent
                    ? 'Proyeksi pengeluaran bulan ini dari FinMind-ML'
                    : 'Prediksi periode $label',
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

  /// Tombol pemilih bulan.
  ///
  /// Daftar berisi bulan berjalan, periode snapshot yang sedang tampil, dan
  /// pilihan lain yang pernah dipilih pengguna pada sesi ini. Backend tidak
  /// menyediakan endpoint daftar periode prediksi, sehingga halaman tidak
  /// mengarang daftar bulan yang belum tentu punya snapshot.
  Widget _buildMonthPicker(String activeMonth, {required bool isBusy}) {
    final options = <String>{activeMonth, ForecastView.currentMonth()};
    final selected = _selectedMonth;
    if (ForecastView.isValidApiMonth(selected)) options.add(selected!.trim());
    final sorted = options.toList()..sort((a, b) => b.compareTo(a));

    return PopupMenuButton<String>(
      key: const ValueKey('forecast-month-picker'),
      tooltip: 'Pilih periode prediksi',
      enabled: !isBusy,
      initialValue: activeMonth,
      onSelected: (value) => unawaited(_selectMonth(value)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      itemBuilder: (context) => [
        for (final month in sorted)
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

  // ── Status model & penanganan kondisi (Bagian F) ───────────────────────

  /// Kumpulan keterangan status model, kesegaran snapshot, dan peringatan.
  ///
  /// Urutan sengaja: alasan model tidak tersedia lebih dulu, lalu disclaimer
  /// snapshot usang, lalu status `never`, lalu `usage_warning` resmi artefak.
  /// Tidak ada baris yang muncul bila datanya memang tidak dikirim backend.
  Widget _buildStatusBanner(MlPrediction prediction) {
    final status = ForecastView.modelStatus(prediction);
    final isStale = ForecastView.isStale(prediction);
    final neverMessage = ForecastView.neverMessage(prediction);
    final warning = ForecastView.usageWarning(prediction);
    final staleDisclaimer = ForecastView.staleDisclaimer(prediction);

    final notes = <Widget>[];

    // Alasan model tidak menghasilkan prediksi valid.
    if (!status.isAvailable) {
      notes.add(
        _buildNote(
          key: const ValueKey('forecast-model-message'),
          text: status.message,
          icon: _iconForStatus(status),
          color: AppColors.warningDark,
          background: AppColors.warningLight,
        ),
      );
    }

    // Snapshot usang wajib disertai disclaimer.
    if (isStale && staleDisclaimer != null) {
      notes.add(
        _buildNote(
          key: const ValueKey('forecast-stale-disclaimer'),
          text: staleDisclaimer,
          icon: Icons.history_toggle_off_rounded,
          color: AppColors.warningDark,
          background: AppColors.warningLight,
        ),
      );
    }

    // Belum pernah ada hasil prediksi.
    if (neverMessage != null) {
      notes.add(
        _buildNote(
          key: const ValueKey('forecast-never-message'),
          text: neverMessage,
          icon: Icons.schedule_rounded,
          color: AppColors.info,
          background: AppColors.lightBlueBackground,
        ),
      );
    }

    // Peringatan resmi artefak — wajib ditampilkan bila tersedia.
    if (warning != null) {
      notes.add(
        _buildNote(
          key: const ValueKey('forecast-usage-warning'),
          text: warning,
          icon: Icons.warning_amber_rounded,
          color: AppColors.warningDark,
          background: AppColors.warningLight,
        ),
      );
    }

    if (notes.isEmpty) return const SizedBox.shrink();

    return Column(
      key: const ValueKey('forecast-status-banner'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < notes.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          notes[i],
        ],
      ],
    );
  }

  /// Ikon yang mewakili [ModelStatus].
  IconData _iconForStatus(ModelStatus status) => switch (status) {
    ModelStatus.ok => Icons.check_circle_outline_rounded,
    ModelStatus.insufficientHistory => Icons.hourglass_bottom_rounded,
    ModelStatus.unavailable => Icons.cloud_off_rounded,
    ModelStatus.disabled => Icons.toggle_off_outlined,
    ModelStatus.invalidInput => Icons.report_gmailerrorred_rounded,
    ModelStatus.notGenerated => Icons.auto_graph_rounded,
    ModelStatus.unknown => Icons.help_outline_rounded,
  };

  // ── Kartu ringkasan anggaran & realisasi (Bagian C) ────────────────────

  /// Kartu utama: batas anggaran, realisasi, sisa nyata, dan risiko.
  ///
  /// Tiga besaran sengaja dipisah tegas karena berbeda arti:
  /// - `monthly_budget` — batas anggaran bulan,
  /// - `current_expense` — **realisasi** dari transaksi tercatat,
  /// - `real_remaining_budget` — `monthly_budget - current_expense`, **bukan**
  ///   proyeksi, sehingga tetap ditampilkan walau model tidak berjalan.
  Widget _buildSummaryCard(MlPrediction prediction) {
    final risk = ForecastView.riskStatus(prediction);
    final riskVariant = switch (risk) {
      RiskStatus.safe => PillTagVariant.success,
      RiskStatus.warning => PillTagVariant.warning,
      RiskStatus.overbudget => PillTagVariant.danger,
    };
    final remaining = ForecastView.realRemainingBudget(prediction);
    final hasBudget = !ForecastView.hasNoBudget(prediction);

    return Container(
      key: const ValueKey('forecast-summary-card'),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ForecastView.periodeLabel(prediction),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Anggaran & realisasi periode ini',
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
                label: ForecastView.riskLabel(prediction),
                variant: riskVariant,
                fontSize: 10,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            hasBudget
                ? formatRupiah(ForecastView.monthlyBudget(prediction))
                : '—',
            key: const ValueKey('forecast-monthly-budget-value'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 10,
              child: LinearProgressIndicator(
                key: const ValueKey('forecast-utilization-bar'),
                value: ForecastView.utilizationFraction(prediction),
                backgroundColor: AppColors.surfaceSecondary,
                valueColor: AlwaysStoppedAnimation<Color>(
                  ForecastView.riskColor(prediction),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasBudget
                ? '${ForecastView.utilizationLabel(prediction)} terpakai'
                : 'Anggaran bulan ini belum diatur',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: hasBudget
                  ? ForecastView.riskColor(prediction)
                  : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          _buildValueRow(
            key: const ValueKey('forecast-current-expense-row'),
            label: 'Realisasi pengeluaran',
            value: formatRupiah(ForecastView.currentExpense(prediction)),
            hint: 'Dihitung dari transaksi tercatat, bukan prediksi',
          ),
          const Divider(height: 18, color: AppColors.divider),
          _buildValueRow(
            key: const ValueKey('forecast-remaining-row'),
            label: remaining >= 0 ? 'Sisa anggaran nyata' : 'Kelebihan',
            value: hasBudget ? formatRupiah(remaining) : '—',
            valueColor: remaining < 0
                ? AppColors.dangerDark
                : AppColors.primaryDark,
            hint: 'Anggaran dikurangi realisasi, tanpa angka prediksi',
          ),
        ],
      ),
    );
  }

  // ── Proyeksi tujuh hari (Bagian D) ─────────────────────────────────────

  /// Kartu total estimasi 7 hari.
  ///
  /// FinMind-ML **hanya** mengirim `projected_7d_expense` (total), sehingga kartu
  /// ini tidak menampilkan rincian Senin–Minggu dan tidak membagi rata angka
  /// total. Yang ditampilkan hanya besaran yang benar-benar dikirim backend:
  /// total, rentang `lower_bound`–`upper_bound`, `tolerance`, serta
  /// `recent_weekly_pace` sebagai pembanding historis (bukan prediksi).
  Widget _buildSevenDayCard(MlPrediction prediction) {
    final total = ForecastView.projected7dExpense(prediction);
    final interval = ForecastView.intervalLabel(prediction);
    final toleranceLabel = ForecastView.toleranceLabel(prediction);
    final pace = ForecastView.recentWeeklyPace(prediction);
    final deviation = ForecastView.deviationLabel(prediction);
    final level = ForecastView.level(prediction);

    return Container(
      key: const ValueKey('forecast-seven-day-card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius - 2),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.date_range_rounded,
                size: 17,
                color: AppColors.stepIndicator,
              ),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'Estimasi 7 Hari ke Depan',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              PillTag(
                key: const ValueKey('forecast-seven-day-chip'),
                label: 'Total',
                variant: total != null
                    ? PillTagVariant.info
                    : PillTagVariant.neutral,
                fontSize: 9.5,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ..._buildSevenDayBody(
            prediction,
            total: total,
            interval: interval,
            toleranceLabel: toleranceLabel,
            pace: pace,
            deviation: deviation,
            level: level,
          ),
        ],
      ),
    );
  }

  /// Isi kartu 7 hari: total + rentang, atau alasan ketidaktersediaan.
  List<Widget> _buildSevenDayBody(
    MlPrediction prediction, {
    required double? total,
    required String? interval,
    required String? toleranceLabel,
    required double? pace,
    required String? deviation,
    required String? level,
  }) {
    if (total == null) {
      return [
        _buildNote(
          key: const ValueKey('forecast-seven-day-unavailable'),
          text: ForecastView.projectionUnavailableMessage(prediction),
          icon: Icons.info_outline_rounded,
          color: AppColors.info,
          background: AppColors.lightBlueBackground,
        ),
      ];
    }

    final rule = ForecastView.levelRule(prediction);
    final isDeviationUp = (ForecastView.deviationPct(prediction) ?? 0) > 0;

    return [
      Text(
        formatRupiah(total),
        key: const ValueKey('forecast-seven-day-total'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: AppColors.primaryDark,
        ),
      ),
      const SizedBox(height: 4),
      const Text(
        'Total prediksi pengeluaran tujuh hari menurut model',
        style: TextStyle(fontSize: 10, color: AppColors.textMuted),
      ),
      const SizedBox(height: 10),
      if (interval != null)
        _buildValueRow(
          key: const ValueKey('forecast-seven-day-interval-row'),
          label: 'Rentang estimasi',
          value: interval,
          flexibleValue: true,
          hint: toleranceLabel == null
              ? 'Batas bawah dan batas atas dari model'
              : 'Batas bawah–atas, toleransi $toleranceLabel',
        )
      else
        _buildNote(
          key: const ValueKey('forecast-seven-day-no-interval'),
          text:
              'Model tidak menyertakan batas bawah dan batas atas untuk '
              'periode ini.',
          icon: Icons.info_outline_rounded,
          color: AppColors.textSecondary,
          background: AppColors.surfaceSecondary,
        ),
      const Divider(height: 20, color: AppColors.divider),
      _buildValueRow(
        key: const ValueKey('forecast-weekly-pace-row'),
        label: 'Laju 7 hari terakhir',
        value: pace == null ? '—' : formatRupiah(pace),
        hint: 'Realisasi historis, bukan prediksi',
      ),
      if (deviation != null || level != null) ...[
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (deviation != null)
              PillTag(
                key: const ValueKey('forecast-deviation-chip'),
                label: 'Deviasi $deviation',
                variant: isDeviationUp
                    ? PillTagVariant.warning
                    : PillTagVariant.success,
                fontSize: 9.5,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              ),
            if (level != null)
              PillTag(
                key: const ValueKey('forecast-level-chip'),
                label: level,
                variant: PillTagVariant.neutral,
                fontSize: 9.5,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              ),
          ],
        ),
      ],
      if (rule != null) ...[
        const SizedBox(height: 8),
        Text(
          rule,
          key: const ValueKey('forecast-level-rule'),
          style: const TextStyle(
            fontSize: 9.5,
            height: 1.35,
            color: AppColors.textMuted,
          ),
        ),
      ],
    ];
  }

  // ── Proyeksi akhir bulan (Bagian C) ────────────────────────────────────

  /// Kartu estimasi pengeluaran akhir bulan dan proyeksi saldo akhir.
  ///
  /// Angka model **hanya** muncul bila [ForecastView.canShowProjection] bernilai
  /// `true`. Selain itu kartu menampilkan alasan yang jelas — bukan angka nol
  /// atau angka karangan.
  Widget _buildPredictionCard(MlPrediction prediction) {
    final predictedExpense = ForecastView.mlPredictedExpense(prediction);
    final projectedBalance = ForecastView.projectedEndBalance(prediction);
    final unavailable = ForecastView.projectionUnavailableMessage(prediction);
    final quality = ForecastView.dataQualityNote(prediction);

    return Container(
      key: const ValueKey('forecast-prediction-card'),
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
                key: const ValueKey('forecast-model-status-chip'),
                label: ForecastView.modelStatus(prediction).label,
                variant: ForecastView.projectionAvailable(prediction)
                    ? PillTagVariant.info
                    : PillTagVariant.neutral,
                fontSize: 9.5,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Status prediksi: '
            '${ForecastView.predictionStateLabel(prediction)}',
            key: const ValueKey('forecast-prediction-state-label'),
            style: TextStyle(
              fontSize: 10.5,
              color: ForecastView.isStale(prediction)
                  ? AppColors.warningDark
                  : AppColors.textSecondary,
              fontWeight: ForecastView.isStale(prediction)
                  ? FontWeight.w600
                  : FontWeight.normal,
            ),
          ),
          const SizedBox(height: 12),
          if (predictedExpense == null || projectedBalance == null)
            _buildNote(
              key: const ValueKey('forecast-projection-unavailable'),
              text: unavailable,
              icon: Icons.info_outline_rounded,
              color: AppColors.info,
              background: AppColors.lightBlueBackground,
            )
          else ...[
            _buildValueRow(
              key: const ValueKey('forecast-ml-predicted-row'),
              label: 'Estimasi pengeluaran akhir bulan',
              value: formatRupiah(predictedExpense),
              hint: 'Prediksi model, bukan realisasi',
            ),
            const Divider(height: 18, color: AppColors.divider),
            _buildValueRow(
              key: const ValueKey('forecast-projected-balance-row'),
              label: 'Proyeksi saldo akhir bulan',
              value: formatRupiah(projectedBalance),
              valueColor: projectedBalance < 0
                  ? AppColors.dangerDark
                  : AppColors.primaryDark,
              hint: 'Anggaran dikurangi estimasi pengeluaran model',
            ),
          ],
          if (quality != null) ...[
            const SizedBox(height: 10),
            Text(
              quality,
              key: const ValueKey('forecast-data-quality-note'),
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

  // ── Analisis kategori (Bagian E) ───────────────────────────────────────

  /// Analisis per kategori dari `category_predictions` (bentuk **list**).
  ///
  /// Label tegas menyebut **pengeluaran**, bukan "anggaran per kategori", karena
  /// backend tidak menyimpan batas anggaran kategori. `predicted_expense` diberi
  /// awalan "est." untuk menandai bahwa itu estimasi turunan.
  Widget _buildCategorySection(MlPrediction prediction) {
    final rows = ForecastView.categoryRows(prediction);
    final actualTotal = ForecastView.categoryActualTotal(prediction);
    final predictedTotal = ForecastView.categoryPredictedTotal(prediction);

    return Column(
      key: const ValueKey('forecast-category-section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Analisis Kategori',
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
                key: const ValueKey('forecast-category-actual-total'),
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
            key: const ValueKey('forecast-category-empty'),
            text: 'Belum ada pengeluaran per kategori pada periode ini.',
            icon: Icons.pie_chart_outline_rounded,
            color: AppColors.textSecondary,
            background: AppColors.surfaceSecondary,
          )
        else ...[
          for (final row in rows) ...[
            _buildCategoryRow(prediction, row),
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
  Widget _buildCategoryRow(MlPrediction prediction, ForecastCategoryRow row) {
    final share = ForecastView.categoryShare(prediction, row);

    return Container(
      key: ValueKey('forecast-category-row-${row.kategori}'),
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
                      'Realisasi • '
                      '${ForecastView.categoryShareLabel(prediction, row)} '
                      'dari total',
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

  // ── Tombol jalankan prediksi (Bagian G) ────────────────────────────────

  /// Tombol `POST /api/ml/predict?target_month=YYYY-MM`.
  ///
  /// Nonaktif selama [MlState.isPredicting] dan menampilkan spinner, sehingga
  /// pengguna tidak dapat mengirim permintaan ganda. Endpoint ini **tidak**
  /// pernah dipanggil otomatis saat halaman dibuka atau di-rebuild.
  Widget _buildRunPredictionButton(MlState state, String activeMonth) {
    final isPredicting = state.isPredicting;
    final label = DatePeriod.monthLabel(activeMonth, long: true);
    final isStale = state.isStale;
    final canGenerate = activeMonth == DatePeriod.currentApiMonth();

    return Column(
      key: const ValueKey('forecast-run-section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BasicAppButton(
          key: const ValueKey('forecast-run-button'),
          title: !canGenerate
              ? 'Arsip prediksi'
              : isPredicting
              ? 'Menjalankan prediksi...'
              : (isStale ? 'Perbarui Prediksi' : 'Jalankan Prediksi'),
          height: 48,
          backgroundColor: AppColors.primaryNavy,
          icon: isPredicting ? null : Icons.play_circle_outline_rounded,
          iconSize: 18,
          onPressed: isPredicting || !canGenerate
              ? null
              : () => unawaited(_runPrediction()),
        ),
        if (isPredicting) ...[
          const SizedBox(height: 10),
          Row(
            key: const ValueKey('forecast-predicting-indicator'),
            children: [
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Menghitung ulang prediksi $label di server...',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ] else ...[
          const SizedBox(height: 8),
          const Text(
            'Prediksi dijalankan manual. Halaman ini tidak memanggil ulang '
            'prediksi setiap kali dibuka.',
            key: ValueKey('forecast-run-hint'),
            style: TextStyle(
              fontSize: 9.5,
              height: 1.35,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ],
    );
  }

  // ── Keadaan kosong & komponen kecil ────────────────────────────────────

  /// Keadaan kosong saat cubit tidak punya prediksi sama sekali.
  Widget _buildEmptyState(String activeMonth) {
    final label = DatePeriod.monthLabel(activeMonth, long: true);

    return StateView(
      key: const ValueKey('forecast-empty-state'),
      type: StateViewType.empty,
      title: 'Belum ada prediksi $label',
      message:
          'Jalankan prediksi agar FinMind-ML menghitung proyeksi pengeluaran '
          'periode ini. Hasilnya akan tersimpan dan dapat dibuka kembali.',
      icon: Icons.auto_graph_rounded,
      actionLabel: 'Jalankan Prediksi',
      onAction: () => unawaited(_runPrediction()),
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

  /// Baris label–nilai dengan keterangan kecil di bawah label.
  ///
  /// [flexibleValue] dipakai bila nilai berupa teks panjang (mis. rentang
  /// rupiah) sehingga perlu bisa turun baris alih-alih meluap.
  Widget _buildValueRow({
    Key? key,
    required String label,
    required String value,
    String? hint,
    Color? valueColor,
    bool flexibleValue = false,
  }) {
    return Row(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: flexibleValue ? 2 : 1,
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
        if (flexibleValue)
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: valueColor ?? AppColors.primaryDark,
              ),
            ),
          )
        else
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
}
