import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/transaction.dart';

void main() {
  Map<String, dynamic> validPayload() => {
    'id': 12,
    'user_id': 1,
    'category_id': 3,
    'kategori': 'Makanan & Minuman',
    'nominal': 18000,
    'tanggal': '2024-10-29',
    'jenis': 'pengeluaran',
    'catatan': 'Makan siang di kantin',
    'created_at': '2024-10-29T13:45:00',
  };

  group('Transaction — TransactionOut', () {
    test('fromJson memetakan field dan tanggal tanpa jam', () {
      final tx = Transaction.fromJson(validPayload());

      expect(tx.id, 12);
      expect(tx.userId, 1);
      expect(tx.categoryId, 3);
      expect(tx.kategori, 'Makanan & Minuman');
      expect(tx.nominal, 18000.0);
      expect(tx.tanggal, DateTime(2024, 10, 29));
      expect(tx.jenis, TransactionType.expense);
      expect(tx.catatan, 'Makan siang di kantin');
      expect(tx.createdAt, DateTime(2024, 10, 29, 13, 45));
    });

    test('nominal integer JSON dikonversi menjadi double', () {
      final tx = Transaction.fromJson(validPayload());
      expect(tx.nominal, isA<double>());
    });

    test('category_id null diterima (kategori bebas)', () {
      final payload = validPayload()..['category_id'] = null;
      final tx = Transaction.fromJson(payload);
      expect(tx.categoryId, isNull);
    });

    test('catatan null menjadi string kosong', () {
      final payload = validPayload()..['catatan'] = null;
      final tx = Transaction.fromJson(payload);
      expect(tx.catatan, '');
      expect(tx.hasCatatan, isFalse);
    });

    test(
      'signedNominal negatif untuk pengeluaran, positif untuk pemasukan',
      () {
        final expense = Transaction.fromJson(validPayload());
        expect(expense.signedNominal, -18000.0);
        expect(expense.isExpense, isTrue);

        final incomePayload = validPayload()
          ..['jenis'] = 'pemasukan'
          ..['kategori'] = 'Uang Saku';
        final income = Transaction.fromJson(incomePayload);
        expect(income.signedNominal, 18000.0);
        expect(income.isIncome, isTrue);
      },
    );

    test('periodeBulan memakai format YYYY-MM', () {
      final tx = Transaction.fromJson(validPayload());
      expect(tx.periodeBulan, '2024-10');
    });

    test('tanggal hilang ditolak', () {
      final payload = validPayload()..remove('tanggal');
      expect(
        () => Transaction.fromJson(payload),
        throwsA(isA<FormatException>()),
      );
    });

    test('jenis tidak dikenal ditolak', () {
      final payload = validPayload()..['jenis'] = 'transfer';
      expect(
        () => Transaction.fromJson(payload),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('toCreateJson mengirim tanggal YYYY-MM-DD dan nominal angka', () {
      final tx = Transaction.fromJson(validPayload());
      final body = tx.toCreateJson();

      expect(body['tanggal'], '2024-10-29');
      expect(body['jenis'], 'pengeluaran');
      expect(body['nominal'], 18000.0);
      expect(body['nominal'], isA<double>());
      expect(body['category_id'], 3);
      expect(body['catatan'], 'Makan siang di kantin');
    });

    test('toCreateJson tidak mengirim category_id bila null', () {
      final payload = validPayload()..['category_id'] = null;
      final body = Transaction.fromJson(payload).toCreateJson();

      expect(body.containsKey('category_id'), isFalse);
      expect(body['kategori'], 'Makanan & Minuman');
    });

    test('toCreateJson tidak pernah mengirim string rupiah', () {
      final body = Transaction.fromJson(validPayload()).toCreateJson();
      expect(body['nominal'], isNot(contains('Rp')));
    });

    test('toUpdateJson hanya mengirim field yang diberikan', () {
      final tx = Transaction.fromJson(validPayload());

      expect(tx.toUpdateJson(), isEmpty);
      expect(tx.toUpdateJson(nominal: 25000), {'nominal': 25000.0});
      expect(tx.toUpdateJson(tanggal: DateTime(2024, 11, 1)), {
        'tanggal': '2024-11-01',
      });
      expect(tx.toUpdateJson(jenis: TransactionType.income), {
        'jenis': 'pemasukan',
      });
    });

    test('copyWith mengganti sebagian field tanpa menyentuh id', () {
      final tx = Transaction.fromJson(validPayload());
      final updated = tx.copyWith(nominal: 20000, catatan: 'Makan malam');

      expect(updated.id, tx.id);
      expect(updated.nominal, 20000);
      expect(updated.catatan, 'Makan malam');
      expect(updated.kategori, tx.kategori);
    });

    test('round-trip toJson/fromJson menjaga nilai', () {
      final original = Transaction.fromJson(validPayload());
      final restored = Transaction.fromJson(original.toJson());
      expect(restored, original);
    });
  });
}
