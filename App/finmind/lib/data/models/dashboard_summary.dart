import 'package:equatable/equatable.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/ml_prediction.dart';
import 'package:finmind/data/models/transaction.dart';

/// Satu titik deret harian, sesuai `DailyTrendPoint` di
/// `app/schemas/dashboard.py`.
///
/// Backend menyusun kurva ini dengan menyebar realisasi bulanan secara linear,
/// bukan dari data harian sebenarnya (`_build_daily_trend`). Nilainya estimasi
/// tampilan, bukan pengukuran per hari.
class DailyTrendPoint extends Equatable {
  const DailyTrendPoint({
    required this.day,
    required this.date,
    required this.dailyExpense,
    required this.cumulativeActual,
    required this.cumulativeProjected,
  });

  /// Tanggal dalam bulan (1–31).
  final int day;

  /// Tanggal lengkap `YYYY-MM-DD` dari backend.
  final String date;

  /// Rata-rata pengeluaran harian (Rp).
  final double dailyExpense;

  /// Kumulatif realisasi sampai hari ini (Rp).
  final double cumulativeActual;

  /// Kumulatif proyeksi (Rp).
  final double cumulativeProjected;

  factory DailyTrendPoint.fromJson(Map<String, dynamic> json) {
    return DailyTrendPoint(
      day: (json['day'] as num?)?.toInt() ?? 0,
      date: (json['date'] as String?)?.trim() ?? '',
      dailyExpense: _toDouble(json['daily_expense']),
      cumulativeActual: _toDouble(json['cumulative_actual']),
      cumulativeProjected: _toDouble(json['cumulative_projected']),
    );
  }

  Map<String, dynamic> toJson() => {
    'day': day,
    'date': date,
    'daily_expense': dailyExpense,
    'cumulative_actual': cumulativeActual,
    'cumulative_projected': cumulativeProjected,
  };

  @override
  List<Object?> get props => [
    day,
    date,
    dailyExpense,
    cumulativeActual,
    cumulativeProjected,
  ];

  @override
  String toString() => 'DailyTrendPoint(day: $day, actual: $cumulativeActual)';
}

/// Ringkasan dashboard mahasiswa, sesuai `DashboardSummaryResponse` di
/// `app/schemas/dashboard.py`.
///
/// Endpoint: `GET /api/dashboard/summary?target_month=YYYY-MM`.
///
/// Perhatikan [predictionState]: bila [PredictionState.stale], angka
/// [projectedEndBalance] dan [predictedRiskStatus] berasal dari snapshot lama
/// dan **tidak** mencerminkan kondisi terbaru. [realRiskStatus] selalu segar
/// karena dihitung saat baca.
class DashboardSummary extends Equatable {
  const DashboardSummary({
    required this.targetMonth,
    required this.totalIncome,
    required this.currentExpense,
    required this.netCashflow,
    required this.monthlyBudget,
    required this.realRemainingBudget,
    required this.mlPredictedExpense,
    required this.projectedEndBalance,
    required this.actualUtilizationPct,
    required this.projectedUtilizationPct,
    required this.riskStatus,
    required this.mlMode,
    this.rawTransactionIncome = 0,
    this.incomeSource = IncomeSource.transaksi,
    this.projected7dExpense,
    this.predictionHorizonDays = 7,
    this.predictionAsOf,
    this.predictionState = PredictionState.never,
    this.predictionBasisExpense,
    this.predictionBasisBudget,
    this.predictionSyncedAt,
    this.predictedRiskStatus,
    this.realRiskStatus,
    this.modelStatus = ModelStatus.ok,
    this.usageWarning,
    this.historyDays = 0,
    this.lowerBound,
    this.upperBound,
    this.tolerance,
    this.transactionCount = 0,
    this.amountsConsistent = true,
    this.predictionLevel,
    this.levelRule,
    this.categoryBreakdown = const [],
    this.dailyTrend = const [],
    this.recentTransactions = const [],
  });

  /// Periode yang diminta (`YYYY-MM`).
  final String targetMonth;

  /// Total pemasukan efektif (Rp).
  ///
  /// Bila [incomeSource] bukan [IncomeSource.transaksi], angka ini berasal dari
  /// anggaran — bukan uang yang benar-benar diterima.
  final double totalIncome;

  /// Pemasukan mentah dari transaksi saja (Rp).
  final double rawTransactionIncome;

  /// Asal angka [totalIncome].
  final IncomeSource incomeSource;

