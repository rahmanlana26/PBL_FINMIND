import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/category.dart';

void main() {
  group('Category — CategoryOut', () {
    test('fromJson memetakan field termasuk is_default', () {
      final category = Category.fromJson({
        'id': 3,
        'nama': 'Makanan & Minuman',
        'jenis': 'pengeluaran',
        'ikon': 'restaurant',
        'warna': '#3b82f6',
        'user_id': null,
        'is_default': true,
        'created_at': '2024-10-01T08:30:00',
      });

      expect(category.id, 3);
      expect(category.nama, 'Makanan & Minuman');
      expect(category.jenis, TransactionType.expense);
      expect(category.ikon, 'restaurant');
      expect(category.warna, '#3b82f6');
      expect(category.userId, isNull);
      expect(category.isDefault, isTrue);
      expect(category.isSystemCategory, isTrue);
      expect(category.isExpense, isTrue);
      expect(category.isIncome, isFalse);
    });

    test('nilai bawaan ikon dan warna mengikuti backend', () {
      final category = Category.fromJson({
        'id': 1,
        'nama': 'Uang Saku',
        'jenis': 'pemasukan',
      });

      expect(category.ikon, 'tag');
      expect(category.warna, '#10b981');
      expect(category.isDefault, isFalse);
      expect(category.isIncome, isTrue);
    });

    test('kategori milik pengguna bukan kategori sistem', () {
      final category = Category.fromJson({
        'id': 5,
        'nama': 'Kopi',
        'jenis': 'pengeluaran',
        'user_id': 1,
        'is_default': false,
      });

      expect(category.userId, 1);
      expect(category.isSystemCategory, isFalse);
    });

    test('jenis tidak dikenal melempar ArgumentError', () {
      expect(
        () => Category.fromJson({'id': 1, 'nama': 'X', 'jenis': 'transfer'}),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('toCreateJson memakai jenis berbahasa Indonesia', () {
      final body = const Category(
        id: 0,
        nama: '  Kopi  ',
        jenis: TransactionType.expense,
        ikon: 'local_cafe',
        warna: '#ff0000',
      ).toCreateJson();

      expect(body, {
        'nama': 'Kopi',
        'jenis': 'pengeluaran',
        'ikon': 'local_cafe',
        'warna': '#ff0000',
      });
    });

    test('toUpdateJson hanya mengirim field yang diberikan', () {
      const category = Category(
        id: 2,
        nama: 'Lama',
        jenis: TransactionType.expense,
      );

      expect(category.toUpdateJson(), isEmpty);
      expect(category.toUpdateJson(nama: 'Baru'), {'nama': 'Baru'});
      expect(category.toUpdateJson(jenis: TransactionType.income), {
        'jenis': 'pemasukan',
      });
    });

    test('matchesName tidak peka huruf besar/kecil', () {
      const category = Category(
        id: 1,
        nama: 'Makanan & Minuman',
        jenis: TransactionType.expense,
      );

      expect(category.matchesName('makanan & minuman'), isTrue);
      expect(category.matchesName('  Makanan & Minuman  '), isTrue);
      expect(category.matchesName('Transportasi'), isFalse);
    });
  });
}
