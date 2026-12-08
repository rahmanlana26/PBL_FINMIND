import 'package:flutter/material.dart';

import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/budget_prediction.dart';

/// Satu baris rincian pengeluaran per kategori pada halaman Anggaran.
///
/// Nilainya berasal dari `category_predictions.breakdown` milik
/// [BudgetPrediction] — yaitu **realisasi** dan **estimasi** pengeluaran per
/// kategori, **bukan** batas anggaran per kategori. Backend tidak menyimpan
/// anggaran per kategori sama sekali, sehingga label UI tidak boleh menyiratkan
/// sebaliknya.
class AnggaranCategoryRow {
  const AnggaranCategoryRow({
    required this.kategori,
    required this.actualExpense,
    required this.predictedExpense,
    required this.sharePercent,
    required this.icon,
    required this.color,
    required this.backgroundColor,
  });

  /// Nama kategori apa adanya dari backend.
  final String kategori;

  /// Realisasi pengeluaran kategori pada periode aktif (Rp).
  final double actualExpense;

  /// Estimasi akhir bulan untuk kategori ini (Rp).
  ///
  /// Ini **estimasi turunan** (realisasi dikalikan laju menuju akhir bulan),
  /// bukan keluaran model per kategori — lihat dokumentasi
  /// `CategoryPredictionItem`.
  final double predictedExpense;

  /// Porsi [actualExpense] terhadap total realisasi (0–100).
  final double sharePercent;

  /// Ikon tampilan untuk kategori ini.
  final IconData icon;

  /// Warna aksen kategori.
  final Color color;

  /// Warna latar lembut ikon kategori.
  final Color backgroundColor;

  /// `true` bila kategori ini sudah punya realisasi.
  bool get hasActual => actualExpense > 0;

  /// `true` bila estimasi berbeda dari realisasi (layak ditampilkan).
  bool get hasPredictionGap => (predictedExpense - actualExpense).abs() >= 1;
}

/// Helper pemetaan [BudgetPrediction] (kontrak `app/schemas/budget.py`) ke nilai
/// tampilan halaman Anggaran.
///
/// Seluruh angka diambil apa adanya dari respons backend (`GET /api/budgets`,
/// `GET /api/budgets/{YYYY-MM}`, `POST /api/budgets`,
/// `PUT /api/budgets/{YYYY-MM}`); helper ini **tidak** menghitung total yang
/// tidak dikirim backend, tidak mengarang anggaran per kategori, dan tidak
/// menyediakan nilai cadangan saat data kosong.
abstract final class AnggaranView {
  // ── Periode ────────────────────────────────────────────────────────────

  /// Label periode panjang, mis. `Oktober 2024`.
  ///
  /// Memakai `periode_bulan` dari backend agar yang tampil selalu periode yang
  /// benar-benar dimuat, bukan bulan perangkat.
  static String periodeLabel(BudgetPrediction? budget) {
    final month = budget?.periodeBulan ?? '';
    if (!DatePeriod.isValidMonth(month)) return 'Belum ada periode';
    return DatePeriod.monthLabel(month, long: true);
  }

  /// Label periode ringkas, mis. `Okt 2024`.
  static String periodeLabelShort(BudgetPrediction? budget) {
    final month = budget?.periodeBulan ?? '';
    if (!DatePeriod.isValidMonth(month)) return '—';
    return DatePeriod.monthLabel(month);
  }

  /// Periode `YYYY-MM` yang dipakai untuk request; `null` bila tidak valid.
  ///
  /// Nilai inilah yang boleh dikirim ke `GET /api/budgets/{YYYY-MM}`,
  /// `POST /api/budgets`, dan `PUT /api/budgets/{YYYY-MM}` — label seperti
  /// `Okt 2024` akan ditolak backend dengan HTTP 400.
  static String? apiMonth(BudgetPrediction? budget) {
    final month = budget?.periodeBulan ?? '';
    return DatePeriod.isValidMonth(month) ? month : null;
  }

  /// `true` bila [month] berformat `YYYY-MM` sehingga aman dikirim ke API.
  static bool isValidApiMonth(String? month) =>
      month != null && DatePeriod.isValidMonth(month);

  // ── Anggaran bulanan (Bagian B) ────────────────────────────────────────

  /// Batas anggaran bulanan (`monthly_budget`), Rp.
  static double monthlyBudget(BudgetPrediction? budget) =>
      budget?.monthlyBudget ?? 0;

  /// Realisasi pengeluaran bulan ini (`current_expense`), Rp.
  static double currentExpense(BudgetPrediction? budget) =>
      budget?.currentExpense ?? 0;

