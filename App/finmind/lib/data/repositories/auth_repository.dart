import 'package:finmind/core/configs/api_endpoints.dart';
import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/login_response.dart';
import 'package:finmind/data/models/user.dart';
import 'package:finmind/data/token_storage.dart';

/// Sumber data autentikasi FinMind.
///
/// Menghubungkan [ApiClient] dengan DTO [LoginRequest], [LoginResponse], dan
/// [User] untuk endpoint pada `app/routers/auth.py`:
///
/// | Aksi | Endpoint | Body/Respons |
/// |---|---|---|
/// | Login | `POST /api/auth/login` | [LoginRequest] → [LoginResponse] |
/// | Profil | `GET /api/auth/me` | → [User] |
/// | Logout | `POST /api/auth/logout` | → `{ "message": ... }` |
///
/// Repositori ini **tidak** menyimpan state UI. Ia hanya memastikan token
/// tersimpan/dihapus di [TokenStorage], sehingga lapisan berikutnya (cubit)
/// tinggal membaca hasilnya.
class AuthRepository {
  AuthRepository({required ApiClient apiClient, TokenStorage? tokenStorage})
    : _apiClient = apiClient,
      _tokenStorage = tokenStorage ?? apiClient.tokenStorage;

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  /// Membuat akun mahasiswa; setelah berhasil pengguna masuk lewat login.
  Future<User> register({
    required String nama,
    required String email,
    required String password,
    String? nim,
  }) async {
    final json = await _apiClient.post(
      ApiEndpoints.register,
      authenticated: false,
      data: {
        'nama': nama.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
        if (nim != null && nim.trim().isNotEmpty) 'nim': nim.trim(),
      },
    );
    return _parseUser(json);
  }

  /// Login memakai email dan password.
  ///
  /// Bila berhasil, token langsung disimpan ke [TokenStorage] sehingga request
  /// berikutnya otomatis membawa header `Authorization`. Bila gagal, token
  /// lama tidak diubah dan [ApiException] dilempar ulang agar UI dapat
  /// menampilkan pesan `detail` dari backend (mis. "Email atau password tidak
  /// valid.").
  Future<LoginResponse> login({
    required String email,
    required String password,
  }) async {
    final json = await _apiClient.post(
      ApiEndpoints.login,
      data: LoginRequest(email: email, password: password).toJson(),
      // Endpoint login tidak memerlukan token; mengirim token lama yang
      // kedaluwarsa tidak berguna dan hanya menambah header.
      authenticated: false,
    );

    final response = _parseLoginResponse(json);
    _apiClient.invalidateSession();
    await _tokenStorage.saveToken(
      accessToken: response.accessToken,
      tokenType: response.tokenType,
    );
    return response;
  }

  /// Mengambil profil pengguna aktif (`GET /api/auth/me`).
  ///
  /// Dipakai untuk memulihkan sesi saat aplikasi dibuka kembali: bila token
  /// masih berlaku, hasilnya [User]; bila server membalas 401, [ApiClient]
  /// sudah menghapus token dan melempar [ApiException] bertipe
  /// [ApiErrorType.unauthorized].
  Future<User> me() async {
    final json = await _apiClient.get(ApiEndpoints.me);
    return _parseUser(json);
  }

  /// Logout: menghapus token lokal, lalu memberi tahu server.
  ///
  /// Backend hanya menghapus cookie sehingga token JWT tetap valid sampai
  /// kedaluwarsa; karena itu token **lokal** wajib dibersihkan lebih dulu dan
  /// kegagalan jaringan saat memanggil server tidak boleh membuat pengguna
  /// tetap dalam keadaan login. Karena alasan tersebut, galat dari server
  /// diabaikan dan hanya [ApiErrorType.unauthorized] yang dianggap wajar
  /// (token memang sudah tidak berlaku).
  Future<void> logout() async {
    _apiClient.invalidateSession();
    final revision = _apiClient.sessionRevision;
    try {
      await _apiClient.post(ApiEndpoints.logout);
    } on ApiException catch (error) {
      if (error.type != ApiErrorType.unauthorized &&
          error.type != ApiErrorType.network &&
          error.type != ApiErrorType.timeout) {
        rethrow;
      }
      // Diabaikan: tujuan utama logout adalah keluar dari perangkat ini.
    } finally {
      if (revision == _apiClient.sessionRevision) {
        await _tokenStorage.clearToken();
      }
    }
  }

  /// Apakah pengguna memiliki token tersimpan (sesi lokal ada).
  Future<bool> hasSession() => _tokenStorage.hasToken();

  /// Membaca token mentah, mis. untuk kebutuhan diagnostik.
  Future<String?> readToken() => _tokenStorage.readToken();

  /// `POST /api/auth/login` membalas [LoginResponse]; bentuk yang tidak sesuai
  /// kontrak diterjemahkan menjadi [ApiErrorType.invalidResponse] agar UI tidak
  /// menerima `FormatException` mentah.
  LoginResponse _parseLoginResponse(Map<String, dynamic> json) {
    if (json.isEmpty) {
      throw const ApiException(
        'Respons login kosong dari server.',
        type: ApiErrorType.invalidResponse,
        path: ApiEndpoints.login,
      );
    }
    try {
      return LoginResponse.fromJson(json);
    } on FormatException catch (error) {
      throw ApiException(
        error.message.isEmpty
            ? 'Respons login tidak sesuai format yang diharapkan.'
            : error.message,
        type: ApiErrorType.invalidResponse,
        path: ApiEndpoints.login,
      );
    }
  }

  User _parseUser(Map<String, dynamic> json) {
    if (json.isEmpty) {
      throw const ApiException(
        'Respons profil pengguna kosong dari server.',
        type: ApiErrorType.invalidResponse,
        path: ApiEndpoints.me,
      );
    }
    try {
      return User.fromJson(json);
    } on Object catch (error) {
      throw ApiException(
        'Respons profil pengguna tidak sesuai format yang diharapkan.',
        type: ApiErrorType.invalidResponse,
        path: ApiEndpoints.me,
        details: ['$error'],
      );
    }
  }
}
