import 'package:flutter/material.dart';

import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/budget_prediction.dart';
import 'package:finmind/data/models/dashboard_summary.dart';
import 'package:finmind/data/models/ml_prediction.dart';

/// Jenis informasi rekomendasi.
///
/// Setiap jenis punya ikon, warna, dan badge sendiri agar pengguna dapat
/// membedakan **fakta realisasi**, **estimasi model**, dan **peringatan data**
/// tanpa membaca teks panjang. Nilai enum ini juga menjadi bagian dari
/// [RecommendationItem.id] sehingga satu daftar tidak pernah memuat dua kartu
/// berjenis sama.
enum RecommendationKind {
  /// Ringkasan pengeluaran aktual periode ini.
  spending,

  /// Kategori dengan realisasi terbesar.
  topCategory,

  /// Pemanfaatan anggaran bulanan (realisasi terhadap batas).
  budgetUtilization,

  /// Status risiko anggaran (`risk_status`).
  riskStatus,

  /// Informasi proyeksi dari FinMind-ML.
  prediction,

  /// Peringatan kualitas data / layanan ML.
  dataQuality,
}

/// Satu kartu informasi rekomendasi yang seluruh isinya berasal dari backend.
///
/// Tidak ada angka karangan: setiap nilai dibentuk dari field DTO yang
/// didokumentasikan pada [source], sehingga dapat ditelusuri balik ke respons
/// API.
class RecommendationItem {
  const RecommendationItem({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.badgeLabel,
    required this.badgeVariant,
    required this.icon,
    required this.accentColor,
    required this.iconBackgroundColor,
    required this.priority,
    required this.source,
    this.highlightText,
    this.category,
  });

  /// Jenis informasi; unik di dalam satu daftar.
  final RecommendationKind kind;

  /// Judul kartu, mis. `Pengeluaran Bulan Ini`.
  final String title;

  /// Subjudul penjelas asal angka, mis. `Realisasi dari transaksi tercatat`.
  final String subtitle;

  /// Penjelasan lengkap yang menyebut angka dan field sumbernya.
  final String description;

  /// Label badge singkat, mis. `Realisasi`.
  final String badgeLabel;

  /// Variasi warna badge.
  final PillTagVariant badgeVariant;

  /// Ikon kartu.
  final IconData icon;

  /// Warna aksen ikon.
  final Color accentColor;

  /// Warna latar wadah ikon.
  final Color iconBackgroundColor;

  /// Urutan tampil; makin kecil makin penting.
  final int priority;

  /// Nama field backend yang menjadi sumber kartu ini.
  ///
  /// Dipakai untuk dokumentasi dan pengujian; tidak ditampilkan ke pengguna.
  final String source;

  /// Angka/teks sorotan opsional di samping badge, mis. `Rp 1.350.000`.
  final String? highlightText;

  /// Kategori kanonis terkait, bila kartu membahas satu kategori tertentu.
  final CategoryItem? category;

  /// Kunci unik kartu untuk widget test.
  String get id => kind.name;
}

/// Helper penyusun informasi rekomendasi dari data **aktual** backend.
///
/// Kontrak penting:
/// - Backend **tidak** memiliki endpoint rekomendasi naratif. Semua kartu di
///   sini diturunkan dari `GET /api/dashboard/summary`,
///   `GET /api/ml/predictions/{YYYY-MM}`, dan `GET /api/budgets`.
/// - Tidak ada skor 0–100, potensi penghematan rupiah, target jumlah kategori,
///   maupun batas anggaran per kategori — backend tidak menyediakan field
///   tersebut, jadi helper ini tidak menghitungnya.
/// - Angka proyeksi hanya dipakai bila [MlPrediction.modelStatus] bernilai
///   [ModelStatus.ok]; selain itu kartu prediksi menampilkan alasan
///   ketidaktersediaan ([ModelStatus.message]).
/// - Satu jenis informasi hanya muncul sekali ([RecommendationItem.kind]
///   unik), sehingga daftar tidak pernah duplikat.
abstract final class RecommendationView {
  // ── Identitas periode ──────────────────────────────────────────────────

