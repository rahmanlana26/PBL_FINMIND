import 'package:flutter/material.dart';

import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/dashboard_summary.dart';
import 'package:finmind/data/models/ml_prediction.dart';
import 'package:finmind/data/models/transaction.dart';

/// Satu titik pada grafik tren harian dashboard.
///
/// [label] hanya untuk sumbu X, [actual] dan [projected] adalah kumulatif
/// dalam Rupiah persis seperti yang dikirim backend (`cumulative_actual`,
/// `cumulative_projected`). Tidak ada interpolasi atau data karangan.
class DashboardTrendPoint {
  const DashboardTrendPoint({
    required this.label,
    required this.day,
    required this.actual,
    required this.projected,
    required this.dailyExpense,
  });

  /// Label sumbu X, mis. `1`, `5`, `31`.
  final String label;

  /// Tanggal dalam bulan (1–31).
  final int day;

  /// Kumulatif realisasi sampai titik ini (Rp).
  final double actual;

  /// Kumulatif proyeksi sampai titik ini (Rp).
  final double projected;

  /// Rata-rata pengeluaran harian pada titik ini (Rp).
  final double dailyExpense;
}

/// Helper pemetaan [DashboardSummary] (kontrak backend) ke nilai tampilan.
///
/// Seluruh angka diambil apa adanya dari `GET /api/dashboard/summary`;
/// helper ini **tidak** menghitung ulang total, tidak mengarang seri historis,
/// dan tidak menyediakan nilai cadangan saat data kosong. Tujuannya agar setiap
/// label pada UI dapat ditelusuri langsung ke satu field backend.
abstract final class DashboardView {
  // ── Identitas & periode ────────────────────────────────────────────────

  /// Label periode aktif, mis. `Oktober 2024`.
  ///
  /// Memakai [DashboardSummary.targetMonth] agar yang tampil selalu periode
  /// yang benar-benar diminta ke backend, bukan bulan perangkat.
  static String periodeLabel(DashboardSummary? summary) {
    final month = summary?.targetMonth ?? '';
    if (!DatePeriod.isValidMonth(month)) return 'Periode berjalan';
    return DatePeriod.monthLabel(month, long: true);
  }

  /// Subjudul periode untuk kartu ringkasan keuangan.
  static String periodeSubtitle(DashboardSummary? summary) =>
      'Ringkasan ${periodeLabel(summary)}';

  // ── Ringkasan keuangan (Bagian C) ──────────────────────────────────────

  /// Total pemasukan efektif (Rp).
  static double totalIncome(DashboardSummary? summary) =>
      summary?.totalIncome ?? 0;

  /// Realisasi pengeluaran bulan aktif (Rp).
  static double currentExpense(DashboardSummary? summary) =>
      summary?.currentExpense ?? 0;

  /// Arus kas bersih (Rp); negatif berarti pengeluaran melebihi pemasukan.
  static double netCashflow(DashboardSummary? summary) =>
      summary?.netCashflow ?? 0;

  /// Batas anggaran bulanan (Rp).
  static double monthlyBudget(DashboardSummary? summary) =>
      summary?.monthlyBudget ?? 0;

  /// Sisa anggaran nyata (Rp).
  ///
  /// **Berbeda** dari [projectedEndBalance]: nilai ini adalah
  /// `monthly_budget - current_expense` (uang yang benar-benar masih boleh
  /// dibelanjakan), bukan proyeksi saldo akhir bulan.
  static double realRemainingBudget(DashboardSummary? summary) =>
      summary?.realRemainingBudget ?? 0;

  /// Saldo akhir bulan yang diproyeksikan model (Rp).
  ///
  /// **Berbeda** dari [realRemainingBudget]: angka ini sudah memperhitungkan
  /// estimasi pengeluaran sisa bulan, sehingga hanya layak ditampilkan bila
  /// model tersedia (lihat [projectionAvailable]).
  static double projectedEndBalance(DashboardSummary? summary) =>
      summary?.projectedEndBalance ?? 0;

  /// `true` bila belum ada anggaran untuk periode ini.
  static bool hasNoBudget(DashboardSummary? summary) =>
      summary == null || summary.hasNoBudget;

  /// Label sumber angka pemasukan, mis. `Dari transaksi`.
  ///
  /// Bila backend memakai anggaran sebagai pengganti pemasukan, UI wajib
  /// memberi tahu pengguna bahwa angkanya estimasi.
  static String incomeSourceLabel(DashboardSummary? summary) =>
      (summary?.incomeSource ?? IncomeSource.kosong).label;

  /// `true` bila pemasukan berasal dari anggaran, bukan transaksi nyata.
  static bool incomeIsEstimated(DashboardSummary? summary) =>
      summary?.incomeIsEstimated ?? true;

