/// Typed consumer of GET /api/analysis/spending-pattern.
/// Monetary values are full Rupiah; countShare and amountShare are percentages.
class SpendingPattern {
  SpendingPattern.fromJson(Map<String, dynamic> json)
    : month = json['target_month'] as String,
      method = json['method'] as String,
      total = _number(_object(json['summary']), 'total_expense'),
      count = _number(_object(json['summary']), 'transaction_count').toInt(),
      average = _number(_object(json['summary']), 'avg_per_transaction'),
      sufficient = json['sample_size_sufficient'] as bool,
      hasHistory = json['has_any_transaction'] == true,
      buckets = _list(json['amount_buckets'])
          .map(SpendingBucket.fromJson)
          .toList(growable: false),
      weekdays = _list(json['per_weekday'])
          .map(SpendingDay.fromJson)
          .toList(growable: false),
      indicators = _list(json['indicators'])
          .map(SpendingIndicator.fromJson)
          .toList(growable: false),
      outliers = _list(json['outliers'])
          .map(SpendingOutlier.fromJson)
          .toList(growable: false),
      topCategory = json['top_category'] == null
          ? null
          : _object(json['top_category'])['kategori'] as String,
      comparisonLabel =
          _object(json['momentum'])['comparison_label'] as String? ?? '',
      previousMonth = _object(json['momentum'])['previous_month'] as String,
      previousTotal = _number(_object(json['momentum']), 'previous_total'),
      changePercent = (_object(json['momentum'])['change_percent'] as num?)
          ?.toDouble(),
      outliersNote = json['outliers_note'] as String? {
    if (method != 'rule_based_descriptive_statistics') {
      throw const FormatException('Metode analisis tidak didukung.');
    }
  }

  final String month, method, previousMonth, comparisonLabel;
  final double total, average, previousTotal;
  final int count;
  final bool sufficient, hasHistory;
  final String? topCategory, outliersNote;
  final double? changePercent;
  final List<SpendingBucket> buckets;
  final List<SpendingDay> weekdays;
  final List<SpendingIndicator> indicators;
  final List<SpendingOutlier> outliers;
}

class SpendingBucket {
  SpendingBucket.fromJson(Map<String, dynamic> json)
    : key = json['key'] as String,
      label = json['label'] as String,
      min = _number(json, 'min_nominal'),
      max = (json['max_nominal'] as num?)?.toDouble(),
      count = _number(json, 'count').toInt(),
      total = _number(json, 'total'),
      countShare = _number(json, 'share_percent'),
      amountShare = _number(json, 'total_share_percent'),
      average = _number(json, 'avg_nominal'),
      frequency = _number(json, 'frequency_per_week'),
      categories = (json['sample_kategori'] as List).cast<String>();
  final String key, label;
  final double min, total, countShare, amountShare, average, frequency;
  final double? max;
  final int count;
  final List<String> categories;
}

class SpendingDay {
  SpendingDay.fromJson(Map<String, dynamic> json)
    : label = json['label'] as String,
      total = _number(json, 'total'),
      count = _number(json, 'count').toInt();
  final String label;
  final double total;
  final int count;
}

class SpendingIndicator {
  SpendingIndicator.fromJson(Map<String, dynamic> json)
    : code = json['code'] as String,
      severity = json['severity'] as String,
      title = json['title'] as String,
      description = json['description'] as String;
  final String code, severity, title, description;
}

class SpendingOutlier {
  SpendingOutlier.fromJson(Map<String, dynamic> json)
    : id = _number(json, 'transaction_id').toInt(),
      date = json['tanggal'] as String,
      category = json['kategori'] as String,
      amount = _number(json, 'nominal');
  final int id;
  final String date, category;
  final double amount;
}

Map<String, dynamic> _object(dynamic value) =>
    Map<String, dynamic>.from(value as Map);
List<Map<String, dynamic>> _list(dynamic value) =>
    (value as List).map(_object).toList(growable: false);
double _number(Map<String, dynamic> json, String key) {
  final result = (json[key] as num).toDouble();
  if (!result.isFinite) throw FormatException('Nilai $key tidak valid.');
  return result;
}
