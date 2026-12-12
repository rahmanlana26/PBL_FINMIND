import 'package:finmind/core/configs/api_endpoints.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/spending_pattern.dart';

class SpendingPatternRepository {
  SpendingPatternRepository({required ApiClient apiClient}) : _api = apiClient;
  final ApiClient _api;

  Future<SpendingPattern> fetch(String month) async {
    if (!DatePeriod.isValidMonth(month)) {
      throw ArgumentError.value(month, 'month', 'Gunakan YYYY-MM');
    }
    final json = await _api.get(
      ApiEndpoints.spendingPattern,
      queryParameters: {'target_month': month},
    );
    try {
      final result = SpendingPattern.fromJson(json);
      if (result.month != month) {
        throw const FormatException('Periode respons berbeda.');
      }
      return result;
    } on Object {
      throw ApiException(
        'Respons pola pengeluaran tidak sesuai format.',
        type: ApiErrorType.invalidResponse,
        path: ApiEndpoints.spendingPattern,
      );
    }
  }
}