  /// Sisa anggaran nyata (`real_remaining_budget`), Rp.
  ///
  /// **Berbeda** dari [projectedEndBalance]: nilai ini adalah
  /// `monthly_budget - current_expense` — uang yang benar-benar masih boleh
  /// dibelanjakan menurut realisasi, tanpa memakai angka model sama sekali.
  static double realRemainingBudget(BudgetPrediction? budget) =>
      budget?.realRemainingBudget ?? 0;

  /// Saldo akhir bulan yang diproyeksikan (`projected_end_balance`), Rp.
  ///
  /// **Berbeda** dari [realRemainingBudget]: angka ini sudah memperhitungkan
  /// estimasi pengeluaran sisa bulan, sehingga hanya layak ditampilkan bila
  /// model benar-benar berjalan (lihat [canShowProjection]).
  static double projectedEndBalance(BudgetPrediction? budget) =>
      budget?.projectedEndBalance ?? 0;

  /// `true` bila periode ini belum punya anggaran (`monthly_budget <= 0`).
  static bool hasNoBudget(BudgetPrediction? budget) =>
      budget == null || budget.hasNoBudget;

  /// Persentase anggaran terpakai menurut realisasi (0–100+).
  ///
  /// Dihitung dari angka backend (`current_expense / monthly_budget`); `0` bila
  /// anggaran belum diisi. Nilai di atas 100 berarti anggaran terlampaui.
  static double utilizationPercent(BudgetPrediction? budget) {
    final percent = budget?.utilizationPercent ?? 0;
    if (percent.isNaN || percent.isInfinite) return 0;
    return percent < 0 ? 0 : percent;
  }

  /// Rasio progres untuk widget bar (selalu 0–1).
  static double utilizationFraction(BudgetPrediction? budget) =>
      (utilizationPercent(budget) / 100).clamp(0.0, 1.0);

  /// Teks persentase terpakai, mis. `67.5%`.
  static String utilizationLabel(BudgetPrediction? budget) =>
      '${utilizationPercent(budget).toStringAsFixed(1)}%';

  /// Label untuk angka [realRemainingBudget], mis. `Sisa anggaran`.
  static String remainingLabel(BudgetPrediction? budget) {
    if (hasNoBudget(budget)) return 'Belum diatur';
    return realRemainingBudget(budget) >= 0 ? 'Sisa anggaran' : 'Kelebihan';
  }

  // ── Status risiko & prediksi (Bagian E) ────────────────────────────────

  /// Risiko periode aktif (`risk_status`).
  static RiskStatus riskStatus(BudgetPrediction? budget) =>
      budget?.riskStatus ?? RiskStatus.safe;

  /// Label risiko berbahasa Indonesia, mis. `Aman`.
  static String riskLabel(BudgetPrediction? budget) => riskStatus(budget).label;

  /// `true` bila risiko bukan `safe`.
  static bool riskNeedsAttention(BudgetPrediction? budget) =>
      riskStatus(budget).needsAttention;

  /// Warna aksen untuk [riskStatus].
  static Color riskColor(BudgetPrediction? budget) =>
      switch (riskStatus(budget)) {
        RiskStatus.safe => AppColors.successDark,
        RiskStatus.warning => AppColors.warningDark,
        RiskStatus.overbudget => AppColors.dangerDark,
      };

  /// Status artefak ML (`model_status`).
  static ModelStatus modelStatus(BudgetPrediction? budget) =>
      budget?.modelStatus ?? ModelStatus.unknown;

  /// `true` hanya bila backend menyatakan model benar-benar berjalan.
  ///
  /// Saat `false`, UI **tidak** boleh menyajikan `projected_end_balance` atau
  /// `ml_predicted_expense` sebagai hasil prediksi yang sah.
  static bool projectionAvailable(BudgetPrediction? budget) =>
      budget != null && budget.modelStatus.isAvailable;

  /// Kesegaran snapshot prediksi (`prediction_state`).
  static PredictionState predictionState(BudgetPrediction? budget) =>
      budget?.predictionState ?? PredictionState.never;

  /// Label kesegaran snapshot, mis. `Perlu diperbarui`.
  static String predictionStateLabel(BudgetPrediction? budget) =>
      predictionState(budget).label;

  /// `true` bila snapshot usang (`prediction_state == stale`).
  static bool isStale(BudgetPrediction? budget) => budget?.isStale ?? false;

  /// `true` bila angka akhir bulan boleh ditampilkan sebagai hasil prediksi.
  ///
  /// Syaratnya model tersedia **dan** snapshot belum usang, agar proyeksi basi
  /// tidak tampil seolah-olah kondisi terkini.
  static bool canShowProjection(BudgetPrediction? budget) =>
      projectionAvailable(budget) && !isStale(budget);