  /// Label periode aktif, mis. `Oktober 2024`.
  ///
  /// Prioritas sumber: ringkasan dashboard, lalu prediksi ML, lalu bulan
  /// berjalan — sama seperti urutan pemuatan halaman.
  static String periodeLabel(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) {
    final fromSummary = summary?.targetMonth ?? '';
    if (DatePeriod.isValidMonth(fromSummary)) {
      return DatePeriod.monthLabel(fromSummary, long: true);
    }
    final fromPrediction = prediction?.periodeBulan ?? '';
    if (DatePeriod.isValidMonth(fromPrediction)) {
      return DatePeriod.monthLabel(fromPrediction, long: true);
    }
    return DatePeriod.monthLabel(DatePeriod.currentApiMonth(), long: true);
  }

  // ── Angka yang dipakai bersama ─────────────────────────────────────────

  /// Realisasi pengeluaran periode ini (Rp).
  ///
  /// Diambil dari ringkasan dashboard bila tersedia karena nilainya dihitung
  /// saat baca; bila belum ada, dipakai `current_expense` dari prediksi.
  static double currentExpense(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) {
    if (summary != null) return summary.currentExpense;
    return prediction?.currentExpense ?? 0;
  }

  /// Batas anggaran bulanan (Rp).
  static double monthlyBudget(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) {
    if (summary != null) return summary.monthlyBudget;
    return prediction?.monthlyBudget ?? 0;
  }

  /// Sisa anggaran nyata (Rp) — `monthly_budget - current_expense`.
  static double realRemainingBudget(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) {
    if (summary != null) return summary.realRemainingBudget;
    return prediction?.realRemainingBudget ?? 0;
  }

  /// `true` bila periode ini belum punya anggaran.
  static bool hasNoBudget(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) => monthlyBudget(summary, prediction) <= 0;

  /// Persentase anggaran terpakai menurut realisasi (0–100+).
  static double utilizationPercent(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) {
    final budget = monthlyBudget(summary, prediction);
    if (budget <= 0) return 0;
    final percent = (currentExpense(summary, prediction) / budget) * 100;
    if (percent.isNaN || percent.isInfinite) return 0;
    return percent < 0 ? 0 : percent;
  }

  /// Risiko yang paling relevan: realisasi terbaru lebih dipercaya.
  static RiskStatus riskStatus(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) =>
      summary?.effectiveRiskStatus ??
      prediction?.realRiskStatus ??
      prediction?.predictedRiskStatus ??
      prediction?.riskStatus ??
      RiskStatus.safe;

  /// Status artefak ML; [ModelStatus.unknown] bila belum ada prediksi.
  static ModelStatus modelStatus(MlPrediction? prediction) =>
      prediction?.modelStatus ?? ModelStatus.unknown;

  /// `true` hanya bila model benar-benar menjalankan prediksi.
  static bool modelAvailable(MlPrediction? prediction) =>
      prediction != null && prediction.modelStatus.isAvailable;

  /// Kesegaran snapshot prediksi.
  static PredictionState predictionState(MlPrediction? prediction) =>
      prediction?.predictionState ?? PredictionState.never;

  /// `true` bila snapshot prediksi usang.
  static bool isStale(MlPrediction? prediction) => prediction?.isStale ?? false;

  /// `true` bila angka proyeksi akhir bulan boleh ditampilkan.
  ///
  /// Aturannya sama dengan Fase 4.6 (`ForecastView.canShowProjection`): model
  /// tersedia **dan** snapshot belum `stale`. Tidak ada syarat tambahan.
  static bool canShowProjection(MlPrediction? prediction) =>
      modelAvailable(prediction) && !isStale(prediction);

  // ── Kategori ───────────────────────────────────────────────────────────

  /// Baris kategori berpengeluaran, terurut dari realisasi terbesar.
  ///
  /// Memakai `category_breakdown` milik [DashboardSummary] (bentuk **list**)
  /// bila ada; jika belum dimuat, memakai `category_predictions` milik
  /// [MlPrediction] yang juga berbentuk **list**. Keduanya memakai DTO yang
  /// sama ([CategoryPredictionItem]) sehingga tidak ada parsing baru.
  ///
  /// `category_predictions` pada [BudgetPrediction] berbentuk **objek**
  /// (`breakdown`/`by_category`), sehingga **tidak** dipakai di sini: bentuknya
  /// berbeda dan nilainya bisa lebih tua daripada ringkasan.
  static List<CategoryPredictionItem> categoryRows(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) {
    final fromSummary = summary?.categoryBreakdown ?? const [];
    final source = fromSummary.isNotEmpty
        ? fromSummary
        : (prediction?.categoryPredictions ?? const <CategoryPredictionItem>[]);
    final rows = source
        .where((item) => item.kategori.trim().isNotEmpty && item.hasActual)
        .toList();
    rows.sort((a, b) => b.actualExpense.compareTo(a.actualExpense));
    return List.unmodifiable(rows);
  }