  /// Realisasi pengeluaran bulan ini (Rp).
  final double currentExpense;

  /// Arus kas bersih: pemasukan − pengeluaran (Rp).
  final double netCashflow;

  /// Batas anggaran bulanan (Rp).
  final double monthlyBudget;

  /// Sisa anggaran nyata (Rp).
  final double realRemainingBudget;

  /// Estimasi pengeluaran akhir bulan dari model (Rp).
  final double mlPredictedExpense;

  /// Proyeksi murni 7 hari; `null` bila riwayat kurang.
  final double? projected7dExpense;

  /// Horizon proyeksi dalam hari (default 7).
  final int predictionHorizonDays;

  /// Tanggal basis prediksi (`YYYY-MM-DD`).
  final String? predictionAsOf;

  /// Saldo akhir bulan yang diproyeksikan (Rp).
  final double projectedEndBalance;

  /// Persentase anggaran terpakai saat ini.
  final double actualUtilizationPct;

  /// Persentase anggaran terpakai menurut proyeksi.
  final double projectedUtilizationPct;

  /// Risiko menurut snapshot prediksi.
  final RiskStatus riskStatus;

  /// Mode ML yang dipakai backend.
  final String mlMode;

  /// Kesegaran snapshot prediksi.
  final PredictionState predictionState;

  /// Realisasi saat snapshot dibuat.
  final double? predictionBasisExpense;

  /// Anggaran saat snapshot dibuat.
  final double? predictionBasisBudget;

  /// Waktu snapshot disinkronkan.
  final String? predictionSyncedAt;

  /// Alias eksplisit [riskStatus] (risiko snapshot).
  final RiskStatus? predictedRiskStatus;

  /// Risiko dari realisasi terbaru; tidak pernah basi.
  final RiskStatus? realRiskStatus;

  /// Status artefak ML.
  final ModelStatus modelStatus;

  /// Peringatan resmi artefak; wajib ditampilkan bila ada.
  final String? usageWarning;

  /// Panjang riwayat transaksi (hari).
  final int historyDays;

  /// Batas bawah interval proyeksi.
  final double? lowerBound;

  /// Batas atas interval proyeksi.
  final double? upperBound;

  /// Toleransi interval.
  final double? tolerance;

  /// Jumlah transaksi yang dikirim ke FinMind-ML.
  final int transactionCount;

  /// `false` bila total nominal kiriman tidak konsisten.
  final bool amountsConsistent;

  /// Klasifikasi laju 28 hari (nama field backend: `prediction_level`).
  final String? predictionLevel;

  /// Aturan yang mendasari [predictionLevel].
  final String? levelRule;

  /// Rincian per kategori.
  final List<CategoryPredictionItem> categoryBreakdown;

  /// Deret harian kumulatif.
  final List<DailyTrendPoint> dailyTrend;

  /// Transaksi terbaru bulan ini.
  ///
  /// Backend membatasi **8 baris** (`limit(8)` di `finance_sync.py`), jadi UI
  /// tidak perlu memotong lagi.
  final List<Transaction> recentTransactions;

  /// `true` bila angka pemasukan bukan realisasi transaksi.
  bool get incomeIsEstimated => incomeSource.isEstimated;

  /// `true` bila prediksi berasal dari snapshot usang.
  bool get isStale => predictionState.recommendsRefresh;

  /// `true` bila ada angka proyeksi 7 hari yang bisa ditampilkan.
  bool get has7dProjection =>
      projected7dExpense != null && modelStatus.isAvailable;

  /// `true` bila interval keyakinan tersedia.
  bool get hasInterval => lowerBound != null && upperBound != null;

  /// `true` bila belum ada anggaran untuk periode ini.
  bool get hasNoBudget => monthlyBudget <= 0;

  /// `true` bila pengguna perlu diberi tahu bahwa angka belum final.
  bool get shouldShowDisclaimer =>
      predictionState != PredictionState.fresh ||
      modelStatus.shouldExplainToUser ||
      incomeSource.isEstimated ||
      usageWarning != null;

  /// Risiko yang paling relevan untuk ditampilkan.
  ///
  /// [realRiskStatus] lebih dipercaya karena dihitung saat baca; bila tidak
  /// tersedia, jatuh ke [riskStatus] dari snapshot.
  RiskStatus get effectiveRiskStatus => realRiskStatus ?? riskStatus;

