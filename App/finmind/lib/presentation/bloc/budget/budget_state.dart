import 'package:equatable/equatable.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/budget_prediction.dart';
import 'package:finmind/presentation/bloc/common/cubit_error.dart';

/// Status pemuatan riwayat anggaran.
enum BudgetStatus {
  /// Belum pernah dimuat.
  initial,

  /// Sedang memuat.
  loading,

  /// Riwayat berhasil dimuat.
  success,

  /// Pemuatan gagal.
  failure,
}

/// State [BudgetCubit].
///
/// Menyimpan seluruh periode anggaran (`GET /api/budgets`) sekaligus menandai
/// satu periode aktif. Backend menyinkronkan baris anggaran setiap kali dibaca,
/// sehingga [activeBudget] selalu mencerminkan realisasi terbaru.
class BudgetState extends Equatable {
  const BudgetState({
    this.status = BudgetStatus.initial,
    this.budgets = const [],
    this.activeMonth,
    this.isSubmitting = false,
    this.error,
  });

  const BudgetState.initial() : this();

  final BudgetStatus status;

  /// Riwayat anggaran, terbaru lebih dulu (urutan backend).
  final List<BudgetPrediction> budgets;

  /// Periode aktif `YYYY-MM`; `null` berarti periode terbaru pada [budgets].
  final String? activeMonth;

  /// `true` selama operasi tulis berjalan.
  final bool isSubmitting;

  final CubitError? error;

  /// `true` selama pemuatan berlangsung.
  bool get isLoading => status == BudgetStatus.loading;

  /// `true` bila riwayat sudah dimuat (meski kosong).
  bool get hasData => status == BudgetStatus.success;

  /// `true` bila belum ada anggaran sama sekali.
  bool get isEmpty => status == BudgetStatus.success && budgets.isEmpty;

  /// `true` bila pemuatan gagal dan belum ada data.
  bool get hasError => status == BudgetStatus.failure && budgets.isEmpty;

  /// Anggaran untuk periode aktif.
  ///
  /// Memakai [activeMonth] bila diisi; jika tidak, periode terbaru dipakai
  /// supaya UI tidak perlu memilih manual saat pertama dibuka.
  BudgetPrediction? get activeBudget {
    if (budgets.isEmpty) return null;
    final month = activeMonth;
    if (month == null) return budgets.first;
    for (final budget in budgets) {
      if (budget.periodeBulan == month) return budget;
    }
    return budgets.first;
  }

  /// Batas anggaran periode aktif (Rp).
  double get monthlyBudget => activeBudget?.monthlyBudget ?? 0;

  /// Realisasi pengeluaran periode aktif (Rp).
  double get currentExpense => activeBudget?.currentExpense ?? 0;

  /// Sisa anggaran periode aktif (Rp).
  double get remainingBudget => activeBudget?.realRemainingBudget ?? 0;

  /// Risiko periode aktif.
  RiskStatus get riskStatus => activeBudget?.riskStatus ?? RiskStatus.safe;

  /// `true` bila periode aktif belum memiliki anggaran.
  bool get hasNoBudget => activeBudget == null || monthlyBudget <= 0;

  /// Mencari anggaran berdasarkan periode `YYYY-MM`.
  BudgetPrediction? findByMonth(String periodeBulan) {
    for (final budget in budgets) {
      if (budget.periodeBulan == periodeBulan) return budget;
    }
    return null;
  }

  BudgetState copyWith({
    BudgetStatus? status,
    List<BudgetPrediction>? budgets,
    String? activeMonth,
    bool? isSubmitting,
    CubitError? error,
    bool clearError = false,
    bool clearActiveMonth = false,
  }) {
    return BudgetState(
      status: status ?? this.status,
      budgets: budgets ?? this.budgets,
      activeMonth: clearActiveMonth ? null : (activeMonth ?? this.activeMonth),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [
    status,
    budgets,
    activeMonth,
    isSubmitting,
    error,
  ];

  @override
  String toString() =>
      'BudgetState(status: ${status.name}, '
      'count: ${budgets.length}, active: $activeMonth)';
}
