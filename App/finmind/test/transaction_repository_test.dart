import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/api_endpoints.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/data/repositories/transaction_repository.dart';

import 'support/fake_api.dart';

Map<String, dynamic> _txJson({
  int id = 12,
  int? categoryId = 3,
  String kategori = 'Makanan & Minuman',
  num nominal = 18000,
  String tanggal = '2024-10-29',
  String jenis = 'pengeluaran',
  String catatan = 'Makan siang',
}) => {
  'id': id,
  'user_id': 1,
  'category_id': categoryId,
  'kategori': kategori,
  'nominal': nominal,
  'tanggal': tanggal,
  'jenis': jenis,
  'catatan': catatan,
  'created_at': '2024-10-29T13:45:00',
};

TransactionRepository _repo(FakeResponseAdapter adapter) =>
    TransactionRepository(apiClient: buildTestApiClient(adapter: adapter));

void main() {
  group('TransactionRepository.fetchAll', () {
    test('mengirim limit/offset dan mengurai daftar', () async {
      final adapter = FakeResponseAdapter.ok([
        _txJson(),
        _txJson(id: 13, jenis: 'pemasukan', kategori: 'Gaji'),
      ]);
      final list = await _repo(adapter).fetchAll();

      final query = adapter.lastRequest!.queryParameters;
      expect(adapter.lastRequest!.path, ApiEndpoints.transactions);
      expect(query['limit'], 100);
      expect(query['offset'], 0);
      expect(query.containsKey('target_month'), isFalse);
      expect(list, hasLength(2));
      expect(list.first.nominal, 18000.0);
      expect(list.first.isExpense, isTrue);
      expect(list.first.periodeBulan, '2024-10');
      expect(list.last.isIncome, isTrue);
    });

    test('mengirim filter bulan, jenis, dan kategori', () async {
      final adapter = FakeResponseAdapter.ok(<dynamic>[]);
      await _repo(adapter).fetchByMonth(
        '2024-10',
        jenis: TransactionType.expense,
        kategori: '  Makanan & Minuman  ',
        limit: 20,
        offset: 40,
      );

      expect(adapter.lastRequest!.queryParameters, {
        'target_month': '2024-10',
        'jenis': 'pengeluaran',
        'kategori': 'Makanan & Minuman',
        'limit': 20,
        'offset': 40,
      });
    });

    test('bulan tidak valid tidak dikirim ke backend', () async {
      final adapter = FakeResponseAdapter.ok(<dynamic>[]);
      await _repo(adapter).fetchAll(targetMonth: '2024-13');

      expect(
        adapter.lastRequest!.queryParameters.containsKey('target_month'),
        isFalse,
      );
    });

    test('limit di luar batas backend dijepit ke 1..500', () async {
      final adapter = FakeResponseAdapter.ok(<dynamic>[]);
      final repo = _repo(adapter);

      await repo.fetchAll(limit: 5000);
      expect(adapter.lastRequest!.queryParameters['limit'], 500);

      await repo.fetchAll(limit: 0, offset: -5);
      expect(adapter.lastRequest!.queryParameters['limit'], 1);
      expect(adapter.lastRequest!.queryParameters['offset'], 0);
    });

    test('daftar kosong menjadi list kosong', () async {
      final adapter = FakeResponseAdapter.ok(<dynamic>[]);
      expect(await _repo(adapter).fetchAll(), isEmpty);
    });

    test('entri tanpa tanggal menjadi invalidResponse', () async {
      final adapter = FakeResponseAdapter.ok([
        {
          'id': 1,
          'user_id': 1,
          'kategori': 'X',
          'nominal': 1,
          'jenis': 'pengeluaran',
        },
      ]);
      await expectLater(
        _repo(adapter).fetchAll(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.invalidResponse,
          ),
        ),
      );
    });
  });

  group('TransactionRepository.create', () {
    test('mengirim tanggal YYYY-MM-DD dan nominal angka', () async {
      final adapter = FakeResponseAdapter(201, _txJson(id: 20));
      final created = await _repo(adapter).create(
        Transaction(
          id: 0,
          userId: 1,
          categoryId: 3,
          kategori: 'Makanan & Minuman',
          nominal: 25000,
          tanggal: DateTime(2024, 11, 5),
          jenis: TransactionType.expense,
          catatan: '  Kopi  ',
        ),
      );

      final request = adapter.lastRequest!;
      expect(request.path, ApiEndpoints.transactions);
      expect(request.method, 'POST');
      expect(request.data, {
        'category_id': 3,
        'kategori': 'Makanan & Minuman',
        'nominal': 25000.0,
        'tanggal': '2024-11-05',
        'jenis': 'pengeluaran',
        'catatan': 'Kopi',
      });
      // Nominal harus angka, bukan string "Rp 25.000".
      expect(request.data['nominal'], isA<double>());
      expect(created.id, 20);
    });

    test('tanpa category_id tidak mengirim field tersebut', () async {
      final adapter = FakeResponseAdapter(201, _txJson(categoryId: null));
      await _repo(adapter).create(
        Transaction(
          id: 0,
          userId: 1,
          kategori: 'Lainnya',
          nominal: 5000,
          tanggal: DateTime(2024, 11, 5),
          jenis: TransactionType.expense,
        ),
      );

      expect(adapter.lastRequest!.data.containsKey('category_id'), isFalse);
    });

    test('validasi 422 menjadi validation error', () async {
      final adapter = FakeResponseAdapter.error(422, 'nominal: harus > 0');
      await expectLater(
        _repo(adapter).create(
          Transaction(
            id: 0,
            userId: 1,
            kategori: 'X',
            nominal: 0,
            tanggal: DateTime(2024, 11, 5),
            jenis: TransactionType.expense,
          ),
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.validation,
          ),
        ),
      );
    });
  });

  group('TransactionRepository.update', () {
    test('hanya mengirim field yang diberikan', () async {
      final adapter = FakeResponseAdapter.ok(_txJson(nominal: 30000));
      final updated = await _repo(adapter).update(12, nominal: 30000);

      expect(adapter.lastRequest!.path, ApiEndpoints.transaction(12));
      expect(adapter.lastRequest!.method, 'PUT');
      expect(adapter.lastRequest!.data, {'nominal': 30000.0});
      expect(updated.nominal, 30000.0);
    });

    test('404 menjadi notFound', () async {
      final adapter = FakeResponseAdapter.error(
        404,
        'Transaksi tidak ditemukan.',
      );
      await expectLater(
        _repo(adapter).update(999, nominal: 1),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.notFound,
          ),
        ),
      );
    });
  });

  group('TransactionRepository.fetchById & delete', () {
    test('fetchById mengurai satu transaksi', () async {
      final adapter = FakeResponseAdapter.ok(_txJson(id: 12));
      final tx = await _repo(adapter).fetchById(12);

      expect(adapter.lastRequest!.path, ApiEndpoints.transaction(12));
      expect(tx.id, 12);
      expect(tx.catatan, 'Makan siang');
    });

    test('delete mengembalikan true saat dikonfirmasi', () async {
      final adapter = FakeResponseAdapter.ok({
        'message': 'Transaksi berhasil dihapus.',
        'id': 12,
      });

      expect(await _repo(adapter).delete(12), isTrue);
      expect(adapter.lastRequest!.method, 'DELETE');
    });
  });
}
