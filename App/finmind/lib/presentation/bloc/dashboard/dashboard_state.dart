import 'package:equatable/equatable.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/dashboard_summary.dart';
import 'package:finmind/data/models/ml_prediction.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/presentation/bloc/common/cubit_error.dart';

/// Status pemuatan ringkasan dashboard.
enum DashboardStatus {
  /// Belum pernah dimuat.
  initial,

  /// Sedang memuat.
  loading,

  /// Ringkasan berhasil dimuat.
  success,

  /// Pemuatan gagal.
  failure,
}

/// State [DashboardCubit].
///
/// Seluruh angka berasal dari satu respons `GET /api/dashboard/summary` agar
/// konsisten satu sama lain; cubit tidak menghitung ulang total di klien.
class DashboardState extends Equatable {
  const DashboardState({
    this.status = DashboardStatus.initial,
    this.summary,
    this.targetMonth,
    this.isRefreshing = false,
    this.error,
  });

  const DashboardState.initial() : this();

  final DashboardStatus status;

  /// Ringkasan dashboard; `null` bila belum pernah berhasil dimuat.
  final DashboardSummary? summary;

  /// Bulan aktif berformat `YYYY-MM`; `null` berarti bulan berjalan.
  final String? targetMonth;

  /// `true` saat penyegaran latar berjalan tanpa indikator loading penuh.
  final bool isRefreshing;

  final CubitError? error;

  /// `true` selama pemuatan pertama berlangsung.
  bool get isLoading => status == DashboardStatus.loading;

  /// `true` bila ringkasan sudah tersedia.
  bool get hasData => summary != null && status == DashboardStatus.success;

  /// `true` bila gagal dan belum ada data untuk ditampilkan.
  bool get hasError => status == DashboardStatus.failure && summary == null;

  /// Total pemasukan bulan aktif (Rp).
  double get totalIncome => summary?.totalIncome ?? 0;

  /// Realisasi pengeluaran bulan aktif (Rp).
  double get currentExpense => summary?.currentExpense ?? 0;

  /// Arus kas bersih bulan aktif (Rp).
  double get netCashflow => summary?.netCashflow ?? 0;

  /// Saldo yang masih tersedia menurut backend (pemasukan − pengeluaran).
  double get remainingBalance => totalIncome - currentExpense;

  /// Batas anggaran bulanan (Rp).
  double get monthlyBudget => summary?.monthlyBudget ?? 0;

  /// Sisa anggaran nyata (Rp).
  double get remainingBudget => summary?.realRemainingBudget ?? 0;

  /// Risiko yang paling relevan untuk ditampilkan.
  RiskStatus get riskStatus => summary?.effectiveRiskStatus ?? RiskStatus.safe;

  /// `true` bila angka pemasukan berasal dari anggaran, bukan transaksi.
  bool get incomeIsEstimated => summary?.incomeIsEstimated ?? false;

  /// `true` bila prediksi berasal dari snapshot usang.
  bool get isStale => summary?.isStale ?? false;

  /// Beberapa transaksi terbaru bulan aktif (maksimal 8 dari backend).
  List<Transaction> get recentTransactions =>
      summary?.recentTransactions ?? const [];

  /// Deret harian kumulatif untuk grafik.
  List<DailyTrendPoint> get dailyTrend => summary?.dailyTrend ?? const [];

  /// Rincian pengeluaran per kategori.
  List<CategoryPredictionItem> get categoryBreakdown =>
      summary?.categoryBreakdown ?? const [];

  DashboardState copyWith({
    DashboardStatus? status,
    DashboardSummary? summary,
    String? targetMonth,
    bool? isRefreshing,
    CubitError? error,
    bool clearError = false,
    bool clearMonth = false,
  }) {
    return DashboardState(
      status: status ?? this.status,
      summary: summary ?? this.summary,
      targetMonth: clearMonth ? null : (targetMonth ?? this.targetMonth),
      isRefreshing: isRefreshing ?? this.isRefreshing,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [
    status,
    summary,
    targetMonth,
    isRefreshing,
    error,
  ];

  @override
  String toString() =>
      'DashboardState(status: ${status.name}, '
      'month: $targetMonth, refreshing: $isRefreshing)';
}
