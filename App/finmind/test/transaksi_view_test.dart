import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/presentation/helpers/transaksi_view.dart';

/// Tes pemetaan `Transaction` (DTO backend) ke nilai tampilan.
///
/// Backend tidak menyimpan jam maupun metode pembayaran, sehingga helper ini
/// hanya boleh memakai `kategori`, `catatan`, `tanggal`, `jenis`, dan `nominal`.
void main() {
  Transaction transaksi({
    DateTime? tanggal,
    String kategori = 'Makan Harian Kampus',
    String catatan = '',
    double nominal = 18000,
    TransactionType jenis = TransactionType.expense,
  }) => Transaction(
    id: 1,
    userId: 1,
    kategori: kategori,
    nominal: nominal,
    tanggal: tanggal ?? DateTime(2024, 10, 29),
    jenis: jenis,
    catatan: catatan,
  );

  group('TransaksiView.judul', () {
    test('memakai catatan sebagai judul bila ada', () {
      final hasil = TransaksiView.judul(transaksi(catatan: 'Kopi susu'));
      expect(hasil, 'Kopi susu');
    });

    test('memakai nama kategori bila catatan kosong', () {
      final hasil = TransaksiView.judul(transaksi(catatan: '   '));
      expect(hasil, 'Makan Harian Kampus');
    });

    test('memakai "Transaksi" bila kategori juga kosong', () {
      final hasil = TransaksiView.judul(transaksi(kategori: '', catatan: ''));
      expect(hasil, 'Transaksi');
    });
  });

  group('TransaksiView.namaKategori', () {
    test('mengembalikan nama kategori apa adanya', () {
      expect(
        TransaksiView.namaKategori(transaksi(kategori: 'Bensin Motor')),
        'Bensin Motor',
      );
    });

    test('memberi label pengganti bila kategori kosong', () {
      expect(
        TransaksiView.namaKategori(transaksi(kategori: '  ')),
        'Tanpa Kategori',
      );
    });
  });

  group('TransaksiView.tanggalLabel', () {
    test('memformat tanggal sesuai gaya Indonesia', () {
      expect(
        TransaksiView.tanggalLabel(transaksi(tanggal: DateTime(2024, 10, 29))),
        '29 Okt 2024',
      );
    });
  });

  group('TransaksiView.nominalBertanda', () {
    test('negatif untuk pengeluaran', () {
      final hasil = TransaksiView.nominalBertanda(
        transaksi(nominal: 18000, jenis: TransactionType.expense),
      );
      expect(hasil, -18000);
    });

    test('positif untuk pemasukan', () {
      final hasil = TransaksiView.nominalBertanda(
        transaksi(nominal: 800000, jenis: TransactionType.income),
      );
      expect(hasil, 800000);
    });
  });

  group('TransaksiView.groupOf', () {
    final sekarang = DateTime(2024, 10, 29, 15, 30);

    test('tanggal hari ini masuk grup hariIni', () {
      final hasil = TransaksiView.groupOf(
        transaksi(tanggal: DateTime(2024, 10, 29, 1, 0)),
        sekarang: sekarang,
      );
      expect(hasil, TransaksiGroup.hariIni);
    });

    test('kemarin masuk grup kemarin', () {
      final hasil = TransaksiView.groupOf(
        transaksi(tanggal: DateTime(2024, 10, 28)),
        sekarang: sekarang,
      );
      expect(hasil, TransaksiGroup.kemarin);
    });

    test('tiga hari lalu masuk grup mingguIni', () {
      final hasil = TransaksiView.groupOf(
        transaksi(tanggal: DateTime(2024, 10, 26)),
        sekarang: sekarang,
      );
      expect(hasil, TransaksiGroup.mingguIni);
    });

    test('lebih dari sepekan masuk grup lebihLama', () {
      final hasil = TransaksiView.groupOf(
        transaksi(tanggal: DateTime(2024, 10, 1)),
        sekarang: sekarang,
      );
      expect(hasil, TransaksiGroup.lebihLama);
    });

    test('jam tidak memengaruhi pengelompokan', () {
      final pagi = TransaksiView.groupOf(
        transaksi(tanggal: DateTime(2024, 10, 29, 0, 1)),
        sekarang: sekarang,
      );
      final malam = TransaksiView.groupOf(
        transaksi(tanggal: DateTime(2024, 10, 29, 23, 59)),
        sekarang: sekarang,
      );
      expect(pagi, malam);
    });
  });

  group('TransaksiView.groupTitle', () {
    final sekarang = DateTime(2024, 10, 29);

    test('grup hariIni menyebut tanggal hari ini', () {
      final hasil = TransaksiView.groupTitle(TransaksiGroup.hariIni, [
        transaksi(tanggal: sekarang),
      ], sekarang: sekarang);
      expect(hasil, 'Hari Ini — 29 Okt 2024');
    });

    test('grup kemarin menyebut tanggal kemarin', () {
      final hasil = TransaksiView.groupTitle(TransaksiGroup.kemarin, [
        transaksi(tanggal: DateTime(2024, 10, 28)),
      ], sekarang: sekarang);
      expect(hasil, 'Kemarin — 28 Okt 2024');
    });

    test('grup lebihLama memakai tanggal terlama', () {
      final hasil = TransaksiView.groupTitle(TransaksiGroup.lebihLama, [
        transaksi(tanggal: DateTime(2024, 10, 5)),
        transaksi(tanggal: DateTime(2024, 9, 20)),
      ], sekarang: sekarang);
      expect(hasil, 'Sejak 20 Sep 2024');
    });

    test('urutan grup menampilkan yang terbaru lebih dulu', () {
      expect(TransaksiView.urutanGroup, [
        TransaksiGroup.hariIni,
        TransaksiGroup.kemarin,
        TransaksiGroup.mingguIni,
        TransaksiGroup.lebihLama,
      ]);
    });
  });
}
