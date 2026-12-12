import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/budget_prediction.dart';
import 'package:finmind/data/repositories/budget_repository.dart';
import 'package:finmind/presentation/bloc/budget/budget_change.dart';
import 'package:finmind/presentation/bloc/budget/budget_state.dart';
import 'package:finmind/presentation/bloc/common/cubit_error.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';

/// Mengelola anggaran bulanan pengguna.
///
/// `GET /api/budgets` sudah memuat seluruh periode dan menyinkronkan angka
/// realisasi di sisi server, sehingga satu request cukup untuk layar Anggaran.
/// Bila [changeNotifier] diberikan, cubit menyegarkan diri setiap kali
/// transaksi berubah karena backend menghitung ulang anggaran pada setiap
/// operasi tulis transaksi.
///
/// Bila [budgetChangeNotifier] diberikan, setiap simpan/ubah anggaran
/// memancarkan [BudgetChange] agar `DashboardCubit` ikut memperbarui ringkasan
/// (anggaran bulanan adalah salah satu input ringkasan dashboard).
class BudgetCubit extends Cubit<BudgetState> {
  BudgetCubit({
    required BudgetRepository budgetRepository,
    TransactionChangeNotifier? changeNotifier,
    BudgetChangeNotifier? budgetChangeNotifier,
  }) : this._(budgetRepository, changeNotifier, budgetChangeNotifier);

  BudgetCubit._(
    this._budgetRepository,
    TransactionChangeNotifier? cn,
    this._budgetChangeNotifier,
  ) : super(const BudgetState.initial()) {
    _changeSubscription = cn?.stream.listen((change) {
      unawaited(_reloadForChange(change));
    });
  }

  final BudgetRepository _budgetRepository;
  final BudgetChangeNotifier? _budgetChangeNotifier;
  StreamSubscription<TransactionChange>? _changeSubscription;

  /// `true` bila cubit sedang mendengarkan perubahan transaksi.
  bool get listensToTransactionChanges => _changeSubscription != null;

  /// Memuat riwayat anggaran seluruh periode.
  Future<void> load() async {
    emit(state.copyWith(status: BudgetStatus.loading, clearError: true));
    try {
      final budgets = await _budgetRepository.fetchAll();
      emit(
        BudgetState(
          status: BudgetStatus.success,
          budgets: List.unmodifiable(budgets),
          activeMonth: state.activeMonth,
        ),
      );
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          status: BudgetStatus.failure,
          error: CubitError.fromException(error),
        ),
      );
    }
  }

  /// Memuat ulang tanpa mengubah status menjadi loading penuh.
  Future<void> refresh() async {
    if (state.isSubmitting) return;
    try {
      final budgets = await _budgetRepository.fetchAll();
      emit(
        state.copyWith(
          status: BudgetStatus.success,
          budgets: List.unmodifiable(budgets),
        ),
      );
    } on ApiException catch (error) {
      emit(state.copyWith(error: CubitError.fromException(error)));
    }
  }

  /// Mengambil satu periode saja (`GET /api/budgets/{YYYY-MM}`).
  ///
  /// Hasilnya dimasukkan ke [BudgetState.budgets] (menggantikan periode yang
  /// sama bila sudah ada) dan dijadikan periode aktif.
  Future<BudgetPrediction?> loadMonth(String periodeBulan) async {
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final budget = await _budgetRepository.fetchByMonth(periodeBulan);
      final merged = [
        budget,
        ...state.budgets.where((b) => b.periodeBulan != periodeBulan),
      ];
      emit(
        BudgetState(
          status: BudgetStatus.success,
          budgets: List.unmodifiable(merged),
          activeMonth: periodeBulan,
        ),
      );
      return budget;
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          isSubmitting: false,
          error: CubitError.fromException(error),
        ),
      );
      return null;
    }
  }

  /// Menyimpan (upsert) anggaran satu periode lalu memuat ulang riwayat.
  Future<BudgetPrediction?> save({
    required String periodeBulan,
    required double monthlyBudget,
  }) async {
    if (state.isSubmitting) return null;
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final saved = await _budgetRepository.upsert(
        periodeBulan: periodeBulan,
        monthlyBudget: monthlyBudget,
      );
      await _reloadAfterWrite(activeMonth: periodeBulan);
      _notifyBudgetChange(BudgetChangeKind.created, periodeBulan);
      return saved;
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          isSubmitting: false,
          error: CubitError.fromException(error),
        ),
      );
      return null;
    }
  }

  /// Mengubah nominal anggaran periode yang sudah ada.
  Future<BudgetPrediction?> updateMonthlyBudget(
    String periodeBulan, {
    required double monthlyBudget,
  }) async {
    if (state.isSubmitting) return null;
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final updated = await _budgetRepository.updateMonthlyBudget(
        periodeBulan,
        monthlyBudget: monthlyBudget,
      );
      await _reloadAfterWrite(activeMonth: periodeBulan);
      _notifyBudgetChange(BudgetChangeKind.updated, periodeBulan);
      return updated;
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          isSubmitting: false,
          error: CubitError.fromException(error),
        ),
      );
      return null;
    }
  }

  /// Mengganti periode aktif tanpa request tambahan.
  ///
  /// Bila [periodeBulan] belum ada di [BudgetState.budgets], data periode
  /// tersebut diambil lewat [loadMonth].
  Future<void> selectMonth(String periodeBulan) async {
    if (state.findByMonth(periodeBulan) == null) {
      await loadMonth(periodeBulan);
      return;
    }
    emit(state.copyWith(activeMonth: periodeBulan, clearError: true));
  }

  /// Menghapus pesan kesalahan terakhir.
  void clearError() {
    if (state.error == null) return;
    emit(state.copyWith(clearError: true));
  }

  Future<void> _reloadForChange(TransactionChange change) async {
    if (isClosed) return;
    if (state.status == BudgetStatus.initial) return;
    await refresh();
  }

  /// Memancarkan perubahan anggaran agar dashboard ikut disegarkan.
  ///
  /// Aman dipanggil saat stream sudah ditutup (notifier mengabaikannya).
  void _notifyBudgetChange(BudgetChangeKind kind, String periodeBulan) {
    _budgetChangeNotifier?.notify(
      BudgetChange(kind: kind, periodeBulan: periodeBulan),
    );
  }

  Future<void> _reloadAfterWrite({required String activeMonth}) async {
    try {
      final budgets = await _budgetRepository.fetchAll();
      emit(
        BudgetState(
          status: BudgetStatus.success,
          budgets: List.unmodifiable(budgets),
          activeMonth: activeMonth,
        ),
      );
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          isSubmitting: false,
          error: CubitError.fromException(error),
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _changeSubscription?.cancel();
    _changeSubscription = null;
    return super.close();
  }

  @override
  void emit(BudgetState state) {
    if (!isClosed) super.emit(state);
  }
}
