import 'package:equatable/equatable.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/ml_prediction.dart';

/// Baris anggaran + prediksi tersimpan, sesuai `BudgetPredictionOut` di
/// `app/schemas/budget.py`.
///
/// Respons `GET /api/budgets`, `GET /api/budgets/{periode_bulan}`,
/// `POST /api/budgets`, dan `PUT /api/budgets/{periode_bulan}`.
///
/// Hampir semua field prediksi bersifat opsional: prediksi bisa belum pernah
/// dibuat ([PredictionState.never]) atau ML tidak tersedia
/// ([ModelStatus.unavailable]). Karena itu jangan pernah mengasumsikan angka
/// proyeksi tersedia — periksa [hasProjection] lebih dulu.
class BudgetPrediction extends Equatable {
  const BudgetPrediction({
    required this.id,
    required this.userId,
    required this.periodeBulan,
    required this.monthlyBudget,
    required this.currentExpense,
    required this.mlPredictedExpense,
    required this.realRemainingBudget,
    required this.projectedEndBalance,
    required this.riskStatus,
    this.projected7dExpense,
    this.lowerBound,
    this.upperBound,
    this.tolerance,
    this.modelStatus = ModelStatus.unknown,
    this.usageWarning,
    this.asOfDate,
    this.historyDays,
    this.transactionCount,
    this.amountsConsistent,
    this.level,
    this.levelRule,
    this.rulesVersion,
    this.categoryPredictions = const {},
    this.predictionState = PredictionState.never,
    this.predictionBasisExpense,
    this.predictionBasisBudget,
    this.predictionSyncedAt,
    this.predictedRiskStatus,
    this.realRiskStatus,
    this.updatedAt,
  });

  /// Primary key baris anggaran.
  final int id;

  /// Pemilik anggaran.
  final int userId;

  /// Periode dalam format `YYYY-MM`, mis. `2024-10`.
  final String periodeBulan;

  /// Batas anggaran bulanan (Rp).
  final double monthlyBudget;

  /// Realisasi pengeluaran bulan ini (Rp).
  final double currentExpense;

  /// Estimasi pengeluaran akhir bulan dari model (Rp).
  final double mlPredictedExpense;

  /// Proyeksi murni 7 hari; `null` bila riwayat < 28 hari.
  final double? projected7dExpense;

  /// Batas bawah interval proyeksi; `null` bila model tidak menerbitkannya.
  final double? lowerBound;

  /// Batas atas interval proyeksi; `null` bila model tidak menerbitkannya.
  final double? upperBound;

  /// Toleransi interval dari artefak ML.
  final double? tolerance;

  /// Status artefak ML saat snapshot dibuat.
  final ModelStatus modelStatus;

  /// Peringatan resmi artefak (mis. model tidak mengalahkan baseline).
  /// **Wajib ditampilkan** bila tidak `null`.
  final String? usageWarning;

  /// Tanggal basis perhitungan (`YYYY-MM-DD`).
  final String? asOfDate;

  /// Panjang riwayat transaksi yang dipakai (hari).
  final int? historyDays;

  /// Jumlah transaksi yang dikirim ke FinMind-ML.
  final int? transactionCount;

  /// `false` bila total nominal kiriman berbeda dengan database.
  final bool? amountsConsistent;

  /// Klasifikasi laju 28 hari, mis. `normal`/`tinggi`.
  final String? level;

  /// Aturan yang mendasari [level]; wajib ditampilkan bersama [level].
  final String? levelRule;

  /// Versi aturan rekomendasi yang berlaku.
  final String? rulesVersion;

  /// Rincian realisasi per kategori (**objek**, bukan daftar).
  ///
  /// Bentuk dari `_build_category_breakdown`:
  /// `{month, total_actual, total_projected, breakdown, by_category}`.
  /// Baris per kategori ada di dalam kunci `breakdown`. Disimpan sebagai
  /// [Map] mentah agar baris lama dengan bentuk berbeda tidak membuat parsing
  /// gagal — akses melalui [categoryBreakdown].
  final Map<String, dynamic> categoryPredictions;

  /// Kesegaran snapshot prediksi.
  final PredictionState predictionState;

  /// Realisasi saat snapshot dibuat (untuk audit selisih).
  final double? predictionBasisExpense;

  /// Anggaran saat snapshot dibuat.
  final double? predictionBasisBudget;

  /// Waktu snapshot disinkronkan.
  final DateTime? predictionSyncedAt;

  /// Risiko menurut snapshot prediksi (alias eksplisit [riskStatus]).
  final RiskStatus? predictedRiskStatus;

  /// Risiko menurut realisasi terbaru saja; `null` bila tidak dapat dihitung.
  ///
  /// Jangan diasumsikan [RiskStatus.safe].
  final RiskStatus? realRiskStatus;

  /// Risiko menurut snapshot prediksi; nilai utama `risk_status` backend.
  final RiskStatus riskStatus;

  /// Sisa anggaran nyata menurut backend (`monthly_budget - current_expense`).
  final double realRemainingBudget;

  /// Saldo akhir bulan yang diproyeksikan (Rp).
  final double projectedEndBalance;

