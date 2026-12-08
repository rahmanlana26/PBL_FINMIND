import 'package:flutter/foundation.dart';

/// Konfigurasi koneksi aplikasi FinMind ke backend FastAPI (`finmind-BE`).
///
/// Semua endpoint backend berada di bawah prefiks `/api` dan memerlukan header
/// `Authorization: Bearer <access_token>`, kecuali `POST /api/auth/login`.
///
/// Cara memilih alamat server:
/// 1. Jalankan aplikasi dengan `--dart-define=API_BASE_URL=http://192.168.1.10:8000`
///    bila ingin menunjuk server tertentu (mis. backend yang sudah di-deploy).
/// 2. Tanpa `--dart-define`, alamat ditentukan otomatis berdasarkan platform
///    (lihat [defaultBaseUrl]).
class ApiConfig {
  ApiConfig._();

  /// Nama kunci `--dart-define` untuk menimpa base URL.
  static const String baseUrlEnvironmentKey = 'API_BASE_URL';

  /// Nilai `--dart-define=API_BASE_URL=...` bila ada.
  static const String _baseUrlOverride = String.fromEnvironment(
    baseUrlEnvironmentKey,
  );

  /// Port default backend FastAPI (`PORT` pada `.env` backend).
  static const int backendPort = 8000;

  /// Prefiks seluruh endpoint REST backend.
  static const String apiPrefix = '/api';

  /// Batas waktu koneksi ke backend (detik).
  ///
  /// Dibuat sedikit longgar agar emulator Android yang masih "cold start"
  /// tidak langsung gagal.
  static const Duration connectTimeout = Duration(seconds: 10);

  /// Batas waktu menunggu respons (detik).
  ///
  /// `POST /api/budgets` dan `POST /api/ml/predict` meneruskan permintaan ke
  /// layanan FinMind-ML (timeout baca default 5 detik), sehingga nilai ini
  /// harus lebih besar daripada total waktu ML agar tidak memutus request.
  static const Duration receiveTimeout = Duration(seconds: 30);

  /// Batas waktu mengirim data (detik).
  static const Duration sendTimeout = Duration(seconds: 30);

  /// Alamat backend sesuai platform tempat aplikasi dijalankan.
  ///
  /// - Android emulator: `10.0.2.2` adalah alias host dari dalam emulator,
  ///   karena `127.0.0.1` di dalam emulator menunjuk emulator itu sendiri.
  /// - iOS simulator, desktop, dan web: backend berjalan di mesin yang sama,
  ///   sehingga `127.0.0.1` dapat dipakai langsung.
  /// - Perangkat fisik (Android/iOS): `127.0.0.1` TIDAK dapat dipakai. Jalankan
  ///   dengan `--dart-define=API_BASE_URL=http://<IP-LAN-komputer>:8000`.
  static String get defaultBaseUrl {
    if (_baseUrlOverride.isNotEmpty) {
      return normalizeBaseUrl(_baseUrlOverride);
    }
    if (kIsWeb) {
      return 'http://127.0.0.1:$backendPort';
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'http://10.0.2.2:$backendPort',
      _ => 'http://127.0.0.1:$backendPort',
    };
  }

  /// Base URL yang dipakai seluruh request (sudah dinormalisasi).
  static String get baseUrl => defaultBaseUrl;

  /// Apakah alamat diambil dari `--dart-define` (bukan hasil deteksi platform).
  static bool get isOverridden => _baseUrlOverride.isNotEmpty;

  /// Menyeragamkan base URL: tanpa spasi, tanpa garis miring di akhir, dan
  /// tanpa sufiks `/api` ganda.
  ///
  /// Contoh: `" http://host:8000/api/ "` -> `"http://host:8000"`.
  static String normalizeBaseUrl(String raw) {
    var value = raw.trim();
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    if (value.toLowerCase().endsWith(apiPrefix)) {
      value = value.substring(0, value.length - apiPrefix.length);
    }
    return value;
  }

  /// Menyusun URL lengkap untuk sebuah path endpoint.
  ///
  /// [path] boleh diawali `/` atau tidak, dan boleh sudah memuat prefiks
  /// `/api`. Contoh:
  /// - `endpoint('/auth/login')` -> `http://host:8000/api/auth/login`
  /// - `endpoint('/api/auth/login')` -> `http://host:8000/api/auth/login`
  static String endpoint(String path) {
    var normalized = path.trim();
    if (!normalized.startsWith('/')) {
      normalized = '/$normalized';
    }
    if (!normalized.startsWith('$apiPrefix/') && normalized != apiPrefix) {
      normalized = '$apiPrefix$normalized';
    }
    return '$baseUrl$normalized';
  }
}
