import 'package:finmind/core/configs/api_endpoints.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/dashboard_summary.dart';

/// Sumber data ringkasan dashboard mahasiswa
/// (`GET /api/dashboard/summary`, lihat `app/routers/dashboard.py`).
///
/// Backend menyusun seluruh angka lewat `build_dashboard_summary`, termasuk
/// `recent_transactions` (maksimal 8) dan `daily_trend`. Karena itu repositori
/// ini sengaja hanya membaca satu endpoint: memecahnya menjadi beberapa
/// request akan menghasilkan angka yang tidak konsisten satu sama lain.
///
/// Endpoint `admin/summary` **tidak** ditangani di sini karena bentuk
/// responsnya berbeda (`AdminDashboardSummaryResponse`) dan belum ada DTO-nya
/// pada Fase 2; lihat catatan di [fetchAdminSummary].
class DashboardRepository {
  DashboardRepository({required this._apiClient});

  final ApiClient _apiClient;

  /// Mengambil ringkasan satu bulan (`YYYY-MM`).
  ///
  /// [targetMonth] yang `null` atau tidak valid tidak dikirim, sehingga
  /// backend memilih bulan berjalan (`get_default_month`). Ini perilaku yang
  /// diinginkan saat aplikasi baru dibuka.
  Future<DashboardSummary> fetchSummary({String? targetMonth}) async {
    final month = targetMonth != null && DatePeriod.isValidMonth(targetMonth)
        ? targetMonth.trim()
        : null;

    final json = await _apiClient.get(
      ApiEndpoints.dashboardSummary,
      queryParameters: {'target_month': ?month},
    );

    if (json.isEmpty) {
      throw const ApiException(
        'Respons ringkasan dashboard kosong dari server.',
        type: ApiErrorType.invalidResponse,
        path: ApiEndpoints.dashboardSummary,
      );
    }

    try {
      return DashboardSummary.fromJson(json);
    } on Object catch (error) {
      throw ApiException(
        'Respons ringkasan dashboard tidak sesuai format yang diharapkan.',
        type: ApiErrorType.invalidResponse,
        path: ApiEndpoints.dashboardSummary,
        details: ['$error'],
      );
    }
  }

  /// Mengambil ringkasan agregat platform untuk admin.
  ///
  /// **Belum tersedia**: bentuk respons `AdminDashboardSummaryResponse`
  /// (mis. `risk_counts`, `student_monitor`) belum dimodelkan. Method ini
  /// disediakan agar pemanggil mendapat kesalahan yang jelas, bukan
  /// `NoSuchMethodError`.
  Future<Never> fetchAdminSummary({String? targetMonth}) {
    throw UnsupportedError(
      'Ringkasan dashboard admin belum dimodelkan pada lapisan data. '
      'Tambahkan DTO AdminDashboardSummary terlebih dahulu.',
    );
  }
}