  /// `true` bila ada kategori berpengeluaran.
  static bool hasCategoryRows(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) => categoryRows(summary, prediction).isNotEmpty;

  /// Total realisasi seluruh kategori (Rp).
  static double categoryActualTotal(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) => categoryRows(
    summary,
    prediction,
  ).fold<double>(0, (total, row) => total + row.actualExpense);

  /// Porsi [row] terhadap total realisasi (0–100).
  ///
  /// Memakai `share_percent` backend bila masuk akal; bila tidak, dihitung dari
  /// realisasi. Selalu di antara 0 dan 100.
  static double categoryShare(
    DashboardSummary? summary,
    MlPrediction? prediction,
    CategoryPredictionItem row,
  ) {
    final total = categoryActualTotal(summary, prediction);
    final computed = total <= 0 ? 0.0 : (row.actualExpense / total) * 100;
    final percent = row.sharePercent > 0 ? row.sharePercent : computed;
    if (percent.isNaN || percent.isInfinite) return 0;
    return percent.clamp(0, 100).toDouble();
  }

  /// Teks porsi kategori, mis. `44.4%`.
  static String categoryShareLabel(
    DashboardSummary? summary,
    MlPrediction? prediction,
    CategoryPredictionItem row,
  ) => '${categoryShare(summary, prediction, row).toStringAsFixed(1)}%';

  // ── Penyusunan daftar rekomendasi ──────────────────────────────────────

  /// Daftar informasi rekomendasi terurut berdasarkan prioritas.
  ///
  /// Urutan tetap dan dapat diprediksi:
  /// 1. Kondisi pengeluaran ([RecommendationKind.spending]) — selalu ada.
  /// 2. Pemanfaatan anggaran ([RecommendationKind.budgetUtilization]).
  /// 3. Status risiko ([RecommendationKind.riskStatus]).
  /// 4. Kategori terbesar ([RecommendationKind.topCategory]).
  /// 5. Informasi prediksi ([RecommendationKind.prediction]).
  /// 6. Peringatan kualitas data ([RecommendationKind.dataQuality]).
  ///
  /// Kartu dilewati bila datanya tidak dikirim backend (mis. belum ada
  /// anggaran, tidak ada kategori berpengeluaran, atau tidak ada
  /// `usage_warning`). Dengan begitu tidak pernah muncul kartu berisi angka
  /// nol karangan.
  static List<RecommendationItem> items({
    DashboardSummary? summary,
    MlPrediction? prediction,
    BudgetPrediction? budget,
  }) {
    final candidates = <RecommendationItem?>[
      _spendingItem(summary, prediction),
      _utilizationItem(summary, prediction),
      _riskItem(summary, prediction),
      _topCategoryItem(summary, prediction),
      _predictionItem(prediction),
      _dataQualityItem(summary, prediction, budget),
    ];

    // Satu jenis hanya boleh muncul sekali.
    final seen = <RecommendationKind>{};
    final unique = <RecommendationItem>[];
    for (final item in candidates) {
      if (item == null) continue;
      if (seen.add(item.kind)) unique.add(item);
    }
    unique.sort((a, b) => a.priority.compareTo(b.priority));
    return List.unmodifiable(unique);
  }

  /// `true` bila ada minimal satu kartu untuk ditampilkan.
  static bool hasItems({
    DashboardSummary? summary,
    MlPrediction? prediction,
    BudgetPrediction? budget,
  }) => items(
    summary: summary,
    prediction: prediction,
    budget: budget,
  ).isNotEmpty;

  // ── Kartu 1: kondisi pengeluaran ───────────────────────────────────────

