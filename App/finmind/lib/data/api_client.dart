import 'package:dio/dio.dart';

import 'package:finmind/core/configs/api_config.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/token_storage.dart';

/// Klien HTTP tunggal untuk seluruh komunikasi dengan backend FinMind.
///
/// Tanggung jawab:
/// 1. Menyediakan `GET`, `POST`, `PUT`, `PATCH`, dan `DELETE` yang sudah
///    mengembalikan `Map`/`List` hasil decode JSON (bukan `Response` mentah).
/// 2. Menyisipkan header `Authorization: Bearer <token>` pada setiap request
///    bila pengguna sudah login.
/// 3. Menyeragamkan seluruh kegagalan menjadi [ApiException] berbahasa
///    Indonesia, dengan pesan diambil dari field `detail` backend.
/// 4. Menangani HTTP 401: menghapus token tersimpan dan memberi tahu
///    [onUnauthorized] supaya lapisan navigasi dapat mengarahkan ke login.
class ApiClient {
  ApiClient({
    Dio? dio,
    TokenStorage? tokenStorage,
    String? baseUrl,
    this.onUnauthorized,
  }) : _tokenStorage = tokenStorage ?? TokenStorage(),
       _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = ApiConfig.normalizeBaseUrl(baseUrl ?? ApiConfig.baseUrl)
      ..connectTimeout = ApiConfig.connectTimeout
      ..receiveTimeout = ApiConfig.receiveTimeout
      ..sendTimeout = ApiConfig.sendTimeout
      ..responseType = ResponseType.json
      ..headers = <String, dynamic>{
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      }
      // Status di bawah 500 tidak dilempar Dio agar pesan `detail` backend
      // dapat diterjemahkan sendiri di [_errorFromResponse].
      ..validateStatus = (int? status) => status != null && status < 500;
  }

  int _sessionRevision = 0;
  int get sessionRevision => _sessionRevision;
  void invalidateSession() {
    _sessionRevision++;
  }

  final Dio _dio;
  final TokenStorage _tokenStorage;

  /// Callback yang dipanggil setelah server membalas 401 dan token dihapus.
  ///
  /// Didaftarkan oleh lapisan navigasi (mis. `AuthCubit`) untuk mengarahkan
  /// pengguna kembali ke halaman login.
  final void Function()? onUnauthorized;

  /// Instance `Dio` di bawah klien ini, dipakai bila butuh opsi lanjutan.
  Dio get dio => _dio;

  /// Penyimpanan token yang dipakai klien ini.
  TokenStorage get tokenStorage => _tokenStorage;

  /// Base URL efektif.
  String get baseUrl => _dio.options.baseUrl;

  /// `GET` yang mengembalikan objek JSON (`Map<String, dynamic>`).
  ///
  /// [path] boleh berupa path relatif (`/api/auth/me`) atau URL absolut.
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool authenticated = true,
    CancelToken? cancelToken,
  }) async {
    final data = await _request<Map<String, dynamic>>(
      method: 'GET',
      path: path,
      queryParameters: queryParameters,
      authenticated: authenticated,
      cancelToken: cancelToken,
    );
    return data ?? const <String, dynamic>{};
  }

  /// `GET` yang mengembalikan daftar JSON (`List<dynamic>`).
  Future<List<dynamic>> getList(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool authenticated = true,
    CancelToken? cancelToken,
  }) async {
    final data = await _request<List<dynamic>>(
      method: 'GET',
      path: path,
      queryParameters: queryParameters,
      authenticated: authenticated,
      cancelToken: cancelToken,
    );
    return data ?? const <dynamic>[];
  }

  /// `POST` yang mengembalikan objek JSON.
  Future<Map<String, dynamic>> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool authenticated = true,
    CancelToken? cancelToken,
  }) async {
    final result = await _request<Map<String, dynamic>>(
      method: 'POST',
      path: path,
      data: data,
      queryParameters: queryParameters,
      authenticated: authenticated,
      cancelToken: cancelToken,
    );
    return result ?? const <String, dynamic>{};
  }

  /// `PUT` yang mengembalikan objek JSON.
  Future<Map<String, dynamic>> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool authenticated = true,
    CancelToken? cancelToken,
  }) async {
    final result = await _request<Map<String, dynamic>>(
      method: 'PUT',
      path: path,
      data: data,
      queryParameters: queryParameters,
      authenticated: authenticated,
      cancelToken: cancelToken,
    );
    return result ?? const <String, dynamic>{};
  }

  /// `PATCH` yang mengembalikan objek JSON.
  Future<Map<String, dynamic>> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool authenticated = true,
    CancelToken? cancelToken,
  }) async {
    final result = await _request<Map<String, dynamic>>(
      method: 'PATCH',
      path: path,
      data: data,
      queryParameters: queryParameters,
      authenticated: authenticated,
      cancelToken: cancelToken,
    );
    return result ?? const <String, dynamic>{};
  }

  /// `DELETE` yang mengembalikan objek JSON.
  ///
  /// Backend FinMind membalas `{ "detail": "..." }` setelah menghapus data,
  /// sehingga hasilnya tetap dibaca sebagai objek. Bila server membalas tanpa
  /// isi (HTTP 204), hasilnya berupa objek kosong.
  Future<Map<String, dynamic>> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool authenticated = true,
    CancelToken? cancelToken,
  }) async {
    final result = await _request<Map<String, dynamic>>(
      method: 'DELETE',
      path: path,
      data: data,
      queryParameters: queryParameters,
      authenticated: authenticated,
      cancelToken: cancelToken,
    );
    return result ?? const <String, dynamic>{};
  }

  /// Inti seluruh request: menempelkan token, memvalidasi status, dan
  /// menerjemahkan kegagalan menjadi [ApiException].
  Future<T?> _request<T>({
    required String method,
    required String path,
    Object? data,
    Map<String, dynamic>? queryParameters,
    required bool authenticated,
    CancelToken? cancelToken,
  }) async {
    final requestRevision = _sessionRevision;
    final headers = <String, dynamic>{};

    if (authenticated) {
      final authorization = await _tokenStorage.readAuthorizationHeader();
      if (authorization != null) {
        headers['Authorization'] = authorization;
      }
    }

    if (requestRevision != _sessionRevision) {
      throw ApiException('Sesi permintaan telah berubah.', path: path);
    }
    try {
      final response = await _dio.request<dynamic>(
        path,
        data: data,
        queryParameters: _cleanQuery(queryParameters),
        options: Options(method: method, headers: headers),
        cancelToken: cancelToken,
      );

      if (requestRevision != _sessionRevision) {
        throw ApiException('Sesi permintaan telah berubah.', path: path);
      }
      final status = response.statusCode ?? 0;
      if (status == 401) {
        if (!authenticated) {
          throw ApiException(
            _extractMessage(response.data) ??
                'Email atau kata sandi tidak valid.',
            type: ApiErrorType.unauthorized,
            statusCode: status,
            path: path,
          );
        }
        invalidateSession();
        await _tokenStorage.clearToken();
        onUnauthorized?.call();
        throw ApiException(
          _extractMessage(response.data) ??
              'Sesi Anda sudah berakhir. Silakan login kembali.',
          type: ApiErrorType.unauthorized,
          statusCode: status,
          path: path,
        );
      }

      if (status < 200 || status >= 300) {
        throw _errorFromResponse(response, path);
      }

      final body = response.data;
      if (body == null || (body is String && body.trim().isEmpty)) {
        return null;
      }
      if (body is T) return body;

      // Kasus umum: JSON sudah ter-decode tetapi tipe generik tidak persis sama.
      if (body is Map) return Map<String, dynamic>.from(body) as T?;
      if (body is List) return List<dynamic>.from(body) as T?;

      throw ApiException(
        'Respons server tidak dikenali.',
        type: ApiErrorType.invalidResponse,
        statusCode: status,
        path: path,
      );
    } on ApiException {
      rethrow;
    } on DioException catch (error) {
      throw _errorFromDio(error, path);
    }
  }

  /// Membuang query parameter bernilai `null` atau string kosong.
  ///
  /// Penting karena `target_month=""` akan ditolak oleh validasi backend
  /// (`pattern ^\d{4}-(0[1-9]|1[0-2])$`).
  Map<String, dynamic>? _cleanQuery(Map<String, dynamic>? query) {
    if (query == null || query.isEmpty) return null;
    final cleaned = <String, dynamic>{};
    query.forEach((key, value) {
      if (value == null) return;
      if (value is String && value.trim().isEmpty) return;
      cleaned[key] = value;
    });
    return cleaned.isEmpty ? null : cleaned;
  }

  /// Menerjemahkan [DioException] menjadi [ApiException].
  ApiException _errorFromDio(DioException error, String path) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return ApiException(
          'Koneksi ke server terlalu lama. Periksa jaringan Anda lalu coba lagi.',
          type: ApiErrorType.timeout,
          path: path,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          'Tidak dapat terhubung ke server FinMind. Pastikan backend berjalan '
          'dan dapat diakses dari perangkat ini ($baseUrl).',
          type: ApiErrorType.network,
          path: path,
        );
      case DioExceptionType.cancel:
        return ApiException(
          'Permintaan dibatalkan.',
          type: ApiErrorType.unknown,
          path: path,
        );
      case DioExceptionType.badCertificate:
        return ApiException(
          'Sertifikat server tidak valid.',
          type: ApiErrorType.network,
          path: path,
        );
      case DioExceptionType.badResponse:
        final response = error.response;
        if (response != null) return _errorFromResponse(response, path);
        return ApiException(
          'Server membalas dengan status yang tidak diharapkan.',
          type: ApiErrorType.server,
          path: path,
        );
      case DioExceptionType.unknown:
        return ApiException(
          'Terjadi kesalahan tak terduga saat menghubungi server.',
          type: ApiErrorType.unknown,
          path: path,
        );
    }
  }

  /// Menerjemahkan respons non-2xx menjadi [ApiException] sesuai status.
  ApiException _errorFromResponse(Response<dynamic> response, String path) {
    final status = response.statusCode ?? 0;
    final body = response.data;
    final message = _extractMessage(body);
    final details = _extractValidationDetails(body);

    if (status == 400 || status == 422) {
      return ApiException(
        message ??
            details.firstOrNull ??
            'Data yang dikirim belum sesuai. Periksa kembali isian Anda.',
        type: ApiErrorType.validation,
        statusCode: status,
        path: path,
        details: details,
      );
    }
    if (status == 401) {
      return ApiException(
        message ?? 'Sesi Anda sudah berakhir. Silakan login kembali.',
        type: ApiErrorType.unauthorized,
        statusCode: status,
        path: path,
      );
    }
    if (status == 403) {
      return ApiException(
        message ?? 'Anda tidak memiliki akses ke data ini.',
        type: ApiErrorType.forbidden,
        statusCode: status,
        path: path,
      );
    }
    if (status == 404) {
      return ApiException(
        message ?? 'Data yang diminta tidak ditemukan.',
        type: ApiErrorType.notFound,
        statusCode: status,
        path: path,
      );
    }
    if (status >= 500) {
      return ApiException(
        message ?? 'Server FinMind sedang bermasalah. Coba beberapa saat lagi.',
        type: ApiErrorType.server,
        statusCode: status,
        path: path,
        details: details,
      );
    }
    return ApiException(
      message ?? 'Permintaan gagal (HTTP $status).',
      type: ApiErrorType.unknown,
      statusCode: status,
      path: path,
      details: details,
    );
  }

  /// Mengambil `detail` dari body kesalahan FastAPI.
  ///
  /// Backend FinMind mengirim `{ "detail": "..." }` untuk `HTTPException`.
  /// Untuk galat validasi Pydantic, `detail` berupa daftar objek
  /// `{ loc, msg, type }` sehingga diambil `msg` pertama.
  String? _extractMessage(dynamic body) {
    final detail = _readDetail(body);
    if (detail is String) {
      final trimmed = detail.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    if (detail is List) return _extractValidationDetails(body).firstOrNull;
    if (detail is Map) {
      final msg = detail['msg'];
      if (msg is String && msg.trim().isNotEmpty) return msg.trim();
    }
    return null;
  }

  /// Mengambil seluruh pesan validasi dari `detail` berbentuk daftar.
  List<String> _extractValidationDetails(dynamic body) {
    final detail = _readDetail(body);
    if (detail is! List) return const [];
    final messages = <String>[];
    for (final item in detail) {
      if (item is Map) {
        final msg = item['msg'];
        if (msg is String && msg.trim().isNotEmpty) {
          final loc = item['loc'];
          final field = loc is List
              ? loc
                    .whereType<String>()
                    .where((part) => part != 'body')
                    .join('.')
              : '';
          messages.add(field.isEmpty ? msg.trim() : '$field: ${msg.trim()}');
        }
      } else if (item is String && item.trim().isNotEmpty) {
        messages.add(item.trim());
      }
    }
    return messages;
  }

  /// Mengambil nilai `detail` dari body. Body non-JSON (mis. HTML halaman
  /// error web) diabaikan agar tidak diteruskan mentah ke pengguna.
  dynamic _readDetail(dynamic body) {
    if (body is Map) return body['detail'];
    return null;
  }
}
