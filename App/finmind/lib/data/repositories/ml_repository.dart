import 'package:finmind/core/configs/api_endpoints.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/ml_prediction.dart';

/// Sumber data prediksi FinMind-ML (`app/routers/ml_predictions.py`).
///
/// | Aksi | Endpoint |
/// |---|---|
/// | Jalankan/perbarui prediksi | `POST /api/ml/predict?target_month=YYYY-MM` |
/// | Ambil prediksi tersimpan | `GET /api/ml/predictions/{YYYY-MM}` |
///
/// Keduanya mengembalikan bentuk yang sama ([MlPrediction]) karena backend
/// memakai satu pembangun respons (`_build_ml_response`). Perbedaannya hanya
/// niat: `predict` meminta layanan ML menghitung ulang, sedangkan
/// `fetchPrediction` membaca apa yang sudah tersimpan.
///
/// Perhatikan [MlPrediction.modelStatus]: bila `ok` tidak terpenuhi (mis.
/// riwayat kurang dari 28 hari atau layanan ML mati), angka prediksi **tidak
/// boleh** ditampilkan sebagai proyeksi. Gunakan getter seperti
/// `hasProjection` pada DTO, bukan menebak dari nilai `0`.
class MlRepository {
  MlRepository({required this._apiClient});

  final ApiClient _apiClient;

  /// Meminta backend menjalankan/memperbarui prediksi untuk satu periode.
  ///
  /// [targetMonth] opsional; bila kosong backend memakai bulan berjalan.
  /// Nilai tidak valid tidak dikirim agar tidak ditolak HTTP 400.
  Future<MlPrediction> predict({String? targetMonth}) async {
    final month = targetMonth != null && DatePeriod.isValidMonth(targetMonth)
        ? targetMonth.trim()
        : null;

    final json = await _apiClient.post(
      ApiEndpoints.mlPredict,
      queryParameters: {'target_month': ?month},
    );
    return _parse(json, ApiEndpoints.mlPredict);
  }

  /// Mengambil prediksi tersimpan untuk periode `YYYY-MM`.
  ///
  /// Format bulan divalidasi lebih awal dengan [ArgumentError] karena path
  /// endpoint memuat periode tersebut.
  Future<MlPrediction> fetchPrediction(String periodeBulan) async {
    final month = periodeBulan.trim();
    if (!DatePeriod.isValidMonth(month)) {
      throw ArgumentError.value(
        periodeBulan,
        'periodeBulan',
        'Format periode bulan harus YYYY-MM',
      );
    }
    final path = ApiEndpoints.mlPredictions(month);
    final json = await _apiClient.get(path);
    return _parse(json, path);
  }

  MlPrediction _parse(Map<String, dynamic> json, String path) {
    if (json.isEmpty) {
      throw ApiException(
        'Respons prediksi kosong dari server.',
        type: ApiErrorType.invalidResponse,
        path: path,
      );
    }
    try {
      return MlPrediction.fromJson(json);
    } on Object catch (error) {
      throw ApiException(
        'Respons prediksi tidak sesuai format yang diharapkan.',
        type: ApiErrorType.invalidResponse,
        path: path,
        details: ['$error'],
      );
    }
  }
}