  /// Ringkasan realisasi pengeluaran periode ini.
  ///
  /// Sumber: `current_expense` (dan `monthly_budget` bila ada) pada
  /// [DashboardSummary] atau [MlPrediction]. Tidak ada angka penghematan.
  static RecommendationItem? _spendingItem(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) {
    final expense = currentExpense(summary, prediction);
    final budget = monthlyBudget(summary, prediction);
    final hasBudget = budget > 0;

    // Tidak ada realisasi maupun anggaran: tidak ada yang bisa dilaporkan.
    if (expense <= 0 && !hasBudget) return null;

    final percent = utilizationPercent(summary, prediction);
    final remaining = realRemainingBudget(summary, prediction);

    final description = hasBudget
        ? 'Pengeluaran tercatat ${formatRupiah(expense)} dari anggaran '
              '${formatRupiah(budget)} (${percent.toStringAsFixed(1)}%). '
              '${remaining >= 0 ? 'Masih tersedia ${formatRupiah(remaining)}' : 'Anggaran terlampaui ${formatRupiah(remaining.abs())}'}.'
        : 'Pengeluaran tercatat ${formatRupiah(expense)} pada periode ini. '
              'Anggaran bulanan belum diatur. Atur anggaran untuk memantau '
              'batas pengeluaran Anda.';

    return RecommendationItem(
      kind: RecommendationKind.spending,
      title: 'Pengeluaran Bulan Ini',
      subtitle: 'Total transaksi yang sudah dicatat',
      description: description,
      badgeLabel: 'Realisasi',
      badgeVariant: PillTagVariant.info,
      icon: Icons.receipt_long_outlined,
      accentColor: AppColors.stepIndicator,
      iconBackgroundColor: AppColors.lightBlueBackground,
      priority: 10,
      source: hasBudget
          ? 'current_expense, monthly_budget, real_remaining_budget'
          : 'current_expense',
      highlightText: formatRupiah(expense),
    );
  }

  // ── Kartu 2: pemanfaatan anggaran ──────────────────────────────────────

  /// Pemanfaatan anggaran bulanan menurut realisasi.
  ///
  /// Sumber: `monthly_budget`, `current_expense`, `real_remaining_budget`.
  /// Dilewati bila periode ini belum punya anggaran — tidak ada batas untuk
  /// dibandingkan.
  static RecommendationItem? _utilizationItem(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) {
    if (hasNoBudget(summary, prediction)) return null;

    final budget = monthlyBudget(summary, prediction);
    final percent = utilizationPercent(summary, prediction);
    final remaining = realRemainingBudget(summary, prediction);

    final badge = percent >= 100
        ? 'Penuh'
        : (percent >= 80 ? 'Mendekati Batas' : 'Terkendali');
    final variant = percent >= 100
        ? PillTagVariant.danger
        : (percent >= 80 ? PillTagVariant.warning : PillTagVariant.success);
    final isTight = percent >= 80;

    return RecommendationItem(
      kind: RecommendationKind.budgetUtilization,
      title: 'Pemanfaatan Anggaran',
      subtitle: 'Batas bulanan ${formatRupiah(budget)}',
      description: remaining >= 0
          ? 'Anda telah memakai ${percent.toStringAsFixed(1)}% dari anggaran '
                '${formatRupiah(budget)}. Masih tersedia '
                '${formatRupiah(remaining)} untuk sisa periode ini.'
          : 'Pemakaian anggaran mencapai ${percent.toStringAsFixed(1)}% dari '
                '${formatRupiah(budget)}. Kelebihan '
                '${formatRupiah(remaining.abs())} di luar batas bulanan.',
      badgeLabel: badge,
      badgeVariant: variant,
      icon: Icons.donut_large_rounded,
      accentColor: isTight ? AppColors.warningDark : AppColors.primary,
      iconBackgroundColor: isTight
          ? AppColors.warningLight
          : AppColors.primarySoft,
      priority: 20,
      source: 'monthly_budget, current_expense, real_remaining_budget',
      highlightText: '${percent.toStringAsFixed(1)}%',
    );
  }

  // ── Kartu 3: status risiko ─────────────────────────────────────────────

