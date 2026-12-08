import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/data/models/transaction.dart';

/// Kelompok tanggal pada daftar transaksi.
///
/// Dihitung dari [Transaction.tanggal] relatif terhadap hari ini, menggantikan
/// pengelompokan statis "Hari Ini / Kemarin / Minggu Lalu" pada data dummy.
enum TransaksiGroup { hariIni, kemarin, mingguIni, lebihLama }

/// Helper pemetaan [Transaction] (DTO backend) ke nilai tampilan.
///
/// Backend hanya menyimpan `kategori`, `nominal`, `tanggal`, `jenis`, dan
/// `catatan` — **tidak ada jam maupun metode pembayaran**. Karena itu helper ini
/// sengaja tidak menyediakan `waktu`/`paymentMethod`: teks tersebut dihapus dari
/// desain sesuai kontrak API.
abstract final class TransaksiView {
  /// Judul transaksi: catatan bila ada, jika tidak nama kategori.
  ///
  /// Catatan dipakai sebagai judul karena backend tidak menyimpan `title`.
  static String judul(Transaction transaksi) {
    final catatan = transaksi.cleanCatatan;
    if (catatan.isNotEmpty) return catatan;
    final kategori = transaksi.kategori.trim();
    return kategori.isEmpty ? 'Transaksi' : kategori;
  }

  /// Sub-judul: nama kategori apa adanya dari backend.
  static String namaKategori(Transaction transaksi) {
    final kategori = transaksi.kategori.trim();
    return kategori.isEmpty ? 'Tanpa Kategori' : kategori;
  }

  /// `true` bila judul berasal dari catatan (bukan dari nama kategori).
  static bool punyaCatatan(Transaction transaksi) => transaksi.hasCatatan;

  /// Label tanggal ringkas, mis. `29 Okt 2024`.
  static String tanggalLabel(Transaction transaksi) =>
      DatePeriod.dateLabel(transaksi.tanggal);

  /// Nominal bertanda untuk ditampilkan (positif pemasukan, negatif pengeluaran).
  static double nominalBertanda(Transaction transaksi) =>
      transaksi.signedNominal;

  /// Menentukan kelompok tampilan dari tanggal transaksi.
  ///
  /// Perbandingan memakai selisih hari kalender sehingga jam tidak
  /// mempengaruhi hasil.
  static TransaksiGroup groupOf(Transaction transaksi, {DateTime? sekarang}) {
    final today = _tanggalSaja(sekarang ?? DateTime.now());
    final tanggal = _tanggalSaja(transaksi.tanggal);
    final selisihHari = today.difference(tanggal).inDays;

    if (selisihHari <= 0) return TransaksiGroup.hariIni;
    if (selisihHari == 1) return TransaksiGroup.kemarin;
    if (selisihHari < 7) return TransaksiGroup.mingguIni;
    return TransaksiGroup.lebihLama;
  }

  /// Judul bagian untuk [group] berdasarkan transaksi paling awal di grup itu.
  ///
  /// Contoh: `Hari Ini — 29 Oktober 2024`, `21 Okt 2024 — Minggu Lalu`.
  static String groupTitle(
    TransaksiGroup group,
    List<Transaction> items, {
    DateTime? sekarang,
  }) {
    final today = _tanggalSaja(sekarang ?? DateTime.now());
    return switch (group) {
      TransaksiGroup.hariIni => 'Hari Ini — ${DatePeriod.dateLabel(today)}',
      TransaksiGroup.kemarin =>
        'Kemarin — ${DatePeriod.dateLabel(_kurangiHari(today, 1))}',
      TransaksiGroup.mingguIni => _rentangMingguIni(items, today),
      TransaksiGroup.lebihLama => _rentangLebihLama(items, today),
    };
  }

  /// Urutan kelompok pada tampilan (terbaru lebih dulu).
  static const List<TransaksiGroup> urutanGroup = [
    TransaksiGroup.hariIni,
    TransaksiGroup.kemarin,
    TransaksiGroup.mingguIni,
    TransaksiGroup.lebihLama,
  ];

  static String _rentangMingguIni(List<Transaction> items, DateTime today) {
    final batas = _kurangiHari(today, 6);
    final terlama = _tanggalTerlama(items) ?? batas;
    return '${DatePeriod.dateLabel(terlama)} — Minggu Ini';
  }

  static String _rentangLebihLama(List<Transaction> items, DateTime today) {
    final batas = _kurangiHari(today, 7);
    final terlama = _tanggalTerlama(items) ?? batas;
    return 'Sejak ${DatePeriod.dateLabel(terlama)}';
  }

  static DateTime? _tanggalTerlama(List<Transaction> items) {
    if (items.isEmpty) return null;
    var terlama = _tanggalSaja(items.first.tanggal);
    for (final item in items.skip(1)) {
      final tanggal = _tanggalSaja(item.tanggal);
      if (tanggal.isBefore(terlama)) terlama = tanggal;
    }
    return terlama;
  }

  static DateTime _tanggalSaja(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static DateTime _kurangiHari(DateTime value, int hari) =>
      DateTime(value.year, value.month, value.day - hari);
}
