import 'package:equatable/equatable.dart';

import 'package:finmind/data/models/category.dart';
import 'package:finmind/presentation/bloc/common/cubit_error.dart';

/// Status pemuatan daftar kategori.
enum CategoryStatus {
  /// Belum pernah dimuat.
  initial,

  /// Sedang memuat.
  loading,

  /// Daftar berhasil dimuat.
  success,

  /// Pemuatan gagal.
  failure,
}

/// State [CategoryCubit].
///
/// Daftar kategori dipisah per jenis agar form transaksi tidak perlu memfilter
/// ulang. [isSubmitting] dipakai untuk operasi tulis (buat/ubah/hapus) sehingga
/// UI dapat menampilkan indikator tanpa menghilangkan daftar yang sudah ada.
class CategoryState extends Equatable {
  const CategoryState({
    this.status = CategoryStatus.initial,
    this.categories = const [],
    this.isSubmitting = false,
    this.error,
  });

  const CategoryState.initial() : this();

  final CategoryStatus status;

  /// Seluruh kategori (sistem + milik pengguna).
  final List<Category> categories;

  /// `true` selama operasi tulis berjalan.
  final bool isSubmitting;

  final CubitError? error;

  /// Kategori pengeluaran, urut sesuai respons backend.
  List<Category> get expenses =>
      categories.where((c) => c.isExpense).toList(growable: false);

  /// Kategori pemasukan, urut sesuai respons backend.
  List<Category> get incomes =>
      categories.where((c) => c.isIncome).toList(growable: false);

  /// `true` selama pemuatan pertama berlangsung.
  bool get isLoading => status == CategoryStatus.loading;

  /// `true` bila daftar sudah dimuat (meski kosong).
  bool get hasData => status == CategoryStatus.success;

  /// `true` bila daftar kosong setelah pemuatan berhasil.
  bool get isEmpty => status == CategoryStatus.success && categories.isEmpty;

  /// `true` bila pemuatan gagal dan belum ada data untuk ditampilkan.
  bool get hasError => status == CategoryStatus.failure && categories.isEmpty;

  /// Mencari kategori berdasarkan id; `null` bila tidak ada.
  Category? findById(int id) {
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  CategoryState copyWith({
    CategoryStatus? status,
    List<Category>? categories,
    bool? isSubmitting,
    CubitError? error,
    bool clearError = false,
  }) {
    return CategoryState(
      status: status ?? this.status,
      categories: categories ?? this.categories,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [status, categories, isSubmitting, error];

  @override
  String toString() =>
      'CategoryState(status: ${status.name}, '
      'count: ${categories.length}, submitting: $isSubmitting)';
}