  /// Penjelasan `risk_status` periode ini.
  ///
  /// Sumber: `real_risk_status` (dihitung saat baca) dengan cadangan
  /// `risk_status`. Dilewati bila belum ada anggaran karena backend tidak dapat
  /// menghitung risiko tanpa batas anggaran.
  static RecommendationItem? _riskItem(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) {
    if (summary == null && prediction == null) return null;
    if (hasNoBudget(summary, prediction)) return null;

    final risk = riskStatus(summary, prediction);
    final percent = utilizationPercent(summary, prediction);
    final expense = currentExpense(summary, prediction);
    final budget = monthlyBudget(summary, prediction);

    final description = switch (risk) {
      RiskStatus.safe =>
        'Anggaran masih aman dengan pemakaian ${percent.toStringAsFixed(1)}%. '
            'Tetap pantau pengeluaran agar cukup sampai akhir bulan.',
      RiskStatus.warning =>
        'Mulai waspada, ${percent.toStringAsFixed(1)}% anggaran sudah terpakai. '
            'Utamakan kebutuhan dan tunda belanja yang bisa menunggu.',
      RiskStatus.overbudget =>
        'Pengeluaran ${formatRupiah(expense)} sudah melampaui anggaran '
            '${formatRupiah(budget)}. Tinjau belanja yang bisa dikurangi.',
    };

    final (variant, accent, background) = switch (risk) {
      RiskStatus.safe => (
        PillTagVariant.success,
        AppColors.successDark,
        AppColors.successLight,
      ),
      RiskStatus.warning => (
        PillTagVariant.warning,
        AppColors.warningDark,
        AppColors.warningLight,
      ),
      RiskStatus.overbudget => (
        PillTagVariant.danger,
        AppColors.dangerDark,
        AppColors.dangerLight,
      ),
    };

    return RecommendationItem(
      kind: RecommendationKind.riskStatus,
      title: 'Status Risiko Anggaran',
      subtitle: 'Dihitung dari realisasi terbaru',
      description: description,
      badgeLabel: risk.label,
      badgeVariant: variant,
      icon: switch (risk) {
        RiskStatus.safe => Icons.verified_outlined,
        RiskStatus.warning => Icons.error_outline_rounded,
        RiskStatus.overbudget => Icons.report_gmailerrorred_rounded,
      },
      accentColor: accent,
      iconBackgroundColor: background,
      // Risiko yang butuh perhatian naik di atas kartu kategori.
      priority: risk == RiskStatus.safe ? 40 : 25,
      source: 'real_risk_status, risk_status',
      highlightText: risk.label,
    );
  }

  // ── Kartu 4: kategori terbesar ─────────────────────────────────────────

  /// Kategori dengan realisasi terbesar beserta porsinya.
  ///
  /// Sumber: `category_breakdown` ([DashboardSummary]) atau
  /// `category_predictions` ([MlPrediction]) — keduanya **daftar** berisi
  /// `kategori`, `actual_expense`, dan `share_percent`.
  ///
  /// Helper ini **tidak** menyatakan kategori melebihi anggaran: backend tidak
  /// menyimpan batas anggaran per kategori.
  static RecommendationItem? _topCategoryItem(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) {
    final rows = categoryRows(summary, prediction);
    if (rows.isEmpty) return null;

    final top = rows.first;
    final share = categoryShare(summary, prediction, top);
    final visual = _visualFor(top.kategori);

    return RecommendationItem(
      kind: RecommendationKind.topCategory,
      title: 'Pengeluaran Terbesar',
      subtitle: top.kategori,
      description:
          '${top.kategori} paling banyak menghabiskan dana: '
          '${formatRupiah(top.actualExpense)} (${share.toStringAsFixed(1)}% '
          'dari pengeluaran per kategori). Tinjau belanja di kategori ini. '
          'Persentase ini bukan batas anggaran kategori.',
      badgeLabel: 'Terbesar',
      badgeVariant: PillTagVariant.primary,
      icon: visual.icon,
      accentColor: visual.color,
      iconBackgroundColor: visual.backgroundColor,
      priority: 30,
      source: 'category_breakdown[].actual_expense, share_percent',
      highlightText: '${share.toStringAsFixed(1)}%',
      category: _categoryFor(top.kategori),
    );
  }

  // ── Kartu 5: informasi prediksi ────────────────────────────────────────

