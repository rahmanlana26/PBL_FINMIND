import 'package:equatable/equatable.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/user.dart';

/// Respons `POST /api/auth/login`, sesuai `LoginResponse` di
/// `app/schemas/auth.py`.
///
/// ```json
/// {
///   "access_token": "eyJhbGciOi...",
///   "token_type": "bearer",
///   "redirect_url": "/mahasiswa/dashboard",
///   "user": { "id": 1, "nim": "...", "nama": "...", "role": "mahasiswa" }
/// }
/// ```
///
/// **Penting:** [redirectUrl] adalah alamat halaman **web** backend
/// (`dashboard_url_for_role` di `app/security.py` mengembalikan
/// `/mahasiswa/dashboard` atau `/admin/dashboard`). Nilai ini **bukan** route
/// Flutter dan tidak boleh dipakai untuk navigasi. Gunakan [user.role].
class LoginResponse extends Equatable {
  const LoginResponse({
    required this.accessToken,
    required this.tokenType,
    required this.redirectUrl,
    required this.user,
  });

  /// JWT yang harus dikirim sebagai `Authorization: Bearer <token>`.
  final String accessToken;

  /// Skema token, selalu `bearer` pada backend ini.
  final String tokenType;

  /// Path dashboard web backend. **Jangan** dipakai untuk navigasi Flutter.
  final String redirectUrl;

  /// Profil pengguna yang baru login.
  final User user;

  /// Peran pengguna; inilah dasar penentuan halaman awal aplikasi.
  UserRole get role => user.role;

  /// `true` bila pengguna yang login adalah admin.
  bool get isAdmin => user.isAdmin;

  /// Header siap pakai untuk request berikutnya.
  ///
  /// Memakai [tokenType] dari server, tetapi tetap jatuh ke `Bearer` bila
  /// server mengirim nilai kosong (skema HTTP mewajibkan nama skema).
  String get authorizationHeader {
    final scheme = tokenType.trim().isEmpty ? 'bearer' : tokenType.trim();
    final capitalized =
        scheme[0].toUpperCase() + scheme.substring(1).toLowerCase();
    return '$capitalized $accessToken';
  }

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'];
    if (userJson is! Map<String, dynamic>) {
      throw FormatException(
        'Respons login tidak memuat objek "user" yang valid.',
        json,
      );
    }
    final token = (json['access_token'] as String?)?.trim() ?? '';
    if (token.isEmpty) {
      throw const FormatException('Respons login tidak memuat "access_token".');
    }
    return LoginResponse(
      accessToken: token,
      tokenType: (json['token_type'] as String?)?.trim() ?? 'bearer',
      redirectUrl: (json['redirect_url'] as String?)?.trim() ?? '',
      user: User.fromJson(userJson),
    );
  }

  Map<String, dynamic> toJson() => {
    'access_token': accessToken,
    'token_type': tokenType,
    'redirect_url': redirectUrl,
    'user': user.toJson(),
  };

  @override
  List<Object?> get props => [accessToken, tokenType, redirectUrl, user];

  @override
  String toString() =>
      'LoginResponse(user: ${user.nim}, role: ${role.apiValue})';
}

/// Body `POST /api/auth/login` (`LoginRequest`).
///
/// Kredensial login adalah **email**, bukan NIM. Backend membandingkannya tanpa
/// memandang huruf besar/kecil, tetapi klien tetap menormalkannya agar pesan
/// galat dan riwayat isian konsisten.
class LoginRequest {
  const LoginRequest({required this.email, required this.password});

  /// Email login (lihat `User.email`).
  final String email;

  /// Password mentah; jangan pernah dicatat ke log.
  final String password;

  /// Body JSON. `email` dipangkas dan dihuruf-kecilkan karena backend juga
  /// menormalkannya, sehingga spasi tak sengaja tidak menghasilkan 401 yang
  /// membingungkan.
  Map<String, dynamic> toJson() => {
    'email': email.trim().toLowerCase(),
    'password': password,
  };
}
