import 'package:equatable/equatable.dart';

import 'package:finmind/data/models/api_enums.dart';

/// Rincian per kategori, sesuai `CategoryPredictionItem` di
/// `app/schemas/ml_prediction.py`.
///
/// Penting: `predicted_expense` adalah **estimasi turunan** (realisasi
/// dikalikan laju menuju akhir bulan), bukan keluaran model per kategori.
/// FinMind-ML hanya memproyeksikan total 7 hari. UI harus memberi label
/// "estimasi" agar tidak menyesatkan.
class CategoryPredictionItem extends Equatable {
  const CategoryPredictionItem({
    required this.kategori,
    required this.actualExpense,
    required this.predictedExpense,
    required this.sharePercent,
  });

  /// Nama kategori.
  final String kategori;

  /// Realisasi pengeluaran kategori ini (Rp).
  final double actualExpense;

  /// Estimasi akhir bulan untuk kategori ini (Rp).
  final double predictedExpense;

  /// Porsi terhadap total realisasi (0–100).
  final double sharePercent;

  /// `true` bila kategori ini punya realisasi > 0.
  bool get hasActual => actualExpense > 0;

  factory CategoryPredictionItem.fromJson(Map<String, dynamic> json) {
    return CategoryPredictionItem(
      kategori: (json['kategori'] as String?)?.trim() ?? '',
      actualExpense: _toDouble(json['actual_expense']),
      predictedExpense: _toDouble(json['predicted_expense']),
      sharePercent: _toDouble(json['share_percent']),
    );
  }

  Map<String, dynamic> toJson() => {
    'kategori': kategori,
    'actual_expense': actualExpense,
    'predicted_expense': predictedExpense,
    'share_percent': sharePercent,
  };

  @override
  List<Object?> get props => [
    kategori,
    actualExpense,
    predictedExpense,
    sharePercent,
  ];

  @override
  String toString() =>
      'CategoryPredictionItem($kategori, '
      'actual: $actualExpense, predicted: $predictedExpense, '
      'share: $sharePercent%)';
}

/// Respons prediksi ML, sesuai `MLPredictionResponse` di
/// `app/schemas/ml_prediction.py`.
///
/// Endpoint: `POST /api/ml/predict` dan
/// `GET /api/ml/predictions/{periode_bulan}`.
///
/// **Prediksi tidak selalu tersedia.** Periksa [modelStatus] sebelum
/// menampilkan angka: hanya [ModelStatus.ok] yang berarti proyeksi berasal
/// dari model yang benar-benar berjalan.
class MlPrediction extends Equatable {
  const MlPrediction({
    required this.periodeBulan,
    required this.modelMode,
    this.algorithm = '',
    required this.trainingSamples,
    required this.monthlyBudget,
    required this.currentExpense,
    required this.mlPredictedExpense,
    required this.realRemainingBudget,
    required this.projectedEndBalance,
    required this.riskStatus,
    required this.modelStatus,
    this.projected7dExpense,
    this.lowerBound,
    this.upperBound,
    this.tolerance,
    this.recentWeeklyPace,
    this.deviationPct,
    this.level,
    this.levelRule,
    this.recentWindowDays,
    this.rulesVersion,
    this.predictionState = PredictionState.never,
    this.predictionBasisExpense,
    this.predictionBasisBudget,
    this.predictionSyncedAt,
    this.predictedRiskStatus,
    this.realRiskStatus,
    this.usageWarning,
    this.asOfDate,
    this.historyDays = 0,
    this.transactionCount = 0,
    this.amountsConsistent = true,
    this.categoryPredictions = const [],
  });

  /// Periode dalam format `YYYY-MM`.
  final String periodeBulan;

  /// Mode model; pada backend berisi `model_status` dari layanan ML.
  final String modelMode;

  /// Nama algoritma dari artefak ML, mis. `RandomForestRegressor`.
  /// Kosong pada fallback.
  final String algorithm;

  /// Jumlah sampel latih yang dilaporkan artefak.
  final int trainingSamples;

  /// Anggaran bulanan (Rp).
  final double monthlyBudget;

  /// Realisasi pengeluaran bulan ini (Rp).
  final double currentExpense;

  /// Estimasi pengeluaran akhir bulan (Rp).
  final double mlPredictedExpense;

  /// Proyeksi murni 7 hari; `null` bila riwayat < 28 hari.
  final double? projected7dExpense;

  /// Batas bawah interval proyeksi.
  final double? lowerBound;

  /// Batas atas interval proyeksi.
  final double? upperBound;

  /// Toleransi interval.
  final double? tolerance;

  /// Laju pengeluaran mingguan terakhir (Rp).
  final double? recentWeeklyPace;

  /// Deviasi laju terhadap kebiasaan (%).
  final double? deviationPct;

  /// Klasifikasi laju 28 hari.
  final String? level;

  /// Aturan yang mendasari [level].
  final String? levelRule;

  /// Panjang jendela pembanding laju (hari), umumnya 28.
  final int? recentWindowDays;

  /// Versi aturan rekomendasi.
  final String? rulesVersion;

  /// Kesegaran snapshot prediksi.
  final PredictionState predictionState;

  /// Realisasi saat snapshot dibuat.
  final double? predictionBasisExpense;

  /// Anggaran saat snapshot dibuat.
  final double? predictionBasisBudget;

  /// Waktu snapshot disinkronkan.
  final DateTime? predictionSyncedAt;

  /// Risiko menurut snapshot prediksi.
  final RiskStatus? predictedRiskStatus;

  /// Risiko menurut realisasi terbaru; `null` bila tidak dapat dihitung.
  final RiskStatus? realRiskStatus;

