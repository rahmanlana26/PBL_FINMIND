import 'dart:async';

/// Sinyal perubahan **anggaran** yang dibagikan ke cubit lain.
///
/// Melengkapi [TransactionChangeNotifier]: backend menghitung ulang ringkasan
/// dashboard dari `monthly_budget`, sehingga saat pengguna membuat atau
/// mengubah anggaran, `DashboardCubit` juga harus memuat ulang datanya.
///
/// Alih-alih membuat `AnggaranPage` memanggil `DashboardCubit` secara langsung
/// (yang menciptakan ketergantungan antar-layar), `BudgetCubit` memancarkan
/// [BudgetChange] pada stream ini dan `DashboardCubit` mendengarkannya.
///
/// Stream bersifat *broadcast* agar dapat didengar beberapa cubit sekaligus,
/// dan setiap pendengar wajib membatalkan langganannya pada `close()`.
class BudgetChangeNotifier {
  final StreamController<BudgetChange> _controller =
      StreamController<BudgetChange>.broadcast();

  /// Stream perubahan anggaran.
  Stream<BudgetChange> get stream => _controller.stream;

  /// Memberi tahu pendengar bahwa anggaran berubah.
  void notify(BudgetChange change) {
    if (_controller.isClosed) return;
    _controller.add(change);
  }

  /// Menutup stream; pendengar otomatis berhenti menerima event.
  Future<void> dispose() => _controller.close();
}

/// Jenis perubahan anggaran.
enum BudgetChangeKind {
  /// Anggaran periode baru dibuat (`POST /api/budgets`).
  created,

  /// Batas anggaran periode yang ada diubah (`PUT /api/budgets/{YYYY-MM}`).
  updated,
}

/// Detail satu perubahan anggaran.
class BudgetChange {
  const BudgetChange({required this.kind, this.periodeBulan});

  /// Jenis perubahan.
  final BudgetChangeKind kind;

  /// Periode yang terpengaruh (`YYYY-MM`); `null` bila tidak diketahui.
  final String? periodeBulan;

  @override
  String toString() => 'BudgetChange(${kind.name}, periode: $periodeBulan)';
}