  /// Estimasi pengeluaran akhir bulan (`ml_predicted_expense`), Rp.
  ///
  /// `null` bila proyeksi tidak layak ditampilkan (lihat [canShowProjection]),
  /// sehingga UI tidak pernah menampilkan angka model sebagai fakta.
  static double? mlPredictedExpense(BudgetPrediction? budget) {
    if (!canShowProjection(budget)) return null;
    return budget!.mlPredictedExpense;
  }

  /// Batas bawah interval proyeksi; `null` bila tidak layak/tersedia.
  static double? lowerBound(BudgetPrediction? budget) {
    if (!canShowProjection(budget)) return null;
    return budget!.lowerBound;
  }

  /// Batas atas interval proyeksi; `null` bila tidak layak/tersedia.
  static double? upperBound(BudgetPrediction? budget) {
    if (!canShowProjection(budget)) return null;
    return budget!.upperBound;
  }

  /// Teks interval keyakinan, mis. `Rp 1.300.000 – Rp 1.800.000`.
  ///
  /// `null` bila model tidak menerbitkan kedua batas, agar UI menampilkan
  /// penjelasan alih-alih rentang kosong.
  static String? intervalLabel(BudgetPrediction? budget) {
    final lower = lowerBound(budget);
    final upper = upperBound(budget);
    if (lower == null || upper == null) return null;
    return '${formatRupiah(lower)} – ${formatRupiah(upper)}';
  }

  /// Peringatan resmi artefak ML (`usage_warning`); wajib ditampilkan bila ada.
  static String? usageWarning(BudgetPrediction? budget) => budget?.usageWarning;

  /// `true` bila ada `usage_warning` yang perlu ditampilkan.
  static bool hasUsageWarning(BudgetPrediction? budget) =>
      budget?.usageWarning != null;

  /// Penjelasan mengapa prediksi tidak dapat ditampilkan.
  ///
  /// String kosong bila proyeksi layak ditampilkan, sehingga aman dipakai
  /// langsung pada widget `if`.
  static String projectionUnavailableMessage(BudgetPrediction? budget) {
    if (budget == null) return 'Anggaran belum dimuat dari server.';
    if (!budget.modelStatus.isAvailable) return budget.modelStatus.message;
    if (isStale(budget)) {
      return 'Prediksi periode ini sudah usang karena data berubah. '
          'Angka proyeksi disembunyikan sampai prediksi diperbarui.';
    }
    return '';
  }

  /// Disclaimer yang wajib menyertai angka proyeksi.
  ///
  /// `null` bila proyeksi tidak ditampilkan atau snapshot masih segar.
  static String? projectionDisclaimer(BudgetPrediction? budget) {
    if (!canShowProjection(budget)) return null;
    if (budget!.predictionState != PredictionState.fresh) {
      return 'Proyeksi bersifat estimasi dari model, bukan angka pasti.';
    }
    return null;
  }

  /// Keterangan tambahan tentang kualitas data proyeksi (riwayat & konsistensi).
  ///
  /// `null` bila backend tidak mengirim informasi yang relevan.
  static String? dataQualityNote(BudgetPrediction? budget) {
    if (budget == null) return null;
    final notes = <String>[];
    final historyDays = budget.historyDays;
    if (historyDays != null && historyDays > 0) {
      notes.add('Riwayat $historyDays hari');
    }
    final transactionCount = budget.transactionCount;
    if (transactionCount != null && transactionCount > 0) {
      notes.add('$transactionCount transaksi');
    }
    if (budget.amountsConsistent == false) {
      notes.add('nominal belum konsisten dengan database');
    }
    final asOf = budget.asOfDate;
    if (asOf != null && asOf.trim().isNotEmpty) {
      final parsed = DatePeriod.tryParseApiDate(asOf);
      notes.add(
        parsed == null ? 'Per $asOf' : 'Per ${DatePeriod.dateLabel(parsed)}',
      );
    }
    return notes.isEmpty ? null : notes.join(' • ');
  }

  // ── Rincian pengeluaran per kategori (Bagian D) ────────────────────────

  /// Baris rincian dari `category_predictions.breakdown`, terurut dari
  /// realisasi terbesar.
  ///
  /// Hanya kategori dengan realisasi > 0 yang dikembalikan agar daftar tidak
  /// dipenuhi baris nol. Backend tidak mengirim anggaran per kategori, jadi
  /// setiap baris di sini adalah **pengeluaran**, bukan batas.
  static List<AnggaranCategoryRow> categoryRows(BudgetPrediction? budget) {
    if (budget == null) return const [];
    final rows = budget.categoryBreakdown.where((item) => item.hasActual).map((
      item,
    ) {
      final visual = _visualFor(item.kategori);
      return AnggaranCategoryRow(
        kategori: item.kategori,
        actualExpense: item.actualExpense,
        predictedExpense: item.predictedExpense,
        sharePercent: item.sharePercent,
        icon: visual.icon,
        color: visual.color,
        backgroundColor: visual.backgroundColor,
      );
    }).toList();
    rows.sort((a, b) => b.actualExpense.compareTo(a.actualExpense));
    return List.unmodifiable(rows);
  }

