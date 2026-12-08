import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Penyimpanan JWT (access token) FinMind pada penyimpanan aman perangkat.
///
/// Backend mengirim token pada field `access_token` dari `POST /api/auth/login`
/// dan seluruh endpoint lain memerlukannya pada header
/// `Authorization: Bearer <token>`.
///
/// Token disimpan di `flutter_secure_storage` (Keychain pada iOS, Encrypted
/// Shared Preferences pada Android) karena bersifat rahasia. Data non-sensitif
/// seperti preferensi tema tidak boleh disimpan di sini.
class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  /// Kunci penyimpanan access token.
  static const String accessTokenKey = 'finmind_access_token';

  /// Kunci penyimpanan tipe token (`token_type`, umumnya `bearer`).
  static const String tokenTypeKey = 'finmind_token_type';

  /// Opsi Android: enkripsi dengan keystore agar aman pada perangkat lama.
  static const AndroidOptions _androidOptions = AndroidOptions(
    encryptedSharedPreferences: true,
  );

  static const IOSOptions _iosOptions = IOSOptions(
    accessibility: KeychainAccessibility.first_unlock,
  );

  final FlutterSecureStorage _storage;

  /// Menyimpan token hasil login.
  ///
  /// [tokenType] diisi dari field `token_type` respons backend. Nilai kosong
  /// atau `null` akan dinormalisasi menjadi `bearer`.
  Future<void> saveToken({
    required String accessToken,
    String tokenType = 'bearer',
  }) async {
    final normalizedToken = accessToken.trim();
    if (normalizedToken.isEmpty) {
      throw ArgumentError.value(
        accessToken,
        'accessToken',
        'Access token tidak boleh kosong',
      );
    }
    await _storage.write(
      key: accessTokenKey,
      value: normalizedToken,
      aOptions: _androidOptions,
      iOptions: _iosOptions,
    );
    await _storage.write(
      key: tokenTypeKey,
      value: tokenType.trim().isEmpty ? 'bearer' : tokenType.trim(),
      aOptions: _androidOptions,
      iOptions: _iosOptions,
    );
  }

  /// Membaca access token. Mengembalikan `null` bila pengguna belum login.
  Future<String?> readToken() async {
    final token = await _storage.read(
      key: accessTokenKey,
      aOptions: _androidOptions,
      iOptions: _iosOptions,
    );
    if (token == null || token.trim().isEmpty) return null;
    return token.trim();
  }

  /// Membaca tipe token; default `bearer` bila tidak tersimpan.
  Future<String> readTokenType() async {
    final value = await _storage.read(
      key: tokenTypeKey,
      aOptions: _androidOptions,
      iOptions: _iosOptions,
    );
    if (value == null || value.trim().isEmpty) return 'bearer';
    return value.trim();
  }

  /// Nilai siap pakai untuk header `Authorization`.
  ///
  /// Mengembalikan `null` bila pengguna belum login.
  Future<String?> readAuthorizationHeader() async {
    final token = await readToken();
    if (token == null) return null;
    final type = await readTokenType();
    return '${_capitalize(type)} $token';
  }

  /// Apakah pengguna sudah memiliki token tersimpan.
  Future<bool> hasToken() async => (await readToken()) != null;

  /// Menghapus token, dipakai saat logout atau ketika server membalas 401.
  Future<void> clearToken() async {
    await _storage.delete(
      key: accessTokenKey,
      aOptions: _androidOptions,
      iOptions: _iosOptions,
    );
    await _storage.delete(
      key: tokenTypeKey,
      aOptions: _androidOptions,
      iOptions: _iosOptions,
    );
  }

  /// `bearer` -> `Bearer` agar sesuai format header HTTP.
  static String _capitalize(String value) {
    if (value.isEmpty) return 'Bearer';
    return value[0].toUpperCase() + value.substring(1).toLowerCase();
  }
}
