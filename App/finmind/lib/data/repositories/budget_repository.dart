import 'package:finmind/core/configs/api_endpoints.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/budget_prediction.dart';

/// Sumber data anggaran & prediksi tersimpan
/// (`app/routers/budgets.py`).
///
/// | Aksi | Endpoint |
/// |---|---|
/// | Daftar seluruh periode | `GET /api/budgets` → `List<BudgetPrediction>` |
/// | Satu periode | `GET /api/budgets/{YYYY-MM}` |
/// | Simpan (upsert) | `POST /api/budgets` → HTTP 200 |
/// | Ubah anggaran | `PUT /api/budgets/{YYYY-MM}` |
///
/// Backend **menyinkronkan** baris anggaran setiap kali dibaca
/// (`sync_budget_and_prediction`), sehingga `GET` sudah mengembalikan data
/// terbaru dan tidak pernah 404 untuk bulan yang belum punya anggaran.
class BudgetRepository {
  BudgetRepository({required this._apiClient});

  final ApiClient _apiClient;

  /// Mengambil riwayat anggaran, terbaru lebih dulu (urut backend).
  Future<List<BudgetPrediction>> fetchAll() async {
    final raw = await _apiClient.getList(ApiEndpoints.budgets);
    final result = <BudgetPrediction>[];
    for (final item in raw) {
      if (item is Map) {
        result.add(
          _parseOne(Map<String, dynamic>.from(item), ApiEndpoints.budgets),
        );
      }
    }
    return result;
  }

  /// Mengambil anggaran satu periode `YYYY-MM`.
  ///
  /// [periodeBulan] wajib berformat `YYYY-MM`; nilai tidak valid ditolak lebih
  /// awal dengan [ArgumentError] karena backend akan membalas HTTP 400 dan
  /// kesalahannya ada pada pemanggil, bukan pada server.
  Future<BudgetPrediction> fetchByMonth(String periodeBulan) async {
    final month = _requireMonth(periodeBulan);
    final path = ApiEndpoints.budget(month);
    final json = await _apiClient.get(path);
    return _parseOne(json, path);
  }

  /// Menyimpan anggaran bulanan untuk [periodeBulan] (membuat bila belum ada).
  ///
  /// Memakai [BudgetPrediction.upsertJson] sehingga `monthly_budget` dikirim
  /// sebagai angka, bukan string rupiah.
  Future<BudgetPrediction> upsert({
    required String periodeBulan,
    required double monthlyBudget,
  }) async {
    final month = _requireMonth(periodeBulan);
    final json = await _apiClient.post(
      ApiEndpoints.budgets,
      data: BudgetPrediction.upsertJson(
        periodeBulan: month,
        monthlyBudget: monthlyBudget,
      ),
    );
    return _parseOne(json, ApiEndpoints.budgets);
  }

  /// Mengubah nominal anggaran pada periode yang sudah ada.
  Future<BudgetPrediction> updateMonthlyBudget(
    String periodeBulan, {
    required double monthlyBudget,
  }) async {
    final month = _requireMonth(periodeBulan);
    final path = ApiEndpoints.budget(month);
    final json = await _apiClient.put(
      path,
      data: BudgetPrediction.updateJson(monthlyBudget: monthlyBudget),
    );
    return _parseOne(json, path);
  }

  /// Memvalidasi format bulan sebelum request dikirim.
  String _requireMonth(String periodeBulan) {
    final month = periodeBulan.trim();
    if (!DatePeriod.isValidMonth(month)) {
      throw ArgumentError.value(
        periodeBulan,
        'periodeBulan',
        'Format periode bulan harus YYYY-MM',
      );
    }
    return month;
  }

  BudgetPrediction _parseOne(Map<String, dynamic> json, String path) {
    if (json.isEmpty) {
      throw ApiException(
        'Respons anggaran kosong dari server.',
        type: ApiErrorType.invalidResponse,
        path: path,
      );
    }
    try {
      return BudgetPrediction.fromJson(json);
    } on Object catch (error) {
      throw ApiException(
        'Respons anggaran tidak sesuai format yang diharapkan.',
        type: ApiErrorType.invalidResponse,
        path: path,
        details: ['$error'],
      );
    }
  }
}
