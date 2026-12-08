/// Aturan konversi tanggal dan periode bulan sesuai kontrak backend FinMind.
///
/// Backend memakai dua format berbeda dan keduanya **wajib** dipatuhi:
/// - `tanggal` transaksi: `YYYY-MM-DD` (`datetime.date` Pydantic), mis. `2024-10-29`
/// - `periode_bulan`/`target_month`: `YYYY-MM` dengan pola
///   `^\d{4}-(0[1-9]|1[0-2])$`, mis. `2024-10`
///
/// Label seperti `Okt 2024` atau `Bulan Ini` hanya untuk tampilan UI dan
/// **tidak boleh** dikirim ke API.
class DatePeriod {
  DatePeriod._();

  /// Bulan Indonesia untuk label tampilan.
  static const List<String> _monthNamesShort = [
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

  static const List<String> _monthNamesLong = [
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

  /// Format `tanggal` untuk body request: `YYYY-MM-DD`.
  ///
  /// Jam dibuang karena backend hanya menyimpan tanggal (`datetime.date`);
  /// mengirim `2024-10-29T13:45:00Z` akan ditolak atau dipotong tanpa
  /// pemberitahuan.
  static String toApiDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year.toString().padLeft(4, '0')}-$month-$day';
  }

  /// Format `periode_bulan`/`target_month`: `YYYY-MM`.
  static String toApiMonth(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    return '${date.year.toString().padLeft(4, '0')}-$month';
  }

  /// Periode bulan dari sebuah [DateTime], mis. `2024-10`.
  static String monthOf(DateTime date) => toApiMonth(date);

  /// Mengurai `YYYY-MM-DD` dari backend menjadi [DateTime].
  ///
  /// Hasilnya selalu tengah malam lokal agar perbandingan antar tanggal tidak
  /// terpengaruh zona waktu. Melempar [FormatException] bila formatnya salah,
  /// supaya kontrak yang berubah tidak lolos diam-diam.
  static DateTime parseApiDate(String value) {
    final parsed = DateTime.tryParse(value.trim());
    if (parsed == null) {
      throw FormatException('Tanggal tidak valid dari API: "$value"', value);
    }
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  /// Varian [parseApiDate] yang mengembalikan `null` alih-alih melempar.
  static DateTime? tryParseApiDate(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final parsed = DateTime.tryParse(value.trim());
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  /// Memvalidasi `YYYY-MM` dan mengembalikan nilainya bila sah.
  ///
  /// Pola mengikuti `MONTH_PATTERN` backend. Dipakai sebelum mengirim
  /// query/body agar tidak memicu 422 dari Pydantic.
  static bool isValidMonth(String value) {
    return RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(value.trim());
  }

  /// Tanggal hari ini dalam format `YYYY-MM-DD` (untuk nilai awal form).
  static String todayApiDate() => toApiDate(DateTime.now());

  /// Periode bulan berjalan dalam format `YYYY-MM`.
  static String currentApiMonth() => toApiMonth(DateTime.now());

  /// Label tampilan dari `YYYY-MM`, mis. `Okt 2024`.
  ///
  /// Hanya untuk UI. Bila [value] bukan periode sah, teks aslinya
  /// dikembalikan agar tidak menyembunyikan masalah data.
  static String monthLabel(String value, {bool long = false}) {
    final parts = value.trim().split('-');
    if (parts.length != 2) return value;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null || month < 1 || month > 12) {
      return value;
    }
    final names = long ? _monthNamesLong : _monthNamesShort;
    return '${names[month - 1]} $year';
  }

  /// Label tampilan tanggal, mis. `29 Okt 2024`.
  static String dateLabel(DateTime date, {bool withYear = true}) {
    final month = _monthNamesShort[date.month - 1];
    final base = '${date.day} $month';
    return withYear ? '$base ${date.year}' : base;
  }
}
