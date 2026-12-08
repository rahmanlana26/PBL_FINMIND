import 'package:equatable/equatable.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/presentation/bloc/common/cubit_error.dart';

/// Status pemuatan daftar transaksi.
enum TransactionStatus {
  /// Belum pernah dimuat.
  initial,

  /// Sedang memuat.
  loading,

  /// Daftar berhasil dimuat.
  success,

  /// Pemuatan gagal.
  failure,
}

/// State [TransactionCubit].
class TransactionState extends Equatable {
  const TransactionState({
    this.status = TransactionStatus.initial,
    this.transactions = const [],
    this.targetMonth,
    this.jenisFilter,
    this.kategoriFilter,
    this.isSubmitting = false,
    this.error,
  });

  const TransactionState.initial() : this();

  final TransactionStatus status;

  /// Transaksi terbaru lebih dulu (urutan dari backend).
  final List<Transaction> transactions;

  /// Bulan aktif berformat `YYYY-MM`; `null` berarti seluruh periode.
  final String? targetMonth;

  /// Filter jenis aktif; `null` berarti pemasukan dan pengeluaran.
  final TransactionType? jenisFilter;

  /// Filter nama kategori aktif; `null` berarti semua kategori.
  ///
  /// Nilainya adalah `Category.nama` apa adanya dari backend sehingga chip
  /// filter pada UI dapat diteruskan langsung sebagai query `kategori`.
  final String? kategoriFilter;

  /// `true` selama operasi tulis berjalan.
  final bool isSubmitting;

  final CubitError? error;

  /// `true` selama pemuatan berlangsung.
  bool get isLoading => status == TransactionStatus.loading;

  /// `true` bila daftar sudah dimuat (meski kosong).
  bool get hasData => status == TransactionStatus.success;

  /// `true` bila belum ada transaksi pada filter aktif.
  bool get isEmpty =>
      status == TransactionStatus.success && transactions.isEmpty;

  /// `true` bila pemuatan gagal dan belum ada data untuk ditampilkan.
  bool get hasError =>
      status == TransactionStatus.failure && transactions.isEmpty;

  /// `true` bila ada filter selain "semua" yang sedang aktif.
  bool get hasActiveFilter =>
      targetMonth != null || jenisFilter != null || kategoriFilter != null;

  /// Total pemasukan pada daftar yang sedang ditampilkan.
  double get totalIncome => transactions
      .where((t) => t.isIncome)
      .fold(0, (sum, t) => sum + t.nominal);

  /// Total pengeluaran pada daftar yang sedang ditampilkan.
  double get totalExpense => transactions
      .where((t) => t.isExpense)
      .fold(0, (sum, t) => sum + t.nominal);

  /// Arus kas bersih dari daftar yang sedang ditampilkan.
  double get netCashflow => totalIncome - totalExpense;

  TransactionState copyWith({
    TransactionStatus? status,
    List<Transaction>? transactions,
    String? targetMonth,
    TransactionType? jenisFilter,
    String? kategoriFilter,
    bool? isSubmitting,
    CubitError? error,
    bool clearError = false,
    bool clearMonth = false,
    bool clearJenis = false,
    bool clearKategori = false,
  }) {
    return TransactionState(
      status: status ?? this.status,
      transactions: transactions ?? this.transactions,
      targetMonth: clearMonth ? null : (targetMonth ?? this.targetMonth),
      jenisFilter: clearJenis ? null : (jenisFilter ?? this.jenisFilter),
      kategoriFilter: clearKategori
          ? null
          : (kategoriFilter ?? this.kategoriFilter),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [
    status,
    transactions,
    targetMonth,
    jenisFilter,
    kategoriFilter,
    isSubmitting,
    error,
  ];

  @override
  String toString() =>
      'TransactionState(status: ${status.name}, '
      'count: ${transactions.length}, month: $targetMonth, '
      'jenis: ${jenisFilter?.apiValue}, kategori: $kategoriFilter)';
}