  /// Informasi proyeksi FinMind-ML, atau alasan ketidaktersediaannya.
  ///
  /// Sumber: `ml_predicted_expense`, `projected_7d_expense`,
  /// `projected_end_balance`, `prediction_state`, `model_status`.
  ///
  /// Angka proyeksi hanya dipakai bila [canShowProjection] bernilai `true`.
  /// Selain itu kartu berisi penjelasan status model/kesegaran snapshot — tidak
  /// ada angka nol atau angka karangan.
  static RecommendationItem? _predictionItem(MlPrediction? prediction) {
    if (prediction == null) return null;

    final status = modelStatus(prediction);

    // Model tidak berjalan: jelaskan alasannya, jangan tampilkan angka.
    if (!status.isAvailable) {
      return RecommendationItem(
        kind: RecommendationKind.prediction,
        title: 'Proyeksi Belum Tersedia',
        subtitle: status.label,
        description: status.message,
        badgeLabel: 'Estimasi',
        badgeVariant: PillTagVariant.neutral,
        icon: _iconForStatus(status),
        accentColor: AppColors.warningDark,
        iconBackgroundColor: AppColors.warningLight,
        priority: 50,
        source: 'model_status',
      );
    }

    // Snapshot usang: angka proyeksi disembunyikan.
    if (isStale(prediction)) {
      return const RecommendationItem(
        kind: RecommendationKind.prediction,
        title: 'Prediksi Perlu Diperbarui',
        subtitle: 'Data pengeluaran atau anggaran sudah berubah',
        description:
            'Prediksi perlu dijalankan ulang agar sesuai dengan data terbaru. '
            'Buka perkiraan pengeluaran untuk memperbaruinya.',
        badgeLabel: 'Usang',
        badgeVariant: PillTagVariant.warning,
        icon: Icons.history_toggle_off_rounded,
        accentColor: AppColors.warningDark,
        iconBackgroundColor: AppColors.warningLight,
        priority: 45,
        source: 'prediction_state',
      );
    }

    final predicted = prediction.mlPredictedExpense;
    final budget = prediction.monthlyBudget;
    final projected7d = prediction.projected7dExpense;

    final parts = <String>[
      'Pengeluaran sampai akhir bulan diperkirakan ${formatRupiah(predicted)}',
    ];
    if (budget > 0) {
      final balance = prediction.projectedEndBalance;
      parts.add(
        balance >= 0
            ? 'dengan sisa anggaran ${formatRupiah(balance)}'
            : 'melebihi anggaran ${formatRupiah(balance.abs())}',
      );
    }
    if (projected7d != null) {
      parts.add('perkiraan pengeluaran 7 hari ${formatRupiah(projected7d)}');
    }

    return RecommendationItem(
      kind: RecommendationKind.prediction,
      title: 'Estimasi Akhir Bulan',
      subtitle: 'Perkiraan berdasarkan riwayat transaksi',
      description:
          '${parts.join(', ')}. Perkiraan dapat berubah saat ada transaksi baru.',
      badgeLabel: 'Estimasi',
      badgeVariant: PillTagVariant.primary,
      icon: Icons.auto_graph_rounded,
      accentColor: AppColors.primary,
      iconBackgroundColor: AppColors.primarySoft,
      priority: 50,
      source:
          'ml_predicted_expense, projected_7d_expense, projected_end_balance',
      highlightText: formatRupiah(predicted),
    );
  }

  // ── Kartu 6: kualitas data & layanan ML ────────────────────────────────