  /// Persentase anggaran terpakai menurut realisasi (0–100).
  static double utilizationPercent(DashboardSummary? summary) {
    final percent = summary?.actualUtilizationPct ?? 0;
    if (percent.isNaN) return 0;
    return percent.clamp(0, 100).toDouble();
  }

  // ── Status risiko (Bagian F) ───────────────────────────────────────────

  /// Risiko yang paling relevan: realisasi terbaru bila tersedia.
  ///
  /// Backend selalu mengirim `real_risk_status` yang dihitung saat baca,
  /// sehingga nilainya tidak pernah basi. Bila `null` (mis. belum ada
  /// anggaran), dipakai `risk_status` snapshot.
  static RiskStatus riskStatus(DashboardSummary? summary) =>
      summary?.effectiveRiskStatus ?? RiskStatus.safe;

  /// Label risiko berbahasa Indonesia, mis. `Aman`.
  static String riskLabel(DashboardSummary? summary) =>
      riskStatus(summary).label;

  /// `true` bila risiko bukan `safe`.
  static bool riskNeedsAttention(DashboardSummary? summary) =>
      riskStatus(summary).needsAttention;

  /// Warna aksen untuk [riskStatus].
  static Color riskColor(DashboardSummary? summary) =>
      switch (riskStatus(summary)) {
        RiskStatus.safe => AppColors.successDark,
        RiskStatus.warning => AppColors.warningDark,
        RiskStatus.overbudget => AppColors.dangerDark,
      };

  /// Ringkasan satu kalimat berbasis realisasi, tanpa rekomendasi karangan.
  static String riskDescription(DashboardSummary? summary) {
    if (summary == null) return 'Ringkasan belum tersedia.';
    if (hasNoBudget(summary)) {
      return 'Belum ada anggaran untuk periode ini, sehingga status risiko '
          'belum dapat dihitung.';
    }
    final percent = utilizationPercent(summary).toStringAsFixed(1);
    return 'Anggaran terpakai $percent% dari batas bulanan. '
        'Status dihitung dari realisasi terbaru.';
  }

  // ── Ketersediaan prediksi (Bagian F) ───────────────────────────────────

  /// Status artefak ML; tentukan apakah angka proyeksi boleh ditampilkan.
  static ModelStatus modelStatus(DashboardSummary? summary) =>
      summary?.modelStatus ?? ModelStatus.unknown;

  /// `true` hanya bila backend menyatakan model benar-benar berjalan.
  ///
  /// Saat `false`, UI **tidak** boleh menyajikan `projected_end_balance` atau
  /// `ml_predicted_expense` sebagai hasil prediksi yang sah.
  static bool projectionAvailable(DashboardSummary? summary) =>
      summary != null && summary.modelStatus.isAvailable;

  /// Penjelasan mengapa prediksi tidak dapat ditampilkan.
  ///
  /// String kosong bila model tersedia, sehingga aman dipakai langsung pada
  /// widget `if`.
  static String modelStatusMessage(DashboardSummary? summary) {
    final status = modelStatus(summary);
    return status.isAvailable ? '' : status.message;
  }

  /// Label singkat status model untuk chip, mis. `Model aktif`.
  static String modelStatusLabel(DashboardSummary? summary) =>
      modelStatus(summary).label;

  /// `true` bila snapshot prediksi usang (`prediction_state == stale`).
  static bool isStale(DashboardSummary? summary) => summary?.isStale ?? false;

  /// Kesegaran snapshot prediksi.
  static PredictionState predictionState(DashboardSummary? summary) =>
      summary?.predictionState ?? PredictionState.never;

  /// Label kesegaran snapshot, mis. `Perlu diperbarui`.
  static String predictionStateLabel(DashboardSummary? summary) =>
      predictionState(summary).label;

  /// Peringatan resmi artefak ML (`usage_warning`); wajib ditampilkan bila ada.
  ///
  /// `null` bila backend tidak mengirim peringatan.
  static String? usageWarning(DashboardSummary? summary) =>
      summary?.usageWarning;

  /// `true` bila ada `usage_warning` yang perlu ditampilkan.
  static bool hasUsageWarning(DashboardSummary? summary) =>
      summary?.usageWarning != null;

  /// Proyeksi pengeluaran 7 hari (Rp); `null` bila model tidak tersedia.
  ///
  /// Backend hanya mengisi `projected_7d_expense` bila riwayat mencukupi.
  static double? projected7dExpense(DashboardSummary? summary) {
    if (!projectionAvailable(summary)) return null;
    return summary?.projected7dExpense;
  }

  /// Horizon proyeksi dalam hari (default 7).
  static int predictionHorizonDays(DashboardSummary? summary) =>
      summary?.predictionHorizonDays ?? 7;

  /// `true` bila angka akhir bulan (`projected_end_balance`) boleh ditampilkan
  /// sebagai hasil prediksi yang sah.
  ///
  /// Syaratnya model tersedia **dan** snapshot belum usang.
  static bool canShowEndBalancePrediction(DashboardSummary? summary) =>
      projectionAvailable(summary) && !isStale(summary);

