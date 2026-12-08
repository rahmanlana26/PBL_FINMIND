import 'package:finmind/core/configs/api_config.dart';
import 'package:finmind/core/configs/api_endpoints.dart';
import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_health.dart';
import 'package:finmind/data/token_storage.dart';

/// Hasil uji koneksi ke backend FinMind.
class ConnectionCheckResult {
  const ConnectionCheckResult({
    required this.isConnected,
    required this.baseUrl,
    this.health,
    this.error,
    this.latency,
  });

  /// `true` bila `/api/health` berhasil dibaca dan berstatus sehat.
  final bool isConnected;

  /// Base URL yang diuji, ditampilkan agar mudah didiagnosis.
  final String baseUrl;

  /// Data kesehatan backend bila berhasil.
  final ApiHealth? health;

  /// Kesalahan bila gagal, sudah berbahasa Indonesia.
  final ApiException? error;

  /// Lama waktu request.
  final Duration? latency;

  /// Ringkasan satu baris untuk log maupun UI.
  String get summary {
    if (isConnected) {
      return 'Terhubung ke ${health?.app ?? 'backend'} '
          '(${health?.env ?? '-'}) di $baseUrl'
          '${latency == null ? '' : ' - ${latency!.inMilliseconds} ms'}';
    }
    return 'Gagal terhubung ke $baseUrl: ${error?.message ?? 'alasan tidak diketahui'}';
  }

  @override
  String toString() => summary;
}

/// Pengujian koneksi manual untuk memastikan Fase 1 berfungsi pada perangkat
/// target, sesuai kriteria selesai: aplikasi menjangkau `/api/health`, respons
/// JSON terbaca, dan endpoint terproteksi menerima header `Bearer`.
///
/// Pemakaian sementara saat pengembangan:
/// ```dart
/// final result = await BackendConnectionChecker().check();
/// debugPrint(result.summary);
/// final probe = await BackendConnectionChecker().checkAuthenticatedEndpoint();
/// debugPrint(probe.summary);
/// ```
///
/// Hasilnya juga dapat ditampilkan pada layar debug agar tidak perlu membaca
/// log perangkat.
class BackendConnectionChecker {
  BackendConnectionChecker({ApiClient? apiClient, TokenStorage? tokenStorage})
    : _apiClient =
          apiClient ?? ApiClient(tokenStorage: tokenStorage ?? TokenStorage()),
      _tokenStorage = tokenStorage ?? apiClient?.tokenStorage ?? TokenStorage();

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  /// Memanggil `GET /api/health` (tanpa token).
  Future<ConnectionCheckResult> check() async {
    final stopwatch = Stopwatch()..start();
    try {
      final json = await _apiClient.get(
        ApiEndpoints.health,
        authenticated: false,
      );
      stopwatch.stop();
      return ConnectionCheckResult(
        isConnected: true,
        baseUrl: _apiClient.baseUrl,
        health: ApiHealth.fromJson(json),
        latency: stopwatch.elapsed,
      );
    } on ApiException catch (error) {
      stopwatch.stop();
      return ConnectionCheckResult(
        isConnected: false,
        baseUrl: _apiClient.baseUrl,
        error: error,
        latency: stopwatch.elapsed,
      );
    }
  }

  /// Memanggil `GET /api/auth/me` untuk membuktikan header `Authorization`
  /// benar-benar terkirim.
  ///
  /// Wajib dipanggil setelah login. Bila token belum ada, hasilnya
  /// `isConnected: false` dengan [ApiErrorType.unauthorized] dan pesan yang
  /// menjelaskan bahwa pengguna harus login lebih dulu.
  Future<ConnectionCheckResult> checkAuthenticatedEndpoint() async {
    if (!await _tokenStorage.hasToken()) {
      return ConnectionCheckResult(
        isConnected: false,
        baseUrl: _apiClient.baseUrl,
        error: const ApiException(
          'Belum ada token tersimpan. Login dahulu sebelum menguji endpoint terproteksi.',
          type: ApiErrorType.unauthorized,
          path: ApiEndpoints.me,
        ),
      );
    }

    final stopwatch = Stopwatch()..start();
    try {
      await _apiClient.get(ApiEndpoints.me);
      stopwatch.stop();
      return ConnectionCheckResult(
        isConnected: true,
        baseUrl: _apiClient.baseUrl,
        health: const ApiHealth(
          status: 'ok',
          app: 'Bearer token diterima /api/auth/me',
          env: 'authenticated',
        ),
        latency: stopwatch.elapsed,
      );
    } on ApiException catch (error) {
      stopwatch.stop();
      return ConnectionCheckResult(
        isConnected: false,
        baseUrl: _apiClient.baseUrl,
        error: error,
        latency: stopwatch.elapsed,
      );
    }
  }

  /// Ringkasan base URL efektif, dipakai pada layar debug.
  static String describeConfig() {
    final source = ApiConfig.isOverridden ? 'dart-define' : 'deteksi platform';
    return 'Base URL: ${ApiConfig.baseUrl} (sumber: $source)';
  }
}
