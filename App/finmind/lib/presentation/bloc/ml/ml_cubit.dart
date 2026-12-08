import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/ml_prediction.dart';
import 'package:finmind/data/repositories/ml_repository.dart';
import 'package:finmind/presentation/bloc/common/cubit_error.dart';
import 'package:finmind/presentation/bloc/ml/ml_state.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';

/// Mengelola prediksi FinMind-ML.
///
/// Dua sumber data tersedia di [MlRepository]:
/// - [loadPrediction] membaca snapshot tersimpan (`GET /api/ml/predictions/...`).
/// - [predict] meminta layanan ML menghitung ulang (`POST /api/ml/predict`).
///
/// Cubit sengaja **tidak** menafsirkan angka saat [ModelStatus] bukan `ok`;
/// status tersebut diteruskan apa adanya lewat [MlState.modelStatus] agar UI
/// menampilkan alasannya, bukan proyeksi palsu.
///
/// Bila [changeNotifier] diberikan, snapshot dimuat ulang setiap kali transaksi
/// berubah karena backend menandai prediksi lama sebagai `stale`.
class MlCubit extends Cubit<MlState> {
  MlCubit({
    required MlRepository mlRepository,
    TransactionChangeNotifier? changeNotifier,
  }) : this._(mlRepository, changeNotifier);

  MlCubit._(this._mlRepository, TransactionChangeNotifier? cn)
    : super(const MlState.initial()) {
    _changeSubscription = cn?.stream.listen((change) {
      unawaited(_reloadForChange(change));
    });
  }

  final MlRepository _mlRepository;
  StreamSubscription<TransactionChange>? _changeSubscription;

  /// `true` bila cubit sedang mendengarkan perubahan transaksi.
  bool get listensToTransactionChanges => _changeSubscription != null;

  /// Membaca snapshot prediksi tersimpan untuk [targetMonth].
  ///
  /// [targetMonth] `null` berarti bulan berjalan, sehingga
  /// [MlRepository.fetchPrediction] tidak dipanggil (path-nya wajib memuat
  /// periode). Dalam kasus itu cubit memakai [predict] agar backend memilih
  /// bulan berjalan.
  Future<void> loadPrediction({String? targetMonth}) async {
    emit(
      state.copyWith(
        status: MlStatus.loading,
        targetMonth: targetMonth,
        clearMonth: targetMonth == null,
        clearError: true,
      ),
    );
    try {
      final prediction = await _mlRepository.predict(targetMonth: targetMonth);
      emit(
        MlState(
          status: MlStatus.success,
          prediction: prediction,
          targetMonth: targetMonth,
        ),
      );
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          status: MlStatus.failure,
          error: CubitError.fromException(error),
        ),
      );
    }
  }

  /// Memuat snapshot tersimpan untuk periode tertentu (`YYYY-MM`).
  ///
  /// Berbeda dengan [predict], method ini tidak meminta layanan ML menghitung
  /// ulang sehingga lebih murah; gunakan bila periode sudah diketahui pasti.
  Future<void> loadSaved(String periodeBulan) async {
    emit(
      state.copyWith(
        status: MlStatus.loading,
        targetMonth: periodeBulan,
        clearError: true,
      ),
    );
    try {
      final prediction = await _mlRepository.fetchPrediction(periodeBulan);
      emit(
        MlState(
          status: MlStatus.success,
          prediction: prediction,
          targetMonth: periodeBulan,
        ),
      );
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          status: MlStatus.failure,
          error: CubitError.fromException(error),
        ),
      );
    }
  }

  /// Meminta layanan ML menghitung ulang prediksi.
  ///
  /// [isPredicting] dipakai UI untuk menampilkan indikator pada tombol
  /// "Perbarui Prediksi" tanpa menghilangkan angka yang sudah tampil.
  Future<MlPrediction?> predict({String? targetMonth}) async {
    if (state.isPredicting) return null;
    emit(
      state.copyWith(
        isPredicting: true,
        targetMonth: targetMonth,
        clearMonth: targetMonth == null,
        clearError: true,
      ),
    );
    try {
      final prediction = await _mlRepository.predict(targetMonth: targetMonth);
      emit(
        MlState(
          status: MlStatus.success,
          prediction: prediction,
          targetMonth: targetMonth,
        ),
      );
      return prediction;
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          isPredicting: false,
          error: CubitError.fromException(error),
        ),
      );
      return null;
    }
  }

  /// Menyegarkan snapshot tanpa mengubah status menjadi loading penuh.
  Future<void> refresh() async {
    if (state.isPredicting) return;
    try {
      final month = state.targetMonth;
      final prediction = month == null
          ? await _mlRepository.predict()
          : await _mlRepository.fetchPrediction(month);
      emit(state.copyWith(status: MlStatus.success, prediction: prediction));
    } on ApiException catch (error) {
      emit(state.copyWith(error: CubitError.fromException(error)));
    }
  }

  /// Menghapus pesan kesalahan terakhir.
  void clearError() {
    if (state.error == null) return;
    emit(state.copyWith(clearError: true));
  }

  Future<void> _reloadForChange(TransactionChange change) async {
    if (isClosed) return;
    if (state.status == MlStatus.initial) return;
    await refresh();
  }

  @override
  Future<void> close() async {
    await _changeSubscription?.cancel();
    _changeSubscription = null;
    return super.close();
  }
}