  final DateTime? updatedAt;

  /// `true` bila ada angka proyeksi yang layak ditampilkan.
  bool get hasProjection =>
      modelStatus.isAvailable &&
      predictionState != PredictionState.never &&
      projected7dExpense != null;

  /// `true` bila interval keyakinan tersedia.
  bool get hasInterval => lowerBound != null && upperBound != null;

  /// Sisa anggaran nyata: `monthlyBudget - currentExpense`.
  double get remainingBudget => monthlyBudget - currentExpense;

  /// Persentase anggaran terpakai (0–100+); `0` bila anggaran belum diisi.
  double get utilizationPercent =>
      monthlyBudget <= 0 ? 0 : (currentExpense / monthlyBudget) * 100;

  /// `true` bila belum ada anggaran untuk periode ini.
  bool get hasNoBudget => monthlyBudget <= 0;

  /// Baris rincian per kategori dari `categoryPredictions['breakdown']`.
  ///
  /// Selalu mengembalikan daftar (kosong bila tidak tersedia), sehingga UI
  /// dapat langsung melakukan `for` tanpa pengecekan null berlapis.
  List<CategoryPredictionItem> get categoryBreakdown {
    final raw = categoryPredictions['breakdown'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(CategoryPredictionItem.fromJson)
        .toList(growable: false);
  }

  /// Peta `kategori → estimasi akhir bulan` dari `categoryPredictions`.
  Map<String, double> get byCategory {
    final raw = categoryPredictions['by_category'];
    if (raw is! Map) return const {};
    final result = <String, double>{};
    raw.forEach((key, value) {
      if (key is String && value is num) {
        result[key] = value.toDouble();
      }
    });
    return result;
  }

  /// `true` bila prediksi berasal dari snapshot usang.
  bool get isStale => predictionState.recommendsRefresh;

  /// `true` bila pengguna perlu diberi tahu bahwa angka proyeksi belum final.
  bool get shouldShowDisclaimer =>
      predictionState != PredictionState.fresh ||
      modelStatus.shouldExplainToUser;

  factory BudgetPrediction.fromJson(Map<String, dynamic> json) {
    final rawCategories = json['category_predictions'];
    return BudgetPrediction(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num).toInt(),
      periodeBulan: (json['periode_bulan'] as String?)?.trim() ?? '',
      monthlyBudget: _toDouble(json['monthly_budget']),
      currentExpense: _toDouble(json['current_expense']),
      mlPredictedExpense: _toDouble(json['ml_predicted_expense']),
      projected7dExpense: _toNullableDouble(json['projected_7d_expense']),
      lowerBound: _toNullableDouble(json['lower_bound']),
      upperBound: _toNullableDouble(json['upper_bound']),
      tolerance: _toNullableDouble(json['tolerance']),
      modelStatus: ModelStatus.parse(json['model_status'] as String?),
      usageWarning: _toNullableString(json['usage_warning']),
      asOfDate: _toNullableString(json['as_of_date']),
      historyDays: (json['history_days'] as num?)?.toInt(),
      transactionCount: (json['transaction_count'] as num?)?.toInt(),
      amountsConsistent: json['amounts_consistent'] as bool?,
      level: _toNullableString(json['level']),
      levelRule: _toNullableString(json['level_rule']),
      rulesVersion: _toNullableString(json['rules_version']),
      categoryPredictions: rawCategories is Map<String, dynamic>
          ? rawCategories
          : const {},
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
      riskStatus:
          RiskStatus.tryParse(json['risk_status'] as String?) ??
          RiskStatus.safe,
      realRemainingBudget: _toDouble(json['real_remaining_budget']),
      projectedEndBalance: _toDouble(json['projected_end_balance']),
      updatedAt: _parseDateTime(json['updated_at']),
    );
  }

  /// Body `POST /api/budgets` (`BudgetUpsert`) atau
  /// `PUT /api/budgets/{periode_bulan}` (`BudgetUpdate`).
  ///
  /// `periode_bulan` wajib berpola `YYYY-MM`; gunakan
  /// [DatePeriod.toApiMonth] alih-alih label seperti `Okt 2024`.
  static Map<String, dynamic> upsertJson({
    required String periodeBulan,
    required double monthlyBudget,
  }) {
    return {
      'periode_bulan': periodeBulan.trim(),
      'monthly_budget': monthlyBudget,
    };
  }

  /// Body `PUT /api/budgets/{periode_bulan}` — hanya nominal anggaran.
  static Map<String, dynamic> updateJson({required double monthlyBudget}) {
    return {'monthly_budget': monthlyBudget};
  }

  @override
  List<Object?> get props => [
    id,
    userId,
    periodeBulan,
    monthlyBudget,
    currentExpense,
    mlPredictedExpense,
    projected7dExpense,
    lowerBound,
    upperBound,
    modelStatus,
    predictionState,
    riskStatus,
    realRemainingBudget,
    projectedEndBalance,
  ];

  @override
  String toString() =>
      'BudgetPrediction($periodeBulan, '
      'budget: $monthlyBudget, expense: $currentExpense, '
      'risk: ${riskStatus.apiValue}, state: ${predictionState.apiValue})';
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