  // ── Grafik tren harian (Bagian D) ──────────────────────────────────────

  /// Deret grafik dari `daily_trend` apa adanya.
  ///
  /// Bila backend tidak mengirim deret, hasilnya kosong sehingga widget
  /// menampilkan keadaan kosong — bukan grafik karangan.
  static List<DashboardTrendPoint> trendPoints(DashboardSummary? summary) {
    final trend = summary?.dailyTrend ?? const <DailyTrendPoint>[];
    return trend
        .map(
          (point) => DashboardTrendPoint(
            label: '${point.day}',
            day: point.day,
            actual: point.cumulativeActual,
            projected: point.cumulativeProjected,
            dailyExpense: point.dailyExpense,
          ),
        )
        .toList(growable: false);
  }

  /// `true` bila ada minimal dua titik untuk digambar.
  static bool hasTrend(DashboardSummary? summary) =>
      trendPoints(summary).length > 1;

  /// Subjudul kartu grafik.
  static String trendSubtitle(DashboardSummary? summary) {
    final points = trendPoints(summary);
    if (points.isEmpty) return 'Tren harian bulan ini';
    final lastDay = points.last.day;
    return 'Kumulatif harian 1–$lastDay • ${periodeLabel(summary)}';
  }

  // ── Rincian kategori (Bagian F) ────────────────────────────────────────

  /// Rincian kategori terurut dari realisasi terbesar.
  ///
  /// Hanya kategori dengan realisasi > 0 yang dikembalikan agar daftar tidak
  /// dipenuhi baris nol.
  static List<CategoryPredictionItem> categoryBreakdown(
    DashboardSummary? summary,
  ) {
    final items = summary?.topCategories ?? const <CategoryPredictionItem>[];
    return items.where((item) => item.hasActual).toList(growable: false);
  }

  /// `true` bila ada kategori berpengeluaran untuk ditampilkan.
  static bool hasCategoryBreakdown(DashboardSummary? summary) =>
      categoryBreakdown(summary).isNotEmpty;

  /// Total realisasi dari seluruh kategori (Rp).
  ///
  /// Dipakai sebagai penyebut bar proporsi; `0` bila tidak ada data.
  static double categoryTotal(DashboardSummary? summary) =>
      categoryBreakdown(summary)
          .fold<double>(0, (total, item) => total + item.actualExpense);

  /// Porsi [item] terhadap [categoryTotal] dalam persen (0–100).
  ///
  /// Memakai `share_percent` dari backend bila masuk akal; jika tidak, dihitung
  /// dari realisasi. Hasil selalu di antara 0 dan 100.
  static double categoryShare(
    DashboardSummary? summary,
    CategoryPredictionItem item,
  ) {
    final total = categoryTotal(summary);
    final computed = total <= 0 ? 0.0 : (item.actualExpense / total) * 100;
    final percent = item.sharePercent > 0 ? item.sharePercent : computed;
    if (percent.isNaN) return 0;
    return percent.clamp(0, 100).toDouble();
  }

  /// Warna bar kategori ditentukan dari peringkatnya agar stabil per periode.
  static Color categoryColor(DashboardSummary? summary, String kategori) {
    final items = categoryBreakdown(summary);
    final index = items.indexWhere((item) => item.kategori == kategori);
    const palette = <Color>[
      AppColors.primary,
      AppColors.stepIndicator,
      AppColors.accentBlue,
      AppColors.successDark,
      AppColors.warningDark,
      AppColors.dangerDark,
      AppColors.textSecondary,
    ];
    if (index < 0) return AppColors.textSecondary;
    return palette[index % palette.length];
  }

  // ── Transaksi terbaru (Bagian E) ───────────────────────────────────────

  /// Transaksi terbaru apa adanya dari `recent_transactions`.
  ///
  /// Backend sudah membatasi 8 baris, jadi daftar ini tidak dipotong lagi.
  static List<Transaction> recentTransactions(DashboardSummary? summary) =>
      summary?.recentTransactions ?? const <Transaction>[];

  /// `true` bila ada transaksi terbaru untuk ditampilkan.
  static bool hasRecentTransactions(DashboardSummary? summary) =>
      recentTransactions(summary).isNotEmpty;

  // ── Keadaan kosong ─────────────────────────────────────────────────────

  /// `true` bila periode ini belum punya satu pun angka berarti.
  ///
  /// Dipakai untuk memilih tampilan kosong yang jujur, bukan dashboard berisi
  /// nol semua.
  static bool isEmptyPeriod(DashboardSummary? summary) {
    if (summary == null) return true;
    return summary.totalIncome <= 0 &&
        summary.currentExpense <= 0 &&
        summary.recentTransactions.isEmpty &&
        summary.categoryBreakdown.isEmpty &&
        summary.dailyTrend.isEmpty;
  }
}
