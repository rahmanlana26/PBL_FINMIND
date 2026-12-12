import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/repositories/dashboard_repository.dart';
import 'package:finmind/presentation/bloc/budget/budget_change.dart';
import 'package:finmind/presentation/bloc/common/cubit_error.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_state.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';

/// Mengelola ringkasan dashboard mahasiswa.
///
/// Bila [changeNotifier] diberikan, cubit ini mendengarkan
/// [TransactionChangeNotifier] sehingga ringkasan otomatis disegarkan setiap
/// kali transaksi ditambah, diubah, atau dihapus — backend memang menghitung
/// ulang anggaran dan prediksi pada setiap operasi tulis transaksi.
///
/// Bila [budgetChangeNotifier] diberikan, cubit juga mendengarkan
/// [BudgetChangeNotifier]: mengubah `monthly_budget` mengubah ringkasan
/// dashboard (anggaran, sisa, pemanfaatan), sehingga kedua layar tidak pernah
/// menampilkan angka yang berbeda.
///
/// Penyegaran otomatis memakai [refresh] (tanpa indikator loading penuh) agar
/// angka yang sudah tampil tidak berkedip menjadi placeholder.
class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit({
    required DashboardRepository dashboardRepository,
    TransactionChangeNotifier? changeNotifier,
    BudgetChangeNotifier? budgetChangeNotifier,
  }) : this._(dashboardRepository, changeNotifier, budgetChangeNotifier);

  DashboardCubit._(
    this._dashboardRepository,
    TransactionChangeNotifier? cn,
    BudgetChangeNotifier? bcn,
  ) : super(const DashboardState.initial()) {
    _changeSubscription = cn?.stream.listen((change) {
      unawaited(_reloadForChange(change));
    });
    _budgetSubscription = bcn?.stream.listen((change) {
      unawaited(_reloadForBudgetChange(change));
    });
  }

  final DashboardRepository _dashboardRepository;
  StreamSubscription<TransactionChange>? _changeSubscription;
  StreamSubscription<BudgetChange>? _budgetSubscription;

  /// `true` bila cubit sedang mendengarkan perubahan transaksi.
  bool get listensToTransactionChanges => _changeSubscription != null;

  /// `true` bila cubit sedang mendengarkan perubahan anggaran.
  bool get listensToBudgetChanges => _budgetSubscription != null;

  /// Memuat ringkasan satu bulan.
  ///
  /// [targetMonth] harus `YYYY-MM` atau `null`; nilai tidak valid diabaikan
  /// repository sehingga backend memilih bulan berjalan.
  Future<void> load({String? targetMonth}) async {
    emit(
      state.copyWith(
        status: DashboardStatus.loading,
        targetMonth: targetMonth,
        clearMonth: targetMonth == null,
        clearError: true,
      ),
    );
    try {
      final summary = await _dashboardRepository.fetchSummary(
        targetMonth: targetMonth,
      );
      emit(
        DashboardState(
          status: DashboardStatus.success,
          summary: summary,
          targetMonth: targetMonth,
        ),
      );
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          status: DashboardStatus.failure,
          error: CubitError.fromException(error),
        ),
      );
    }
  }

  /// Menyegarkan ringkasan tanpa mengubah status menjadi loading penuh.
  ///
  /// Dipakai untuk *pull-to-refresh* dan setelah transaksi berubah. Bila
  /// penyegaran gagal sementara data lama masih ada, data lama dipertahankan
  /// dan galat hanya dicatat pada [DashboardState.error].
  Future<void> refresh() async {
    if (state.isRefreshing) return;
    emit(state.copyWith(isRefreshing: true, clearError: true));
    try {
      final summary = await _dashboardRepository.fetchSummary(
        targetMonth: state.targetMonth,
      );
      emit(
        DashboardState(
          status: DashboardStatus.success,
          summary: summary,
          targetMonth: state.targetMonth,
        ),
      );
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          isRefreshing: false,
          error: CubitError.fromException(error),
        ),
      );
    }
  }

  /// Mengganti bulan aktif lalu memuat ulang.
  ///
  /// [targetMonth] `null` berarti kembali ke bulan berjalan.
  Future<void> selectMonth(String? targetMonth) =>
      load(targetMonth: targetMonth);

  /// Menghapus pesan kesalahan terakhir.
  void clearError() {
    if (state.error == null) return;
    emit(state.copyWith(clearError: true));
  }

  /// Reaksi terhadap perubahan transaksi dari [TransactionChangeNotifier].
  ///
  /// Ringkasan hanya disegarkan bila sudah pernah dimuat; memuat data untuk
  /// layar yang belum dibuka hanya membuang kuota.
  Future<void> _reloadForChange(TransactionChange change) async {
    if (isClosed) return;
    if (state.status == DashboardStatus.initial) return;
    await refresh();
  }

  /// Reaksi terhadap perubahan anggaran dari [BudgetChangeNotifier].
  ///
  /// Anggaran bulanan mempengaruhi `monthly_budget`, `real_remaining_budget`,
  /// dan `actual_utilization_pct` pada ringkasan, sehingga ringkasan harus
  /// dimuat ulang. Sama seperti perubahan transaksi, penyegaran dilewati bila
  /// ringkasan belum pernah dimuat agar tidak ada request ganda saat cubit
  /// masih `initial`.
  Future<void> _reloadForBudgetChange(BudgetChange change) async {
    if (isClosed) return;
    if (state.status == DashboardStatus.initial) return;
    await refresh();
  }

  /// Melepas langganan perubahan transaksi **dan** anggaran.
  ///
  /// Wajib dipanggil oleh pemilik cubit (mis. lewat `BlocProvider`) agar tidak
  /// ada listener yang tertinggal.
  Future<void> disposeChangesSubscription() async {
    await _changeSubscription?.cancel();
    _changeSubscription = null;
    await _budgetSubscription?.cancel();
    _budgetSubscription = null;
  }

  @override
  Future<void> close() async {
    await disposeChangesSubscription();
    return super.close();
  }

  @override
  void emit(DashboardState state) {
    if (!isClosed) super.emit(state);
  }
}
