import 'package:equatable/equatable.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/ml_prediction.dart';
import 'package:finmind/presentation/bloc/common/cubit_error.dart';

/// Status pemuatan prediksi ML.
enum MlStatus {
  /// Belum pernah dimuat.
  initial,

  /// Sedang memuat / menjalankan prediksi.
  loading,

  /// Prediksi berhasil dimuat.
  success,

  /// Pemuatan gagal.
  failure,
}

/// State [MlCubit].
///
/// Perhatikan [MlPrediction.modelStatus]: bila bukan [ModelStatus.ok], angka
/// proyeksi **tidak** boleh ditampilkan sebagai hasil model. Gunakan
/// [canShowProjection] alih-alih menebak dari nilai `0`.
class MlState extends Equatable {
  const MlState({
    this.status = MlStatus.initial,
    this.prediction,
    this.targetMonth,
    this.isPredicting = false,
    this.error,
  });

  const MlState.initial() : this();

  final MlStatus status;

  /// Prediksi terakhir; `null` bila belum pernah berhasil dimuat.
  final MlPrediction? prediction;

  /// Periode aktif `YYYY-MM`; `null` berarti bulan berjalan.
  final String? targetMonth;

  /// `true` saat `POST /api/ml/predict` berjalan (perhitungan ulang).
  final bool isPredicting;

  final CubitError? error;

  /// `true` selama pemuatan berlangsung.
  bool get isLoading => status == MlStatus.loading;

  /// `true` bila prediksi sudah tersedia.
  bool get hasData => prediction != null && status == MlStatus.success;

  /// `true` bila gagal dan belum ada data.
  bool get hasError => status == MlStatus.failure && prediction == null;

  /// Status artefak model; [ModelStatus.unknown] bila belum ada prediksi.
  ModelStatus get modelStatus => prediction?.modelStatus ?? ModelStatus.unknown;

  /// `true` bila model benar-benar menjawab sehingga angka proyeksi sah.
  bool get canShowProjection => prediction?.isPredictionAvailable ?? false;

  /// Proyeksi pengeluaran 7 hari (Rp); `null` bila riwayat belum cukup.
  double? get projected7dExpense => prediction?.projected7dExpense;

  /// Estimasi pengeluaran akhir bulan (Rp).
  double get predictedExpense => prediction?.mlPredictedExpense ?? 0;

  /// Batas anggaran bulan aktif (Rp).
  double get monthlyBudget => prediction?.monthlyBudget ?? 0;

  /// Realisasi pengeluaran bulan aktif (Rp).
  double get currentExpense => prediction?.currentExpense ?? 0;

  /// Risiko yang paling relevan.
  RiskStatus get riskStatus =>
      prediction?.realRiskStatus ??
      prediction?.predictedRiskStatus ??
      prediction?.riskStatus ??
      RiskStatus.safe;

  /// `true` bila snapshot prediksi sudah usang.
  bool get isStale => prediction?.isStale ?? false;

  /// `true` bila riwayat transaksi belum cukup untuk memprediksi.
  bool get needsMoreHistory => prediction?.needsMoreHistory ?? false;

  /// Penjelasan yang wajib ditampilkan bila prediksi tidak tersedia.
  String? get modelMessage =>
      modelStatus.shouldExplainToUser ? modelStatus.message : null;

  /// Rincian prediksi per kategori.
  List<CategoryPredictionItem> get categoryBreakdown =>
      prediction?.categoryPredictions ?? const [];

  MlState copyWith({
    MlStatus? status,
    MlPrediction? prediction,
    String? targetMonth,
    bool? isPredicting,
    CubitError? error,
    bool clearError = false,
    bool clearMonth = false,
  }) {
    return MlState(
      status: status ?? this.status,
      prediction: prediction ?? this.prediction,
      targetMonth: clearMonth ? null : (targetMonth ?? this.targetMonth),
      isPredicting: isPredicting ?? this.isPredicting,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [
    status,
    prediction,
    targetMonth,
    isPredicting,
    error,
  ];

  @override
  String toString() =>
      'MlState(status: ${status.name}, '
      'month: $targetMonth, model: ${modelStatus.apiValue}, '
      'predicting: $isPredicting)';
}