  /// `true` bila ada kategori berpengeluaran untuk ditampilkan.
  static bool hasCategoryRows(BudgetPrediction? budget) =>
      categoryRows(budget).isNotEmpty;

  /// Total realisasi dari seluruh kategori (Rp); `0` bila tidak ada data.
  static double categoryActualTotal(BudgetPrediction? budget) =>
      categoryRows(budget)
          .fold<double>(0, (total, row) => total + row.actualExpense);

  /// Total estimasi akhir bulan dari seluruh kategori (Rp).
  static double categoryPredictedTotal(BudgetPrediction? budget) =>
      categoryRows(budget)
          .fold<double>(0, (total, row) => total + row.predictedExpense);

  /// Porsi [row] terhadap total realisasi (0–100).
  ///
  /// Memakai `share_percent` backend bila masuk akal; jika tidak, dihitung dari
  /// realisasi. Hasil selalu antara 0 dan 100.
  static double categoryShare(
    BudgetPrediction? budget,
    AnggaranCategoryRow row,
  ) {
    final total = categoryActualTotal(budget);
    final computed = total <= 0 ? 0.0 : (row.actualExpense / total) * 100;
    final percent = row.sharePercent > 0 ? row.sharePercent : computed;
    if (percent.isNaN || percent.isInfinite) return 0;
    return percent.clamp(0, 100).toDouble();
  }

  /// Teks porsi kategori, mis. `62.9%`.
  static String categoryShareLabel(
    BudgetPrediction? budget,
    AnggaranCategoryRow row,
  ) => '${categoryShare(budget, row).toStringAsFixed(1)}%';

  // ── Pilihan periode (Bagian F) ─────────────────────────────────────────

  /// `true` bila belum ada satu pun anggaran tersimpan (riwayat kosong).
  static bool isHistoryEmpty(List<BudgetPrediction> budgets) => budgets.isEmpty;

  /// Pilihan periode untuk pemilih bulan: seluruh periode backend + [extra].
  ///
  /// [extra] dipakai agar bulan berjalan tetap dapat dipilih meski backend
  /// belum pernah menyimpan anggaran untuk bulan itu (hari pertama pemakaian).
  /// Hasil terurut menurun (terbaru lebih dulu).
  static List<String> monthOptions(
    List<BudgetPrediction> budgets, {
    String? extra,
  }) {
    final months = <String>{};
    for (final budget in budgets) {
      if (DatePeriod.isValidMonth(budget.periodeBulan)) {
        months.add(budget.periodeBulan.trim());
      }
    }
    if (isValidApiMonth(extra)) months.add(extra!.trim());
    final list = months.toList()..sort((a, b) => b.compareTo(a));
    return List.unmodifiable(list);
  }

  /// Menggeser [month] (`YYYY-MM`) sebanyak [delta] bulan.
  ///
  /// Dipakai tombol "bulan sebelumnya"/"bulan berikutnya". Mengembalikan `null`
  /// bila [month] tidak valid.
  static String? shiftMonth(String month, int delta) {
    if (!DatePeriod.isValidMonth(month)) return null;
    final parts = month.trim().split('-');
    final year = int.tryParse(parts[0]);
    final index = int.tryParse(parts[1]);
    if (year == null || index == null) return null;
    final shifted = DateTime(year, index + delta);
    return DatePeriod.toApiMonth(shifted);
  }

  // ── Internal ───────────────────────────────────────────────────────────

  /// Memetakan nama kategori backend ke ikon/warna dari [AppConstants].
  ///
  /// Nama tak dikenal tetap ditampilkan (memakai ikon & warna netral) karena
  /// kategori kustom pengguna sah adanya — data anggaran tidak boleh
  /// disembunyikan hanya karena tidak ada di daftar kanonis.
  static ({IconData icon, Color color, Color backgroundColor}) _visualFor(
    String kategori,
  ) {
    final trimmed = kategori.trim();
    if (trimmed.isEmpty) {
      return (
        icon: Icons.tag,
        color: AppColors.textSecondary,
        backgroundColor: AppColors.surfaceSecondary,
      );
    }
    final resolved = AppConstants.resolveCategory(trimmed);
    if (!resolved.matches(trimmed)) {
      return (
        icon: Icons.label_outline,
        color: AppColors.textSecondary,
        backgroundColor: AppColors.surfaceSecondary,
      );
    }
    return (
      icon: resolved.icon,
      color: resolved.color,
      backgroundColor: resolved.backgroundColor,
    );
  }
}
