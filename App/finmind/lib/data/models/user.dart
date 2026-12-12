import 'package:equatable/equatable.dart';

import 'package:finmind/data/models/api_enums.dart';

/// Pengguna FinMind, sesuai `UserOut` di `app/schemas/auth.py`.
///
/// ```json
/// {
///   "id": 1,
///   "nim": "244107020195",
///   "email": "arya.ramadhan@finmind.app",
///   "nama": "Arya Ramadhan",
///   "role": "mahasiswa",
///   "created_at": "2024-10-01T08:30:00"
/// }
/// ```
///
/// Nama field sengaja mengikuti API (`nim`, `email`, `nama`, `created_at`) agar
/// tidak perlu mapper tambahan; UI boleh memberi label sendiri.
///
/// **Kredensial login adalah [email].** [nim] hanya identitas akademik dan boleh
/// kosong untuk akun yang tidak memilikinya (mis. admin).
class User extends Equatable {
  const User({
    required this.id,
    required this.email,
    required this.nama,
    required this.role,
    this.nim,
    this.createdAt,
  });

  /// Primary key pengguna.
  final int id;

  /// NIM akademik; `null` bila akun tidak memiliki NIM.
  final String? nim;

  /// Email login yang dipakai pengguna untuk masuk.
  final String email;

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
      nim: _emptyToNull(json['nim']),
      email: (json['email'] as String?)?.trim() ?? '',
      nama: (json['nama'] as String?)?.trim() ?? '',
      role: UserRole.parse(json['role'] as String?),
      createdAt: _parseDateTime(json['created_at']),
    );
  }

  /// Body untuk `POST /api/dashboard/admin/users` (`UserCreate`).
  ///
  /// `email` adalah kredensial login sehingga wajib; `nim` hanya identitas
  /// akademik dan boleh dikosongkan.
  static Map<String, dynamic> toCreateJson({
    required String email,
    required String password,
    required String nama,
    UserRole role = UserRole.mahasiswa,
    String? nim,
  }) {
    final cleanNim = nim?.trim() ?? '';
    return {
      'email': email.trim().toLowerCase(),
      'password': password,
      'nama': nama.trim(),
      'role': role.apiValue,
      if (cleanNim.isNotEmpty) 'nim': cleanNim,
    };
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nim': nim,
    'email': email,
    'nama': nama,
    'role': role.apiValue,
    'created_at': createdAt?.toIso8601String(),
  };

  @override
  List<Object?> get props => [id, nim, email, nama, role, createdAt];

  @override
  String toString() =>
      'User(id: $id, email: $email, nama: $nama, role: $role)';
}

/// `null`/string kosong menjadi `null`, selain itu dipangkas.
///
/// Dipakai untuk kolom opsional seperti `nim` agar UI tidak perlu membedakan
/// "tidak ada" dari "string kosong".
String? _emptyToNull(Object? value) {
  if (value is! String) return null;
  final clean = value.trim();
  return clean.isEmpty ? null : clean;
}

/// Mengurai `created_at`/`updated_at` backend.
///
/// Nilai `null`/kosong menjadi `null`, bukan epoch. `DateTime.parse` sudah
/// menangani format ISO-8601 tanpa zona waktu yang dikirim FastAPI.
DateTime? _parseDateTime(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return DateTime.tryParse(value.trim());
}
