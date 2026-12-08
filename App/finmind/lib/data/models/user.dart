import 'package:equatable/equatable.dart';

import 'package:finmind/data/models/api_enums.dart';

/// Pengguna FinMind, sesuai `UserOut` di `app/schemas/auth.py`.
///
/// ```json
/// {
///   "id": 1,
///   "nim": "244107020195",
///   "nama": "Arya Ramadhan",
///   "role": "mahasiswa",
///   "created_at": "2024-10-01T08:30:00"
/// }
/// ```
///
/// Nama field sengaja mengikuti API (`nim`, `nama`, `created_at`) agar tidak
/// perlu mapper tambahan; UI boleh memberi label sendiri.
class User extends Equatable {
  const User({
    required this.id,
    required this.nim,
    required this.nama,
    required this.role,
    this.createdAt,
  });

  /// Primary key pengguna.
  final int id;

  /// NIM atau username login.
  final String nim;

  /// Nama lengkap yang ditampilkan.
  final String nama;

  /// Peran mentah dari API. Gunakan [parsedRole] untuk logika navigasi.
  final UserRole role;

  /// Waktu pembuatan akun (opsional di backend).
  final DateTime? createdAt;

  /// `true` bila pengguna berperan admin.
  bool get isAdmin => role.isAdmin;

  /// Inisial nama untuk avatar, mis. `Arya Ramadhan` → `AR`.
  ///
  /// Mengembalikan `'?'` bila nama kosong supaya widget tidak perlu
  /// menangani string kosong.
  String get initials {
    final parts = nama
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: (json['id'] as num).toInt(),
      nim: (json['nim'] as String?)?.trim() ?? '',
      nama: (json['nama'] as String?)?.trim() ?? '',
      role: UserRole.parse(json['role'] as String?),
      createdAt: _parseDateTime(json['created_at']),
    );
  }

  /// Body untuk `POST /api/users` (`UserCreate`), disediakan agar pengiriman
  /// data pengguna baru memakai nama field API yang benar.
  static Map<String, dynamic> toCreateJson({
    required String nim,
    required String password,
    required String nama,
    UserRole role = UserRole.mahasiswa,
  }) {
    return {
      'nim': nim.trim(),
      'password': password,
      'nama': nama.trim(),
      'role': role.apiValue,
    };
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nim': nim,
    'nama': nama,
    'role': role.apiValue,
    'created_at': createdAt?.toIso8601String(),
  };

  @override
  List<Object?> get props => [id, nim, nama, role, createdAt];

  @override
  String toString() => 'User(id: $id, nim: $nim, nama: $nama, role: $role)';
}

/// Mengurai `created_at`/`updated_at` backend.
///
/// Nilai `null`/kosong menjadi `null`, bukan epoch. `DateTime.parse` sudah
/// menangani format ISO-8601 tanpa zona waktu yang dikirim FastAPI.
DateTime? _parseDateTime(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return DateTime.tryParse(value.trim());
}
