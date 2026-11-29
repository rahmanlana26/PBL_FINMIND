import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

bool _isIndonesianLocaleInitialized = false;

/// Menginisialisasi data lokal tanggal Indonesia (`id_ID`) untuk package `intl`.
Future<void> initializeIndonesianFormatting() async {
  if (_isIndonesianLocaleInitialized) return;
  await initializeDateFormatting('id_ID', null);
  _isIndonesianLocaleInitialized = true;
}

/// Memformat angka menjadi string mata uang Rupiah Indonesia.
///
/// Contoh:
/// - `formatRupiah(2450000)` -> `Rp 2.450.000`
/// - `formatRupiah(35000)` -> `Rp 35.000`
/// - `formatRupiah(3800000, showPlusSign: true)` -> `+Rp 3.800.000`
/// - `formatRupiah(-50000)` -> `-Rp 50.000`
String formatRupiah(
  num amount, {
  bool withPrefix = true,
  bool showPlusSign = false,
  bool showMinusSign = true,
}) {
  final rounded = amount.round();
  final isNegative = rounded < 0;
  final absValue = rounded.abs();

  final formattedDigits = NumberFormat.decimalPattern('id_ID').format(absValue);
  final prefix = withPrefix ? 'Rp ' : '';

  if (isNegative && showMinusSign) {
    return '-$prefix$formattedDigits';
  }
  if (!isNegative && rounded > 0 && showPlusSign) {
    return '+$prefix$formattedDigits';
  }
  return '$prefix$formattedDigits';
}

/// Memformat [DateTime] ke format tanggal bahasa Indonesia menggunakan `intl` (`id_ID`).
///
/// Contoh:
/// - `formatTanggal(date)` -> `24 Okt 2024`
/// - `formatTanggal(date, pattern: 'd MMMM yyyy')` -> `23 Oktober 2024`
String formatTanggal(
  DateTime date, {
  String pattern = 'd MMM yyyy',
  bool prefixToday = false,
}) {
  String formatted;
  try {
    formatted = DateFormat(pattern, 'id_ID').format(date);
  } catch (_) {
    // Fallback aman apabila locale intl belum selesai diinisialisasi di unit test.
    formatted = _fallbackIndonesianDate(date, longMonth: pattern.contains('MMMM'));
  }

  if (prefixToday) {
    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    if (isToday) {
      return 'Hari Ini, $formatted';
    }
  }
  return formatted;
}

String _fallbackIndonesianDate(DateTime date, {required bool longMonth}) {
  const shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  const longMonths = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  final monthName =
      longMonth ? longMonths[date.month - 1] : shortMonths[date.month - 1];
  return '${date.day} $monthName ${date.year}';
}

/// Wrapper statis opsional agar pemanggil dapat memakai `Formatters.rupiah(...)`.
class Formatters {
  Formatters._();

  static Future<void> initLocale() => initializeIndonesianFormatting();

  static String rupiah(
    num amount, {
    bool withPrefix = true,
    bool showPlusSign = false,
    bool showMinusSign = true,
  }) =>
      formatRupiah(
        amount,
        withPrefix: withPrefix,
        showPlusSign: showPlusSign,
        showMinusSign: showMinusSign,
      );

  static String tanggal(
    DateTime date, {
    String pattern = 'd MMM yyyy',
    bool prefixToday = false,
  }) =>
      formatTanggal(date, pattern: pattern, prefixToday: prefixToday);
}
