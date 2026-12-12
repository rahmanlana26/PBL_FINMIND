import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/data/repositories/transaction_repository.dart';
import 'package:finmind/presentation/bloc/common/cubit_error.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_state.dart';

/// Mengelola daftar transaksi pengguna.
///
/// Tanggung jawab:
/// 1. Memuat transaksi dengan filter bulan/jenis/limit.
/// 2. Menjalankan operasi tulis (buat/ubah/hapus) lalu memuat ulang daftar.
/// 3. Memancarkan [TransactionChange] lewat [TransactionChangeNotifier] agar
///    `DashboardCubit`, `BudgetCubit`, dan `MlCubit` ikut menyegarkan data —
///    backend memang menyinkronkan anggaran & prediksi setiap transaksi ditulis.
class TransactionCubit extends Cubit<TransactionState> {
  TransactionCubit({
    required TransactionRepository transactionRepository,
    TransactionChangeNotifier? changeNotifier,
  }) : this._(transactionRepository, changeNotifier);

  TransactionCubit._(this._transactionRepository, this._changeNotifier)
    : super(const TransactionState.initial());

  final TransactionRepository _transactionRepository;
  final TransactionChangeNotifier? _changeNotifier;

  /// Memuat daftar transaksi.
  ///
  /// [targetMonth] harus berformat `YYYY-MM` atau `null`; nilai tidak valid
  /// diabaikan repository sehingga seluruh periode yang dimuat.
  ///
  /// [kategori] adalah `Category.nama` apa adanya dari backend; `null` atau
  /// string kosong berarti semua kategori. Pencarian teks **tidak** diteruskan
  /// ke sini karena backend tidak menyediakan parameter `q`.
  Future<void> load({
    String? targetMonth,
    TransactionType? jenis,
    String? kategori,
    int limit = 100,
    int offset = 0,
  }) async {
    final kategoriBersih = _normalisasiKategori(kategori);
    emit(
      state.copyWith(
        status: TransactionStatus.loading,
        targetMonth: targetMonth,
        jenisFilter: jenis,
        kategoriFilter: kategoriBersih,
        clearError: true,
        clearMonth: targetMonth == null,
        clearJenis: jenis == null,
        clearKategori: kategoriBersih == null,
      ),
    );
    try {
      final transactions = await _transactionRepository.fetchAll(
        targetMonth: targetMonth,
        jenis: jenis,
        kategori: kategoriBersih,
        limit: limit,
        offset: offset,
      );
      emit(
        TransactionState(
          status: TransactionStatus.success,
          transactions: List.unmodifiable(transactions),
          targetMonth: targetMonth,
          jenisFilter: jenis,
          kategoriFilter: kategoriBersih,
        ),
      );
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          status: TransactionStatus.failure,
          error: CubitError.fromException(error),
        ),
      );
    }
  }

  /// Memuat ulang memakai filter yang sedang aktif.
  Future<void> reload() => load(
    targetMonth: state.targetMonth,
    jenis: state.jenisFilter,
    kategori: state.kategoriFilter,
  );

  /// Memuat ulang tanpa mengubah status menjadi loading penuh.
  ///
  /// Dipakai setelah operasi tulis berhasil agar daftar tetap terlihat.
  Future<void> refresh() async {
    if (state.isSubmitting) return;
    try {
      final transactions = await _transactionRepository.fetchAll(
        targetMonth: state.targetMonth,
        jenis: state.jenisFilter,
        kategori: state.kategoriFilter,
      );
      emit(
        state.copyWith(
          status: TransactionStatus.success,
          transactions: List.unmodifiable(transactions),
        ),
      );
    } on ApiException catch (error) {
      emit(state.copyWith(error: CubitError.fromException(error)));
    }
  }

  /// Mengambil satu transaksi dari server (`GET /api/transactions/{id}`).
  ///
  /// Dipakai halaman detail agar data yang ditampilkan selalu versi terbaru,
  /// bukan salinan dari daftar yang mungkin sudah usang. Bila gagal,
  /// mengembalikan `null` dan mencatat [TransactionState.error].
  Future<Transaction?> loadDetail(int id) async {
    try {
      return await _transactionRepository.fetchById(id);
    } on ApiException catch (error) {
      if (!isClosed) {
        emit(state.copyWith(error: CubitError.fromException(error)));
      }
      return null;
    }
  }

  /// Membuat transaksi baru lalu memuat ulang daftar.
  ///
  /// Mengembalikan transaksi hasil server, atau `null` bila gagal. Setelah
  /// berhasil, [TransactionChangeKind.created] dipancarkan sehingga dashboard,
  /// anggaran, dan prediksi ikut disegarkan.
  Future<Transaction?> create(Transaction draft) async {
    if (state.isSubmitting) return null;
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final created = await _transactionRepository.create(draft);
      await _reloadAfterWrite();
      _changeNotifier?.notify(
        TransactionChange(
          kind: TransactionChangeKind.created,
          transactionId: created.id,
        ),
      );
      return created;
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

  /// Mengubah transaksi; hanya field yang diisi yang dikirim.
  Future<Transaction?> update(
    int id, {
    int? categoryId,
    String? kategori,
    double? nominal,
    DateTime? tanggal,
    TransactionType? jenis,
    String? catatan,
  }) async {
    if (state.isSubmitting) return null;
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final updated = await _transactionRepository.update(
        id,
        categoryId: categoryId,
        kategori: kategori,
        nominal: nominal,
        tanggal: tanggal,
        jenis: jenis,
        catatan: catatan,
      );
      await _reloadAfterWrite();
      _changeNotifier?.notify(
        TransactionChange(
          kind: TransactionChangeKind.updated,
          transactionId: id,
        ),
      );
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

  /// Menghapus transaksi.
  ///
  /// [TransactionChangeKind.deleted] hanya dipancarkan bila server
  /// mengonfirmasi penghapusan.
  Future<bool> delete(int id) async {
    if (state.isSubmitting) return false;
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final deleted = await _transactionRepository.delete(id);
      if (deleted) {
        await _reloadAfterWrite();
        _changeNotifier?.notify(
          TransactionChange(
            kind: TransactionChangeKind.deleted,
            transactionId: id,
          ),
        );
      } else {
        emit(state.copyWith(isSubmitting: false));
      }
      return deleted;
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          isSubmitting: false,
          error: CubitError.fromException(error),
        ),
      );
      return false;
    }
  }

  /// Menghapus pesan kesalahan terakhir.
  void clearError() {
    if (state.error == null) return;
    emit(state.copyWith(clearError: true));
  }

  /// Memuat ulang daftar setelah operasi tulis berhasil.
  ///
  /// Kegagalan muat ulang tidak membatalkan operasi tulis yang sudah sukses;
  /// galatnya hanya dicatat sebagai [TransactionState.error].
  Future<void> _reloadAfterWrite() async {
    try {
      final transactions = await _transactionRepository.fetchAll(
        targetMonth: state.targetMonth,
        jenis: state.jenisFilter,
        kategori: state.kategoriFilter,
      );
      emit(
        state.copyWith(
          status: TransactionStatus.success,
          transactions: List.unmodifiable(transactions),
          isSubmitting: false,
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

  /// Merapikan nama kategori filter.
  ///
  /// Mengembalikan `null` bila kosong agar backend tidak menerima `kategori=`
  /// kosong yang dapat disalahartikan sebagai filter aktif. Nama yang
  /// dikembalikan tidak diubah huruf besar/kecilnya supaya identik dengan
  /// `Category.nama` dari server.
  String? _normalisasiKategori(String? kategori) {
    if (kategori == null) return null;
    final bersih = kategori.trim();
    return bersih.isEmpty ? null : bersih;
  }

  @override
  void emit(TransactionState state) {
    if (!isClosed) super.emit(state);
  }
}
