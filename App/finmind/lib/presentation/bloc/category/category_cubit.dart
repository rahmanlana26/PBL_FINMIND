import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/category.dart';
import 'package:finmind/data/repositories/category_repository.dart';
import 'package:finmind/presentation/bloc/category/category_state.dart';
import 'package:finmind/presentation/bloc/common/cubit_error.dart';

/// Mengelola daftar kategori transaksi (`GET /api/categories`).
///
/// Kategori adalah data referensi: dipakai form pemasukan/pengeluaran untuk
/// memilih `category_id`. Karena itu setelah setiap operasi tulis cubit
/// memuat ulang daftar agar UI tidak menampilkan kategori yang sudah dihapus
/// atau melewatkan kategori baru.
class CategoryCubit extends Cubit<CategoryState> {
  CategoryCubit({required CategoryRepository categoryRepository})
    : this._(categoryRepository);

  CategoryCubit._(this._categoryRepository)
    : super(const CategoryState.initial());

  final CategoryRepository _categoryRepository;

  /// Memuat seluruh kategori yang dapat dipakai pengguna aktif.
  ///
  /// [jenis] opsional untuk menyaring satu jenis saja; hasilnya tetap disimpan
  /// pada [CategoryState.categories] apa adanya.
  Future<void> load({TransactionType? jenis}) async {
    emit(state.copyWith(status: CategoryStatus.loading, clearError: true));
    try {
      final categories = await _categoryRepository.fetchAll(jenis: jenis);
      emit(
        CategoryState(
          status: CategoryStatus.success,
          categories: List.unmodifiable(categories),
        ),
      );
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          status: CategoryStatus.failure,
          error: CubitError.fromException(error),
        ),
      );
    }
  }

  /// Memuat ulang daftar tanpa menampilkan indikator loading penuh.
  ///
  /// Dipakai setelah transaksi berhasil disimpan, ketika daftar sudah
  /// ditampilkan dan hanya perlu disegarkan.
  Future<void> refresh() async {
    if (state.isSubmitting) return;
    try {
      final categories = await _categoryRepository.fetchAll();
      emit(
        CategoryState(
          status: CategoryStatus.success,
          categories: List.unmodifiable(categories),
        ),
      );
    } on ApiException catch (error) {
      emit(state.copyWith(error: CubitError.fromException(error)));
    }
  }

  /// Membuat kategori baru lalu memuat ulang daftar.
  ///
  /// Mengembalikan kategori hasil server, atau `null` bila gagal (state
  /// [CategoryState.error] sudah terisi). Duplikat nama ditolak backend
  /// dengan HTTP 409 sehingga muncul sebagai [ApiErrorType.validation].
  Future<Category?> create(Category category) async {
    if (state.isSubmitting) return null;
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final created = await _categoryRepository.create(category);
      await _reloadAfterWrite();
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

  /// Mengubah kategori; hanya field yang diisi yang dikirim.
  Future<Category?> update(
    int id, {
    String? nama,
    TransactionType? jenis,
    String? ikon,
    String? warna,
  }) async {
    if (state.isSubmitting) return null;
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final updated = await _categoryRepository.update(
        id,
        nama: nama,
        jenis: jenis,
        ikon: ikon,
        warna: warna,
      );
      await _reloadAfterWrite();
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

  /// Menghapus kategori.
  ///
  /// Kategori sistem tidak dapat dihapus; backend membalas HTTP 403 sehingga
  /// pesannya diteruskan ke UI. Daftar hanya dimuat ulang bila server
  /// mengonfirmasi penghapusan.
  Future<bool> delete(int id) async {
    if (state.isSubmitting) return false;
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final deleted = await _categoryRepository.delete(id);
      if (deleted) {
        await _reloadAfterWrite();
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

  /// Menghapus pesan kesalahan terakhir, mis. setelah SnackBar ditutup.
  void clearError() {
    if (state.error == null) return;
    emit(state.copyWith(clearError: true));
  }

  /// Memuat ulang daftar setelah operasi tulis berhasil.
  ///
  /// Kegagalan muat ulang tidak membatalkan operasi tulis yang sudah sukses,
  /// sehingga hanya dicatat sebagai [CategoryState.error] tanpa mengubah
  /// [CategoryState.status] menjadi failure.
  Future<void> _reloadAfterWrite() async {
    try {
      final categories = await _categoryRepository.fetchAll();
      emit(
        CategoryState(
          status: CategoryStatus.success,
          categories: List.unmodifiable(categories),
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
  void emit(CategoryState state) {
    if (!isClosed) super.emit(state);
  }
}
