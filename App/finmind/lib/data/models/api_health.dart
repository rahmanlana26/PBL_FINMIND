/// Status backend dari `GET /api/health`.
///
/// Respons backend (`app/main.py`):
/// ```json
/// { "status": "ok", "app": "FinMind", "env": "development" }
/// ```
class ApiHealth {
  const ApiHealth({required this.status, required this.app, required this.env});

  /// `status` mentah dari server, umumnya `ok`.
  final String status;

  /// Nama aplikasi backend (`settings.APP_NAME`).
  final String app;

  /// Lingkungan backend (`settings.APP_ENV`), mis. `development`.
  final String env;

  /// `true` bila server menyatakan dirinya sehat.
  bool get isHealthy => status.toLowerCase() == 'ok';

  factory ApiHealth.fromJson(Map<String, dynamic> json) {
    return ApiHealth(
      status: (json['status'] as String?)?.trim() ?? '',
      app: (json['app'] as String?)?.trim() ?? '',
      env: (json['env'] as String?)?.trim() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'status': status, 'app': app, 'env': env};

  @override
  String toString() => 'ApiHealth(status: $status, app: $app, env: $env)';
}
