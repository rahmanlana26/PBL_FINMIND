import 'package:flutter/material.dart';

import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/ml_prediction.dart';

/// Satu baris analisis kategori dari [MlPrediction.categoryPredictions].
///
/// Berbeda dari halaman Anggaran (yang membaca
/// `category_predictions.breakdown` berbentuk objek pada `BudgetPrediction`),
/// `MlPrediction.category_predictions` adalah **list**. Pemetaan tetap memakai
/// DTO yang sama ([CategoryPredictionItem]) agar tidak ada parsing ganda.
class ForecastCategoryRow {
  const ForecastCategoryRow({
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
  /// **Estimasi turunan** (realisasi × laju menuju akhir bulan), bukan keluaran
  /// model per kategori — lihat dokumentasi [CategoryPredictionItem].
  final double predictedExpense;

  /// Porsi terhadap total realisasi (0–100) menurut backend.
  final double sharePercent;

  /// Ikon tampilan.
  final IconData icon;

  /// Warna aksen kategori.
  final Color color;

  /// Warna latar lembut ikon.
  final Color backgroundColor;

  /// `true` bila kategori ini sudah punya realisasi.
  bool get hasActual => actualExpense > 0;

  /// `true` bila estimasi berbeda dari realisasi (layak ditampilkan).
  bool get hasPredictionGap => (predictedExpense - actualExpense).abs() >= 1;
}

/// Helper pemetaan [MlPrediction] (kontrak `app/schemas/ml_prediction.py`) ke
/// nilai tampilan halaman Expense Forecasting.
///
/// Aturan yang dijaga helper ini:
/// - Angka proyeksi **hanya** dikembalikan bila model benar-benar berjalan
///   ([ModelStatus.ok]) dan snapshot tidak `stale`. Selain itu hasilnya `null`
///   sehingga UI menampilkan alasan, bukan angka karangan.
/// - Setiap besaran tetap terpisah: realisasi ([currentExpense]), prediksi akhir
///   bulan ([mlPredictedExpense]), prediksi tujuh hari ([projected7dExpense]),
///   sisa anggaran nyata ([realRemainingBudget]), dan proyeksi saldo akhir
///   ([projectedEndBalance]) tidak pernah saling menggantikan.
/// - Tidak ada pembagian rata-rata atau interpolasi untuk membuat angka harian:
///   FinMind-ML hanya mengirim **total** 7 hari.
/// - Tidak ada nilai cadangan: `null` berarti "tidak tersedia".
abstract final class ForecastView {
  // ── Periode ────────────────────────────────────────────────────────────

  /// Label periode panjang, mis. `Oktober 2024`.
  static String periodeLabel(MlPrediction? prediction) {
    final month = prediction?.periodeBulan ?? '';
    if (!DatePeriod.isValidMonth(month)) return 'Periode belum dipilih';
    return DatePeriod.monthLabel(month, long: true);
  }

  /// Label periode ringkas, mis. `Okt 2024`.
  static String periodeLabelShort(MlPrediction? prediction) {
    final month = prediction?.periodeBulan ?? '';
    if (!DatePeriod.isValidMonth(month)) return '—';
    return DatePeriod.monthLabel(month);
  }

  /// Periode `YYYY-MM` yang sah untuk request; `null` bila tidak valid.
  static String? apiMonth(MlPrediction? prediction) {
    final month = prediction?.periodeBulan ?? '';
    return DatePeriod.isValidMonth(month) ? month : null;
  }

  /// `true` bila [month] berformat `YYYY-MM`.
  static bool isValidApiMonth(String? month) =>
      month != null && DatePeriod.isValidMonth(month);

  /// Bulan berjalan dalam format `YYYY-MM`.
  static String currentMonth() => DatePeriod.currentApiMonth();

  // ── Status model & kesegaran snapshot (Bagian F) ───────────────────────

  /// Status artefak ML; [ModelStatus.unknown] bila belum ada prediksi.
  static ModelStatus modelStatus(MlPrediction? prediction) =>
      prediction?.modelStatus ?? ModelStatus.unknown;

  /// `true` hanya bila model benar-benar menjawab.
  static bool projectionAvailable(MlPrediction? prediction) =>
      prediction != null && prediction.modelStatus.isAvailable;

  /// Kesegaran snapshot; [PredictionState.never] bila belum ada prediksi.
  static PredictionState predictionState(MlPrediction? prediction) =>
      prediction?.predictionState ?? PredictionState.never;

  /// Label kesegaran snapshot, mis. `Perlu diperbarui`.
  static String predictionStateLabel(MlPrediction? prediction) =>
      predictionState(prediction).label;

  /// `true` bila snapshot usang.
  static bool isStale(MlPrediction? prediction) => prediction?.isStale ?? false;

  /// `true` bila angka akhir bulan boleh ditampilkan sebagai hasil prediksi.
  ///
  /// Mengikuti aturan DTO/Cubit yang sudah ada
  /// ([MlPrediction.isPredictionAvailable] dan [MlPrediction.isStale]); helper
  /// ini tidak menambah syarat baru.
  static bool canShowProjection(MlPrediction? prediction) =>
      projectionAvailable(prediction) && !isStale(prediction);

  /// Penjelasan mengapa proyeksi tidak dapat ditampilkan.
  ///
  /// String kosong bila proyeksi layak ditampilkan, sehingga aman dipakai
  /// langsung pada widget `if`.
  static String projectionUnavailableMessage(MlPrediction? prediction) {
    if (prediction == null) {
      return 'Hasil prediksi belum tersedia untuk periode ini.';
    }
    if (!prediction.modelStatus.isAvailable) {
      return prediction.modelStatus.message;
    }
    if (isStale(prediction)) {
      return 'Prediksi periode ini sudah usang karena data berubah. '
          'Angka proyeksi disembunyikan sampai prediksi dijalankan ulang.';
    }
    return '';
  }

  /// Disclaimer yang wajib menyertai angka proyeksi saat snapshot `stale`.
  ///
  /// `null` bila proyeksi tidak ditampilkan atau prediksi sudah `fresh` —
  /// termasuk `never`, yang sudah punya pesan sendiri lewat [neverMessage].
  static String? staleDisclaimer(MlPrediction? prediction) {
    if (!isStale(prediction)) return null;
    return 'Proyeksi berasal dari snapshot yang tidak lagi mencerminkan '
        'kondisi terbaru. Jalankan ulang prediksi untuk angka terkini.';
  }

  /// Penjelasan untuk [PredictionState.never] — belum ada hasil prediksi.
  static String? neverMessage(MlPrediction? prediction) {
    if (prediction == null) return null;
    if (predictionState(prediction) != PredictionState.never) return null;
    return 'Belum ada hasil prediksi yang tersimpan untuk periode ini. '
        'Jalankan prediksi untuk menghitung proyeksi.';
  }

  /// Peringatan resmi artefak ML (`usage_warning`); wajib ditampilkan bila ada.
  static String? usageWarning(MlPrediction? prediction) =>
      prediction?.usageWarning;

  // ── Anggaran & realisasi (Bagian C) ────────────────────────────────────

  /// Batas anggaran bulanan (`monthly_budget`), Rp.
  static double monthlyBudget(MlPrediction? prediction) =>
      prediction?.monthlyBudget ?? 0;

  /// `true` bila periode ini belum punya anggaran.
  static bool hasNoBudget(MlPrediction? prediction) =>
      prediction == null || prediction.monthlyBudget <= 0;

  /// **Realisasi** pengeluaran bulan ini (`current_expense`), Rp.
  ///
  /// Selalu tersedia — ini fakta dari database, bukan prediksi.
  static double currentExpense(MlPrediction? prediction) =>
      prediction?.currentExpense ?? 0;

  /// **Sisa anggaran nyata** (`real_remaining_budget`), Rp.
  ///
  /// `monthly_budget - current_expense`; **bukan** proyeksi. Tetap ditampilkan
  /// walau model tidak berjalan.
  static double realRemainingBudget(MlPrediction? prediction) =>
      prediction?.realRemainingBudget ?? 0;

  /// Persentase anggaran terpakai menurut realisasi (0–100+).
  static double utilizationPercent(MlPrediction? prediction) {
    final percent = prediction?.utilizationPercent ?? 0;
    if (percent.isNaN || percent.isInfinite) return 0;
    return percent < 0 ? 0 : percent;
  }

  /// Rasio progres untuk widget bar (selalu 0–1).
  static double utilizationFraction(MlPrediction? prediction) =>
      (utilizationPercent(prediction) / 100).clamp(0.0, 1.0);

  /// Teks persentase terpakai, mis. `67.5%`.
  static String utilizationLabel(MlPrediction? prediction) =>
      '${utilizationPercent(prediction).toStringAsFixed(1)}%';

  // ── Proyeksi akhir bulan (Bagian C) ────────────────────────────────────

  /// **Estimasi pengeluaran akhir bulan** (`ml_predicted_expense`), Rp.
  ///
  /// `null` bila proyeksi tidak layak ditampilkan (lihat [canShowProjection])
  /// sehingga UI tidak pernah menyajikan angka model sebagai fakta.
  static double? mlPredictedExpense(MlPrediction? prediction) {
    if (!canShowProjection(prediction)) return null;
    return prediction!.mlPredictedExpense;
  }

  /// **Proyeksi saldo akhir bulan** (`projected_end_balance`), Rp.
  ///
  /// Berbeda dari [realRemainingBudget]: angka ini sudah memperhitungkan sisa
  /// pengeluaran menurut model. `null` bila proyeksi tidak layak ditampilkan.
  static double? projectedEndBalance(MlPrediction? prediction) {
    if (!canShowProjection(prediction)) return null;
    return prediction!.projectedEndBalance;
  }

  /// Deviasi laju terhadap kebiasaan (`deviation_pct`), `%`.
  ///
  /// `null` bila model tidak mengirimkannya. Tanda negatif berarti laju lebih
  /// rendah dari kebiasaan.
  static double? deviationPct(MlPrediction? prediction) =>
      prediction?.deviationPct;

  /// Label deviasi, mis. `-6.0%` atau `+12.4%`.
  static String? deviationLabel(MlPrediction? prediction) {
    final value = deviationPct(prediction);
    if (value == null) return null;
    final sign = value > 0 ? '+' : '';
    return '$sign${value.toStringAsFixed(1)}%';
  }

  /// Klasifikasi laju (`level`) dari backend; `null` bila tidak ada.
  static String? level(MlPrediction? prediction) {
    final value = prediction?.level?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  /// Aturan yang mendasari [level]; `null` bila tidak ada.
  static String? levelRule(MlPrediction? prediction) {
    final value = prediction?.levelRule?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  /// Risiko yang paling relevan: realisasi bila ada, jika tidak snapshot.
  static RiskStatus riskStatus(MlPrediction? prediction) =>
      prediction?.realRiskStatus ??
      prediction?.predictedRiskStatus ??
      prediction?.riskStatus ??
      RiskStatus.safe;

  /// Label risiko berbahasa Indonesia, mis. `Aman`.
  static String riskLabel(MlPrediction? prediction) =>
      riskStatus(prediction).label;

  /// Warna aksen untuk risiko.
  static Color riskColor(MlPrediction? prediction) =>
      switch (riskStatus(prediction)) {
        RiskStatus.safe => AppColors.successDark,
        RiskStatus.warning => AppColors.warningDark,
        RiskStatus.overbudget => AppColors.dangerDark,
      };

  // ── Proyeksi tujuh hari (Bagian D) ─────────────────────────────────────

  /// **Total** proyeksi 7 hari (`projected_7d_expense`), Rp.
  ///
  /// Backend hanya mengirim total, **bukan** rincian harian. `null` bila model
  /// tidak berjalan atau riwayat belum mencapai 28 hari.
  static double? projected7dExpense(MlPrediction? prediction) {
    if (!canShowProjection(prediction)) return null;
    return prediction!.projected7dExpense;
  }

  /// Laju pengeluaran mingguan terakhir (`recent_weekly_pace`), Rp.
  ///
  /// Ini **fakta historis** (realisasi 7 hari terakhir), bukan prediksi.
  static double? recentWeeklyPace(MlPrediction? prediction) {
    final value = prediction?.recentWeeklyPace;
    if (value == null || value < 0) return null;
    return value;
  }

  /// Batas bawah interval proyeksi (Rp); `null` bila tidak layak/tersedia.
  static double? lowerBound(MlPrediction? prediction) {
    if (!canShowProjection(prediction)) return null;
    return prediction!.lowerBound;
  }

  /// Batas atas interval proyeksi (Rp); `null` bila tidak layak/tersedia.
  static double? upperBound(MlPrediction? prediction) {
    if (!canShowProjection(prediction)) return null;
    return prediction!.upperBound;
  }

  /// Toleransi interval (Rp); `null` bila tidak tersedia.
  static double? tolerance(MlPrediction? prediction) {
    if (!canShowProjection(prediction)) return null;
    final value = prediction!.tolerance;
    if (value == null || value < 0) return null;
    return value;
  }

  /// Teks rentang estimasi 7 hari, mis. `Rp 800.000 – Rp 1.100.000`.
  ///
  /// `null` bila model tidak menerbitkan kedua batas — UI lalu menampilkan
  /// penjelasan alih-alih rentang kosong.
  static String? intervalLabel(MlPrediction? prediction) {
    final lower = lowerBound(prediction);
    final upper = upperBound(prediction);
    if (lower == null || upper == null) return null;
    return '${formatRupiah(lower)} – ${formatRupiah(upper)}';
  }

  /// Teks toleransi interval, mis. `± Rp 150.000`.
  static String? toleranceLabel(MlPrediction? prediction) {
    final value = tolerance(prediction);
    if (value == null) return null;
    return '± ${formatRupiah(value)}';
  }

  // ── Analisis kategori (Bagian E) ───────────────────────────────────────

  /// Baris analisis dari [MlPrediction.categoryPredictions], terurut dari
  /// realisasi terbesar.
  ///
  /// Hanya kategori dengan realisasi > 0 yang dikembalikan agar daftar tidak
  /// dipenuhi baris nol. Backend tidak mengirim anggaran per kategori, jadi
  /// setiap baris adalah **pengeluaran**, bukan batas.
  static List<ForecastCategoryRow> categoryRows(MlPrediction? prediction) {
    final items = prediction?.categoryPredictions ?? const [];
    if (items.isEmpty) return const [];
    final rows = items.where((item) => item.hasActual).map((item) {
      final visual = _visualFor(item.kategori);
      return ForecastCategoryRow(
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
  static bool hasCategoryRows(MlPrediction? prediction) =>
      categoryRows(prediction).isNotEmpty;

  /// Total realisasi seluruh kategori (Rp).
  static double categoryActualTotal(MlPrediction? prediction) =>
      categoryRows(prediction)
          .fold<double>(0, (total, row) => total + row.actualExpense);

  /// Total estimasi akhir bulan seluruh kategori (Rp).
  static double categoryPredictedTotal(MlPrediction? prediction) =>
      categoryRows(prediction)
          .fold<double>(0, (total, row) => total + row.predictedExpense);

  /// Porsi [row] terhadap total realisasi (0–100).
  ///
  /// Memakai `share_percent` backend bila masuk akal; jika tidak, dihitung dari
  /// realisasi. Selalu di antara 0 dan 100.
  static double categoryShare(
    MlPrediction? prediction,
    ForecastCategoryRow row,
  ) {
    final total = categoryActualTotal(prediction);
    final computed = total <= 0 ? 0.0 : (row.actualExpense / total) * 100;
    final percent = row.sharePercent > 0 ? row.sharePercent : computed;
    if (percent.isNaN || percent.isInfinite) return 0;
    return percent.clamp(0, 100).toDouble();
  }

  /// Teks porsi kategori, mis. `42.5%`.
  static String categoryShareLabel(
    MlPrediction? prediction,
    ForecastCategoryRow row,
  ) => '${categoryShare(prediction, row).toStringAsFixed(1)}%';

  // ── Keterangan kualitas data ───────────────────────────────────────────

  /// Ringkasan asal angka, mis. `Riwayat 45 hari • 120 transaksi • Per 31 Okt 2024`.
  ///
  /// `null` bila backend tidak mengirim informasi yang relevan.
  static String? dataQualityNote(MlPrediction? prediction) {
    if (prediction == null) return null;
    final notes = <String>[];
    if (prediction.historyDays > 0) {
      notes.add('Riwayat ${prediction.historyDays} hari');
    }
    if (prediction.transactionCount > 0) {
      notes.add('${prediction.transactionCount} transaksi');
    }
    if (!prediction.amountsConsistent) {
      notes.add('nominal belum konsisten dengan database');
    }
    final asOf = prediction.asOfDate;
    if (asOf != null && asOf.trim().isNotEmpty) {
      final parsed = DatePeriod.tryParseApiDate(asOf);
      notes.add(
        parsed == null ? 'Per $asOf' : 'Per ${DatePeriod.dateLabel(parsed)}',
      );
    }
    return notes.isEmpty ? null : notes.join(' • ');
  }

  // ── Internal ───────────────────────────────────────────────────────────

  /// Memetakan nama kategori backend ke ikon/warna dari [AppConstants].
  ///
  /// Nama tak dikenal tetap ditampilkan dengan ikon netral karena kategori
  /// kustom pengguna sah adanya.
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
