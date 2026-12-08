import 'package:equatable/equatable.dart';

import 'package:finmind/data/models/api_enums.dart';

/// Kategori transaksi, sesuai `CategoryOut` di `app/schemas/category.py`.
///
/// ```json
/// {
///   "id": 3,
///   "nama": "Makanan & Minuman",
///   "jenis": "pengeluaran",
///   "ikon": "restaurant",
///   "warna": "#3b82f6",
///   "user_id": 1,
///   "is_default": false,
///   "created_at": "2024-10-01T08:30:00"
/// }
/// ```
///
/// Kategori **default** (dikelola admin) memiliki `user_id: null` dan
/// `is_default: true`, sehingga berlaku untuk semua pengguna.
///
/// [ikon] adalah nama ikon berupa teks (mis. `restaurant`) dan [warna] adalah
/// hex string (mis. `#10b981`). Keduanya sengaja **tidak** diterjemahkan
/// menjadi `IconData`/`Color` di sini: lapisan data tidak boleh bergantung
/// pada Flutter Material. Mapper tersedia di
/// `lib/presentation/helpers/category_visual_mapper.dart`.
///
/// Daftar kategori adalah sumber kebenaran dari
/// `GET /api/categories?jenis=...`; `AppConstants` **bukan** sumber kebenaran
/// dan hanya dipakai sebagai fallback tampilan.
class Category extends Equatable {
  const Category({
    required this.id,
    required this.nama,
    required this.jenis,
    this.ikon = 'tag',
    this.warna = '#10b981',
    this.userId,
    this.isDefault = false,
    this.createdAt,
  });

  /// Primary key kategori.
  final int id;

  /// Nama kategori, mis. `Makanan & Minuman`.
  final String nama;

  /// Jenis kategori ([TransactionType.expense] / [TransactionType.income]).
  ///
  /// Kategori hanya boleh dipakai pada transaksi dengan jenis yang sama;
  /// backend menolak kombinasi lain dengan HTTP 400.
  final TransactionType jenis;

  /// Nama ikon dari backend, mis. `restaurant`, `directions_bus`, `tag`.
  final String ikon;

  /// Warna dalam format hex, mis. `#10b981`.
  final String warna;

  /// Pemilik kategori; `null` berarti kategori default milik semua pengguna.
  final int? userId;

  /// `true` bila kategori disediakan sistem (dikelola admin).
  final bool isDefault;

  final DateTime? createdAt;

  /// `true` bila kategori ini hanya dapat diubah admin.
  bool get isSystemCategory => isDefault || userId == null;

  /// `true` bila kategori termasuk pengeluaran.
  bool get isExpense => jenis == TransactionType.expense;

  /// `true` bila kategori termasuk pemasukan.
  bool get isIncome => jenis == TransactionType.income;

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: (json['id'] as num).toInt(),
      nama: (json['nama'] as String?)?.trim() ?? '',
      jenis: TransactionType.fromApi((json['jenis'] as String?) ?? ''),
      ikon: (json['ikon'] as String?)?.trim() ?? 'tag',
      warna: (json['warna'] as String?)?.trim() ?? '#10b981',
      userId: (json['user_id'] as num?)?.toInt(),
      isDefault: json['is_default'] as bool? ?? false,
      createdAt: _parseDateTime(json['created_at']),
    );
  }

  /// Body `POST /api/categories` (`CategoryCreate`).
  Map<String, dynamic> toCreateJson() => {
    'nama': nama.trim(),
    'jenis': jenis.apiValue,
    'ikon': ikon,
    'warna': warna,
  };

  /// Body `PUT /api/categories/{id}` (`CategoryUpdate`).
  ///
  /// Hanya field yang diisi yang dikirim; `null` berarti "jangan ubah",
  /// sesuai semantik `Optional` di backend.
  Map<String, dynamic> toUpdateJson({
    String? nama,
    TransactionType? jenis,
    String? ikon,
    String? warna,
  }) {
    return {
      if (nama != null) 'nama': nama.trim(),
      if (jenis != null) 'jenis': jenis.apiValue,
      'ikon': ?ikon,
      'warna': ?warna,
    };
  }

  /// Membandingkan dengan `kategori` (nama) dari `TransactionOut`.
  ///
  /// Relasi transaksi ke kategori hanya dijamin lewat `category_id`; field
  /// `kategori` pada transaksi adalah salinan nama saat transaksi dibuat.
  bool matchesName(String value) =>
      nama.trim().toLowerCase() == value.trim().toLowerCase();

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'jenis': jenis.apiValue,
    'ikon': ikon,
    'warna': warna,
    'user_id': userId,
    'is_default': isDefault,
    'created_at': createdAt?.toIso8601String(),
  };

  @override
  List<Object?> get props => [id, nama, jenis, ikon, warna, userId, isDefault];

  @override
  String toString() =>
      'Category(id: $id, nama: $nama, jenis: ${jenis.apiValue})';
}

DateTime? _parseDateTime(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return DateTime.tryParse(value.trim());
}
