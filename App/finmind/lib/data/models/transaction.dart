import 'package:equatable/equatable.dart';

import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/data/models/api_enums.dart';

/// Transaksi keuangan, sesuai `TransactionOut` di
/// `app/schemas/transaction.py`.
///
/// ```json
/// {
///   "id": 12,
///   "user_id": 1,
///   "category_id": 3,
///   "kategori": "Makanan & Minuman",
///   "nominal": 18000.0,
///   "tanggal": "2024-10-29",
///   "jenis": "pengeluaran",
///   "catatan": "Makan siang di kantin",
///   "created_at": "2024-10-29T13:45:00"
/// }
/// ```
///
/// Backend **tidak** menyimpan jam transaksi maupun metode pembayaran. Karena
/// itu tidak ada field `title`, `time`, atau `paymentMethod` di sini: judul pada
/// UI dipetakan ke [catatan], sedangkan teks jam/metode buatan harus dihapus
/// dari desain.
class Transaction extends Equatable {
  const Transaction({
    required this.id,
    required this.userId,
    this.categoryId,
    required this.kategori,
    required this.nominal,
    required this.tanggal,
    required this.jenis,
    this.catatan = '',
    this.createdAt,
  });

  /// Primary key transaksi.
  final int id;

  /// Pemilik transaksi.
  final int userId;

  /// Relasi ke tabel kategori.
  ///
  /// Dapat `null` bila transaksi dibuat dengan nama kategori bebas yang tidak
  /// cocok dengan kategori mana pun (`_resolve_category` di backend).
  final int? categoryId;

  /// Nama kategori yang tersimpan bersama transaksi.
  ///
  /// Ini salinan teks saat transaksi dibuat; bila kategori di-rename, backend
  /// ikut memperbarui kolom ini.
  final String kategori;

  /// Nominal dalam Rupiah, selalu angka positif.
  ///
  /// Backend memvalidasi `gt=0`. Format "Rp 18.000" hanya untuk tampilan dan
  /// **tidak boleh** dikirim ke API.
  final double nominal;

  /// Tanggal transaksi (tanpa jam).
  final DateTime tanggal;

  /// Jenis transaksi ([TransactionType.income]/[TransactionType.expense]).
  final TransactionType jenis;

  /// Catatan bebas; dipakai sebagai judul/keterangan pada UI.
  final String catatan;

  final DateTime? createdAt;

  /// `true` bila transaksi menambah saldo.
  bool get isIncome => jenis.isIncome;

  /// `true` bila transaksi mengurangi saldo.
  bool get isExpense => jenis.isExpense;

  /// Nominal bertanda: positif untuk pemasukan, negatif untuk pengeluaran.
  ///
  /// Memudahkan penjumlahan net cashflow tanpa `if` berulang di UI.
  double get signedNominal => isIncome ? nominal : -nominal;

  /// Periode bulan transaksi dalam format API (`YYYY-MM`).
  String get periodeBulan => DatePeriod.toApiMonth(tanggal);

  /// Catatan yang sudah dirapikan; string kosong bila tidak ada.
  String get cleanCatatan => catatan.trim();

  /// `true` bila ada catatan untuk ditampilkan.
  bool get hasCatatan => cleanCatatan.isNotEmpty;

  factory Transaction.fromJson(Map<String, dynamic> json) {
    final tanggalRaw = json['tanggal'];
    if (tanggalRaw is! String) {
      throw FormatException(
        'Transaksi tanpa field "tanggal" yang valid.',
        json,
      );
    }
    return Transaction(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num).toInt(),
      categoryId: (json['category_id'] as num?)?.toInt(),
      kategori: (json['kategori'] as String?)?.trim() ?? '',
      nominal: (json['nominal'] as num).toDouble(),
      tanggal: DatePeriod.parseApiDate(tanggalRaw),
      jenis: TransactionType.fromApi((json['jenis'] as String?) ?? ''),
      catatan: (json['catatan'] as String?)?.trim() ?? '',
      createdAt: _parseDateTime(json['created_at']),
    );
  }

  /// Body `POST /api/transactions` (`TransactionCreate`).
  ///
  /// Aturan penting (§4.6):
  /// - `tanggal` dikirim sebagai `YYYY-MM-DD`, bukan ISO lengkap dengan jam.
  /// - `nominal` dikirim sebagai angka JSON, bukan string rupiah.
  /// - `jenis` dikirim sebagai `pemasukan`/`pengeluaran`.
  ///
  /// `category_id` didahulukan backend; bila `null`, backend mencocokkan
  /// [kategori] dengan tabel kategori. Salah satu wajib ada.
  Map<String, dynamic> toCreateJson() {
    return {
      if (categoryId != null) 'category_id': categoryId,
      'kategori': kategori.trim(),
      'nominal': nominal,
      'tanggal': DatePeriod.toApiDate(tanggal),
      'jenis': jenis.apiValue,
      'catatan': catatan.trim(),
    };
  }

  /// Body `PUT /api/transactions/{id}` (`TransactionUpdate`).
  ///
  /// Semua field opsional: hanya yang diberikan yang dikirim, sehingga
  /// perubahan parsial tidak menimpa data lain dengan nilai default.
  Map<String, dynamic> toUpdateJson({
    int? categoryId,
    String? kategori,
    double? nominal,
    DateTime? tanggal,
    TransactionType? jenis,
    String? catatan,
  }) {
    return {
      'category_id': ?categoryId,
      if (kategori != null) 'kategori': kategori.trim(),
      'nominal': ?nominal,
      if (tanggal != null) 'tanggal': DatePeriod.toApiDate(tanggal),
      if (jenis != null) 'jenis': jenis.apiValue,
      if (catatan != null) 'catatan': catatan.trim(),
    };
  }

  /// Salinan dengan sebagian field diganti, dipakai setelah update optimistis.
  Transaction copyWith({
    int? categoryId,
    String? kategori,
    double? nominal,
    DateTime? tanggal,
    TransactionType? jenis,
    String? catatan,
  }) {
    return Transaction(
      id: id,
      userId: userId,
      categoryId: categoryId ?? this.categoryId,
      kategori: kategori ?? this.kategori,
      nominal: nominal ?? this.nominal,
      tanggal: tanggal ?? this.tanggal,
      jenis: jenis ?? this.jenis,
      catatan: catatan ?? this.catatan,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'category_id': categoryId,
    'kategori': kategori,
    'nominal': nominal,
    'tanggal': DatePeriod.toApiDate(tanggal),
    'jenis': jenis.apiValue,
    'catatan': catatan,
    'created_at': createdAt?.toIso8601String(),
  };

  @override
  List<Object?> get props => [
    id,
    userId,
    categoryId,
    kategori,
    nominal,
    tanggal,
    jenis,
    catatan,
    createdAt,
  ];

  @override
  String toString() =>
      'Transaction(id: $id, $kategori, '
      '${jenis.apiValue}, nominal: $nominal, '
      'tanggal: ${DatePeriod.toApiDate(tanggal)})';
}

DateTime? _parseDateTime(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return DateTime.tryParse(value.trim());
}
