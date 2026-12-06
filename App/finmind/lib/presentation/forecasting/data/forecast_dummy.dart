/// Model data prediksi pengeluaran harian untuk fitur Expense Forecasting.
class DailyForecastItem {
  const DailyForecastItem({
    required this.dayName,
    required this.date,
    required this.predictedAmount,
    this.actualAmount,
    this.note,
  });

  /// Nama hari dalam bahasa Indonesia (`Senin` – `Minggu`).
  final String dayName;

  /// Tanggal prediksi.
  final DateTime date;

  /// Nominal prediksi pengeluaran harian (dalam Rupiah).
  final double predictedAmount;

  /// Nominal pengeluaran aktual pembanding (jika sudah tersedia).
  final double? actualAmount;

  /// Catatan singkat pola pengeluaran di hari tersebut.
  final String? note;

  /// Selisih antara aktual dan prediksi (`actual - predicted`).
  double? get difference =>
      actualAmount != null ? actualAmount! - predictedAmount : null;
}

/// Data dummy 7 hari ke depan (Senin sampai Minggu) untuk UI Expense Forecasting.
class ForecastDummyData {
  ForecastDummyData._();

  static const String periodLabel = '7 Hari ke Depan (Senin – Minggu)';
  static const String estimationNotice =
      'Data prediksi merupakan estimasi berbasis pola pengeluaran historis.';
  static const String trendSummary = 'Tren Turun -6%';
  static const String insightTitle = 'Pengeluaran Diprediksi Lebih Terkendali';
  static const String insightDescription =
      'Rata-rata belanja harian minggu ini diperkirakan turun 6% dibanding minggu lalu. '
      'Puncak pengeluaran diprediksi terjadi pada Jumat dan Sabtu.';

  static final List<DailyForecastItem> items = [
    DailyForecastItem(
      dayName: 'Senin',
      date: DateTime(2024, 10, 28),
      predictedAmount: 42000,
      actualAmount: 39000,
      note: 'Makan siang kampus & kopi',
    ),
    DailyForecastItem(
      dayName: 'Selasa',
      date: DateTime(2024, 10, 29),
      predictedAmount: 38000,
      actualAmount: 41000,
      note: 'Transportasi & makan harian',
    ),
    DailyForecastItem(
      dayName: 'Rabu',
      date: DateTime(2024, 10, 30),
      predictedAmount: 45000,
      actualAmount: 43000,
      note: 'Print modul & konsumsi',
    ),
    DailyForecastItem(
      dayName: 'Kamis',
      date: DateTime(2024, 10, 31),
      predictedAmount: 40000,
      note: 'Konsumsi rutin harian',
    ),
    DailyForecastItem(
      dayName: 'Jumat',
      date: DateTime(2024, 11, 1),
      predictedAmount: 55000,
      note: 'Nongkrong ringan usai kuliah',
    ),
    DailyForecastItem(
      dayName: 'Sabtu',
      date: DateTime(2024, 11, 2),
      predictedAmount: 60000,
      note: 'Belanja kebutuhan mingguan kos',
    ),
    DailyForecastItem(
      dayName: 'Minggu',
      date: DateTime(2024, 11, 3),
      predictedAmount: 35000,
      note: 'Masak di kos & istirahat',
    ),
  ];

  /// Total prediksi pengeluaran selama 7 hari.
  static double get totalPredicted =>
      items.fold(0, (sum, item) => sum + item.predictedAmount);

  /// Rata-rata prediksi pengeluaran per hari.
  static double get averageDaily =>
      items.isEmpty ? 0 : totalPredicted / items.length;
}