  /// Peringatan resmi artefak ML serta catatan kualitas data dari backend.
  ///
  /// Sumber: `usage_warning`, `history_days`, `transaction_count`,
  /// `amounts_consistent`. Dilewati bila tidak satu pun tersedia — kartu
  /// "semua baik" tanpa field sumber tidak ditampilkan.
  static RecommendationItem? _dataQualityItem(
    DashboardSummary? summary,
    MlPrediction? prediction,
    BudgetPrediction? budget,
  ) {
    final warning =
        prediction?.usageWarning ??
        summary?.usageWarning ??
        budget?.usageWarning;
    final historyDays = prediction?.historyDays ?? summary?.historyDays ?? 0;
    final transactionCount =
        prediction?.transactionCount ?? summary?.transactionCount ?? 0;
    final consistent =
        prediction?.amountsConsistent ?? summary?.amountsConsistent ?? true;

    if (warning == null && consistent && historyDays <= 0) return null;

    final notes = <String>[];
    if (warning != null) notes.add(warning);
    if (!consistent) {
      notes.add(
        'Ada perbedaan jumlah pengeluaran pada data prediksi dan transaksi. '
        'Periksa kembali data sebelum menggunakan perkiraan ini.',
      );
    }
    if (historyDays > 0) {
      notes.add(
        'Dasar perhitungan: riwayat $historyDays hari'
        '${transactionCount > 0 ? ' • $transactionCount transaksi' : ''}.',
      );
    }

    final hasWarning = warning != null || !consistent;

    return RecommendationItem(
      kind: RecommendationKind.dataQuality,
      title: hasWarning ? 'Catatan Kualitas Data' : 'Sumber Perhitungan',
      subtitle: hasWarning
          ? 'Peringatan dari layanan prediksi'
          : 'Riwayat yang dipakai model',
      description: notes.join(' '),
      badgeLabel: hasWarning ? 'Perhatian' : 'Info',
      badgeVariant: hasWarning
          ? PillTagVariant.warning
          : PillTagVariant.neutral,
      icon: hasWarning
          ? Icons.warning_amber_rounded
          : Icons.info_outline_rounded,
      accentColor: hasWarning ? AppColors.warningDark : AppColors.textSecondary,
      iconBackgroundColor: hasWarning
          ? AppColors.warningLight
          : AppColors.surfaceSecondary,
      priority: 60,
      source:
          'usage_warning, history_days, transaction_count, amounts_consistent',
    );
  }

  // ── Nilai kartu metrik ringkasan ───────────────────────────────────────

  /// Nilai kartu "Anggaran Bulanan": batas bulanan atau `—`.
  static String monthlyBudgetLabel(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) {
    if (hasNoBudget(summary, prediction)) return '—';
    return formatRupiah(monthlyBudget(summary, prediction));
  }

  /// Subjudul kartu "Anggaran Bulanan".
  static String monthlyBudgetSubtitle(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) => hasNoBudget(summary, prediction) ? 'Belum diatur' : 'Batas periode ini';

  /// Nilai kartu "Sisa Anggaran": sisa nyata atau `—`.
  static String remainingLabel(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) {
    if (hasNoBudget(summary, prediction)) return '—';
    return formatRupiah(realRemainingBudget(summary, prediction));
  }

  /// Subjudul kartu "Sisa Anggaran".
  static String remainingSubtitle(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) {
    if (hasNoBudget(summary, prediction)) return 'Butuh anggaran bulanan';
    return realRemainingBudget(summary, prediction) < 0
        ? 'Melebihi batas'
        : 'Anggaran dikurangi realisasi';
  }

  /// `true` bila sisa anggaran bernilai negatif.
  static bool isOverBudget(
    DashboardSummary? summary,
    MlPrediction? prediction,
  ) =>
      !hasNoBudget(summary, prediction) &&
      realRemainingBudget(summary, prediction) < 0;

  // ── Internal ───────────────────────────────────────────────────────────

  /// Ikon yang mewakili [ModelStatus].
  static IconData _iconForStatus(ModelStatus status) => switch (status) {
    ModelStatus.ok => Icons.check_circle_outline_rounded,
    ModelStatus.insufficientHistory => Icons.hourglass_bottom_rounded,
    ModelStatus.unavailable => Icons.cloud_off_rounded,
    ModelStatus.disabled => Icons.toggle_off_outlined,
    ModelStatus.invalidInput => Icons.report_gmailerrorred_rounded,
    ModelStatus.notGenerated => Icons.auto_graph_rounded,
    ModelStatus.unknown => Icons.help_outline_rounded,
  };

  /// Konfigurasi kategori kanonis untuk [kategori]; `null` bila nama tidak
  /// dikenali [AppConstants] (kategori kustom pengguna tetap sah).
  static CategoryItem? _categoryFor(String kategori) {
    final trimmed = kategori.trim();
    if (trimmed.isEmpty) return null;
    final resolved = AppConstants.resolveCategory(trimmed);
    return resolved.matches(trimmed) ? resolved : null;
  }

  /// Ikon/warna untuk [kategori]; nama tak dikenal memakai ikon netral.
  static ({IconData icon, Color color, Color backgroundColor}) _visualFor(
    String kategori,
  ) {
    final resolved = _categoryFor(kategori);
    if (resolved == null) {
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