  /// Jumlah pengeluaran per kategori untuk grafik ringkas.
  ///
  /// Diambil dari [categoryBreakdown]; daftar kosong bila backend tidak
  /// mengirim rincian.
  List<CategoryPredictionItem> get topCategories {
    final sorted = [...categoryBreakdown]
      ..sort((a, b) => b.actualExpense.compareTo(a.actualExpense));
    return sorted;
  }

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      targetMonth: (json['target_month'] as String?)?.trim() ?? '',
      totalIncome: _toDouble(json['total_income']),
      rawTransactionIncome: _toDouble(json['raw_transaction_income']),
      incomeSource: IncomeSource.parse(json['income_source'] as String?),
      currentExpense: _toDouble(json['current_expense']),
      netCashflow: _toDouble(json['net_cashflow']),
      monthlyBudget: _toDouble(json['monthly_budget']),
      realRemainingBudget: _toDouble(json['real_remaining_budget']),
      mlPredictedExpense: _toDouble(json['ml_predicted_expense']),
      projected7dExpense: _toNullableDouble(json['projected_7d_expense']),
      predictionHorizonDays:
          (json['prediction_horizon_days'] as num?)?.toInt() ?? 7,
      predictionAsOf: _toNullableString(json['prediction_as_of']),
      projectedEndBalance: _toDouble(json['projected_end_balance']),
      actualUtilizationPct: _toDouble(json['actual_utilization_pct']),
      projectedUtilizationPct: _toDouble(json['projected_utilization_pct']),
      riskStatus:
          RiskStatus.tryParse(json['risk_status'] as String?) ??
          RiskStatus.safe,
      predictionState: PredictionState.parse(
        json['prediction_state'] as String?,
      ),
      predictionBasisExpense: _toNullableDouble(
        json['prediction_basis_expense'],
      ),
      predictionBasisBudget: _toNullableDouble(json['prediction_basis_budget']),
      predictionSyncedAt: _toNullableString(json['prediction_synced_at']),
      predictedRiskStatus: RiskStatus.tryParse(
        json['predicted_risk_status'] as String?,
      ),
      realRiskStatus: RiskStatus.tryParse(json['real_risk_status'] as String?),
      mlMode: (json['ml_mode'] as String?)?.trim() ?? '',
      modelStatus: ModelStatus.parse(json['model_status'] as String?),
      usageWarning: _toNullableString(json['usage_warning']),
      historyDays: (json['history_days'] as num?)?.toInt() ?? 0,
      lowerBound: _toNullableDouble(json['lower_bound']),
      upperBound: _toNullableDouble(json['upper_bound']),
      tolerance: _toNullableDouble(json['tolerance']),
      transactionCount: (json['transaction_count'] as num?)?.toInt() ?? 0,
      amountsConsistent: json['amounts_consistent'] as bool? ?? true,
      predictionLevel: _toNullableString(json['prediction_level']),
      levelRule: _toNullableString(json['level_rule']),
      categoryBreakdown: _parseList(json['category_breakdown'])
          .map(CategoryPredictionItem.fromJson)
          .toList(growable: false),
      dailyTrend: _parseList(json['daily_trend'])
          .map(DailyTrendPoint.fromJson)
          .toList(growable: false),
      recentTransactions: _parseList(json['recent_transactions'])
          .map(Transaction.fromJson)
          .toList(growable: false),
    );
  }

  @override
  List<Object?> get props => [
    targetMonth,
    totalIncome,
    incomeSource,
    currentExpense,
    netCashflow,
    monthlyBudget,
    realRemainingBudget,
    mlPredictedExpense,
    projected7dExpense,
    projectedEndBalance,
    actualUtilizationPct,
    projectedUtilizationPct,
    riskStatus,
    predictionState,
    modelStatus,
    realRiskStatus,
    usageWarning,
    categoryBreakdown,
    dailyTrend,
    recentTransactions,
  ];

  @override
  String toString() =>
      'DashboardSummary($targetMonth, '
      'income: $totalIncome, expense: $currentExpense, '
      'risk: ${riskStatus.apiValue}, state: ${predictionState.apiValue})';
}

/// Mengambil daftar objek JSON; mengembalikan daftar kosong untuk bentuk lain.
List<Map<String, dynamic>> _parseList(Object? value) {
  if (value is! List) return const [];
  return value.whereType<Map<String, dynamic>>().toList(growable: false);
}

double _toDouble(Object? value) => value is num ? value.toDouble() : 0.0;

double? _toNullableDouble(Object? value) =>
    value is num ? value.toDouble() : null;

String? _toNullableString(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}