  /// Risiko menurut snapshot prediksi.
  final RiskStatus riskStatus;

  /// Saldo akhir bulan yang diproyeksikan (Rp).
  final double projectedEndBalance;

  /// Sisa anggaran nyata menurut backend (Rp).
  final double realRemainingBudget;

  /// Status artefak ML; tentukan ketersediaan prediksi dari sini.
  final ModelStatus modelStatus;

  /// Peringatan resmi artefak (mis. `ml_beats_baseline=false`).
  /// **Wajib ditampilkan** bila tidak `null`.
  final String? usageWarning;

  /// Tanggal basis prediksi (`YYYY-MM-DD`).
  final String? asOfDate;

  /// Panjang riwayat transaksi yang dipakai (hari).
  final int historyDays;

  /// Jumlah transaksi yang dikirim ke FinMind-ML.
  final int transactionCount;

  /// `false` bila total nominal kiriman tidak konsisten dengan database.
  final bool amountsConsistent;

  /// Rincian per kategori (boleh kosong).
  final List<CategoryPredictionItem> categoryPredictions;

  /// `true` bila angka prediksi berasal dari model yang benar-benar berjalan.
  bool get isPredictionAvailable => modelStatus.isAvailable;

  /// `true` bila interval keyakinan tersedia.
  bool get hasInterval => lowerBound != null && upperBound != null;

  /// `true` bila proyeksi 7 hari tersedia.
  bool get has7dProjection => projected7dExpense != null;

  /// `true` bila snapshot sudah usang.
  bool get isStale => predictionState.recommendsRefresh;

  /// `true` bila riwayat belum memenuhi syarat model.
  bool get needsMoreHistory => modelStatus == ModelStatus.insufficientHistory;

  /// Persentase anggaran terpakai; `0` bila anggaran belum diisi.
  double get utilizationPercent =>
      monthlyBudget <= 0 ? 0 : (currentExpense / monthlyBudget) * 100;

  /// Sisa anggaran menurut perhitungan backend.
  double get remainingBudget => realRemainingBudget;

  factory MlPrediction.fromJson(Map<String, dynamic> json) {
    final rawCategories = json['category_predictions'];
    return MlPrediction(
      periodeBulan: (json['periode_bulan'] as String?)?.trim() ?? '',
      modelMode: (json['model_mode'] as String?)?.trim() ?? '',
      algorithm: (json['algorithm'] as String?)?.trim() ?? '',
      trainingSamples: (json['training_samples'] as num?)?.toInt() ?? 0,
      monthlyBudget: _toDouble(json['monthly_budget']),
      currentExpense: _toDouble(json['current_expense']),
      mlPredictedExpense: _toDouble(json['ml_predicted_expense']),
      projected7dExpense: _toNullableDouble(json['projected_7d_expense']),
      lowerBound: _toNullableDouble(json['lower_bound']),
      upperBound: _toNullableDouble(json['upper_bound']),
      tolerance: _toNullableDouble(json['tolerance']),
      recentWeeklyPace: _toNullableDouble(json['recent_weekly_pace']),
      deviationPct: _toNullableDouble(json['deviation_pct']),
      level: _toNullableString(json['level']),
      levelRule: _toNullableString(json['level_rule']),
      recentWindowDays: (json['recent_window_days'] as num?)?.toInt(),
      rulesVersion: _toNullableString(json['rules_version']),
      realRemainingBudget: _toDouble(json['real_remaining_budget']),
      projectedEndBalance: _toDouble(json['projected_end_balance']),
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
      predictionSyncedAt: _parseDateTime(json['prediction_synced_at']),
      predictedRiskStatus: RiskStatus.tryParse(
        json['predicted_risk_status'] as String?,
      ),
      realRiskStatus: RiskStatus.tryParse(json['real_risk_status'] as String?),
      modelStatus: ModelStatus.parse(json['model_status'] as String?),
      usageWarning: _toNullableString(json['usage_warning']),
      asOfDate: _toNullableString(json['as_of_date']),
      historyDays: (json['history_days'] as num?)?.toInt() ?? 0,
      transactionCount: (json['transaction_count'] as num?)?.toInt() ?? 0,
      amountsConsistent: json['amounts_consistent'] as bool? ?? true,
      categoryPredictions: rawCategories is List
          ? rawCategories
                .whereType<Map<String, dynamic>>()
                .map(CategoryPredictionItem.fromJson)
                .toList(growable: false)
          : const [],
    );
  }

  /// Body `POST /api/ml/predict` (`MLPredictRequest`).
  ///
  /// Backend juga menerima `target_month` sebagai query string; bila keduanya
  /// kosong, backend memakai bulan berjalan.
  static Map<String, dynamic> requestJson({required String periodeBulan}) {
    return {'target_month': periodeBulan.trim()};
  }

  @override
  List<Object?> get props => [
    periodeBulan,
    modelMode,
    algorithm,
    trainingSamples,
    monthlyBudget,
    currentExpense,
    mlPredictedExpense,
    projected7dExpense,
    lowerBound,
    upperBound,
    riskStatus,
    modelStatus,
    predictionState,
    realRemainingBudget,
    projectedEndBalance,
    historyDays,
    transactionCount,
  ];

  @override
  String toString() =>
      'MlPrediction($periodeBulan, '
      'status: ${modelStatus.apiValue}, '
      'predicted: $mlPredictedExpense, risk: ${riskStatus.apiValue})';
}

double _toDouble(Object? value) => value is num ? value.toDouble() : 0.0;

double? _toNullableDouble(Object? value) =>
    value is num ? value.toDouble() : null;

String? _toNullableString(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

DateTime? _parseDateTime(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return DateTime.tryParse(value.trim());
}
