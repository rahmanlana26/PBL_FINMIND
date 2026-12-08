/// Jenis kegagalan yang bisa terjadi saat memanggil backend FinMind.
enum ApiErrorType {
  /// Tidak ada koneksi internet atau server tidak dapat dijangkau.
  network,

  /// Waktu tunggu habis sebelum server membalas.
  timeout,

  /// Token tidak ada, kedaluwarsa, atau ditolak server (HTTP 401).
  unauthorized,

  /// Pengguna tidak berhak mengakses sumber daya (HTTP 403).
  forbidden,

  /// Data yang diminta tidak ditemukan (HTTP 404).
  notFound,

  /// Input ditolak oleh validasi backend (HTTP 400/422).
  validation,

  /// Server mengalami kesalahan internal (HTTP 5xx).
  server,

  /// Respons server tidak sesuai kontrak yang diharapkan.
  invalidResponse,

  /// Kegagalan lain yang belum terklasifikasi.
  unknown,
}

/// Kesalahan terstruktur dari lapisan jaringan FinMind.
///
/// Pesan ([message]) sudah berbahasa Indonesia dan layak ditampilkan langsung
/// kepada pengguna, karena backend FinMind mengirim detail kesalahan pada field
/// `detail`.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.type = ApiErrorType.unknown,
    this.statusCode,
    this.path,
    this.details = const [],
  });

  /// Pesan siap tampil untuk pengguna.
  final String message;

  /// Klasifikasi kesalahan.
  final ApiErrorType type;

  /// Kode status HTTP bila respons berasal dari server.
  final int? statusCode;

  /// Path endpoint yang gagal dipanggil.
  final String? path;

  /// Rincian tambahan, mis. pesan validasi per field dari FastAPI.
  final List<String> details;

  /// `true` bila pengguna perlu diminta login ulang.
  bool get requiresReauthentication => type == ApiErrorType.unauthorized;

  /// Membuat [ApiException] dari body kesalahan mentah FastAPI.
  ///
  /// Berguna bagi repository yang memakai `dio` langsung (mis. saat butuh
  /// progres unduhan) dan perlu menerjemahkan `error.response?.data` menjadi
  /// pesan siap tampil. [ApiClient] sudah melakukan ini secara otomatis.
  ///
  /// Mendukung dua bentuk `detail` backend FinMind:
  /// - `{"detail": "Pesan"}` dari `HTTPException`.
  /// - `{"detail": [{"loc": [...], "msg": "Pesan", "type": "..."}]}` dari
  ///   validasi Pydantic.
  factory ApiException.fromDetail(
    dynamic body, {
    int? statusCode,
    String? path,
    String fallbackMessage = 'Terjadi kesalahan saat menghubungi server.',
  }) {
    final parsed = _parseDetail(body);
    final type = _typeFromStatus(statusCode);

    return ApiException(
      parsed.message ?? fallbackMessage,
      type: type,
      statusCode: statusCode,
      path: path,
      details: parsed.details,
    );
  }

  /// Pesan ringkas yang cocok untuk `SnackBar`.
  ///
  /// Menambahkan petunjuk singkat sesuai [type] agar pengguna tahu tindakan
  /// berikutnya, mis. menyalakan jaringan atau login ulang.
  String get userFacingMessage {
    return switch (type) {
      ApiErrorType.network => '$message\nPeriksa koneksi internet Anda.',
      ApiErrorType.timeout => '$message\nServer tidak merespons tepat waktu.',
      ApiErrorType.unauthorized =>
        'Sesi Anda sudah berakhir. Silakan login kembali.',
      _ => message,
    };
  }

  /// Membuat salinan dengan pesan yang diganti.
  ApiException copyWith({String? message, List<String>? details}) {
    return ApiException(
      message ?? this.message,
      type: type,
      statusCode: statusCode,
      path: path,
      details: details ?? this.details,
    );
  }

  @override
  String toString() {
    final buffer = StringBuffer('ApiException(${type.name}');
    if (statusCode != null) buffer.write(', $statusCode');
    if (path != null) buffer.write(', $path');
    buffer.write('): $message');
    if (details.isNotEmpty) buffer.write(' | ${details.join('; ')}');
    return buffer.toString();
  }

  static ApiErrorType _typeFromStatus(int? statusCode) {
    if (statusCode == null) return ApiErrorType.unknown;
    if (statusCode == 400 || statusCode == 422) return ApiErrorType.validation;
    if (statusCode == 401) return ApiErrorType.unauthorized;
    if (statusCode == 403) return ApiErrorType.forbidden;
    if (statusCode == 404) return ApiErrorType.notFound;
    if (statusCode >= 500) return ApiErrorType.server;
    return ApiErrorType.unknown;
  }

  static ({String? message, List<String> details}) _parseDetail(dynamic body) {
    if (body is! Map) return (message: null, details: const []);
    final detail = body['detail'];

    if (detail is String) {
      final trimmed = detail.trim();
      return (
        message: trimmed.isEmpty ? null : trimmed,
        details: const <String>[],
      );
    }

    if (detail is! List) return (message: null, details: const <String>[]);

    final messages = <String>[];
    for (final item in detail) {
      if (item is Map) {
        final msg = item['msg'];
        if (msg is String && msg.trim().isNotEmpty) {
          final loc = item['loc'];
          final field = loc is List
              ? loc.whereType<String>().where((p) => p != 'body').join('.')
              : '';
          messages.add(field.isEmpty ? msg.trim() : '$field: ${msg.trim()}');
        }
      } else if (item is String && item.trim().isNotEmpty) {
        messages.add(item.trim());
      }
    }

    return (
      message: messages.isEmpty ? null : messages.first,
      details: messages,
    );
  }
}
