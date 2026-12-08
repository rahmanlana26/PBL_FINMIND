import 'dart:async';

/// Sinyal perubahan data transaksi yang dibagikan ke cubit lain.
///
/// Backend menyinkronkan anggaran dan prediksi setiap kali transaksi ditulis
/// (`sync_budget_and_prediction`), sehingga `DashboardCubit`, `BudgetCubit`, dan
/// `MlCubit` perlu memuat ulang datanya. Alih-alih membuat cubit saling
/// bergantung, `TransactionCubit` memancarkan [TransactionChange] pada stream
/// ini dan cubit lain mendengarkannya.
///
/// Stream bersifat *broadcast* agar dapat didengar beberapa cubit sekaligus,
/// dan setiap pendengar wajib membatalkan langganannya pada `close()`.
class TransactionChangeNotifier {
  final StreamController<TransactionChange> _controller =
      StreamController<TransactionChange>.broadcast();

  /// Stream perubahan transaksi.
  Stream<TransactionChange> get stream => _controller.stream;

  /// Memberi tahu pendengar bahwa data transaksi berubah.
  void notify(TransactionChange change) {
    if (_controller.isClosed) return;
    _controller.add(change);
  }

  /// Menutup stream; pendengar otomatis berhenti menerima event.
  Future<void> dispose() => _controller.close();
}

/// Jenis perubahan transaksi.
enum TransactionChangeKind {
  /// Transaksi baru dibuat.
  created,

  /// Transaksi yang ada diubah.
  updated,

  /// Transaksi dihapus.
  deleted,
}

/// Detail satu perubahan transaksi.
class TransactionChange {
  const TransactionChange({required this.kind, this.transactionId});

  /// Jenis perubahan.
  final TransactionChangeKind kind;

  /// Id transaksi yang terpengaruh; `null` untuk perubahan massal.
  final int? transactionId;

  @override
  String toString() => 'TransactionChange(${kind.name}, id: $transactionId)';
}
