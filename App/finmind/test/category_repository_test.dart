import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/api_endpoints.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/category.dart';
import 'package:finmind/data/repositories/category_repository.dart';

import 'support/fake_api.dart';

Map<String, dynamic> _categoryJson({
  int id = 3,
  String nama = 'Makanan & Minuman',
  String jenis = 'pengeluaran',
  int? userId = 1,
  bool isDefault = false,
}) => {
  'id': id,
  'nama': nama,
  'jenis': jenis,
  'ikon': 'restaurant',
  'warna': '#3b82f6',
  'user_id': userId,
  'is_default': isDefault,
  'created_at': '2024-10-01T08:30:00',
};

CategoryRepository _repo(FakeResponseAdapter adapter) =>
    CategoryRepository(apiClient: buildTestApiClient(adapter: adapter));

void main() {
  group('CategoryRepository.fetchAll', () {
    test('mengurai daftar kategori tanpa query jenis', () async {
      final adapter = FakeResponseAdapter.ok([
        _categoryJson(),
        _categoryJson(id: 4, nama: 'Gaji', jenis: 'pemasukan'),
      ]);
      final categories = await _repo(adapter).fetchAll();

      expect(adapter.lastRequest!.path, ApiEndpoints.categories);
      expect(adapter.lastRequest!.method, 'GET');
      expect(adapter.lastRequest!.queryParameters, isEmpty);
      expect(categories, hasLength(2));
      expect(categories.first.nama, 'Makanan & Minuman');
      expect(categories.first.isExpense, isTrue);
      expect(categories.last.isIncome, isTrue);
    });

    test('mengirim filter jenis=pengeluaran', () async {
      final adapter = FakeResponseAdapter.ok([_categoryJson()]);
      await _repo(adapter).fetchExpenses();

      expect(adapter.lastRequest!.queryParameters, {'jenis': 'pengeluaran'});
    });

    test('mengirim filter jenis=pemasukan', () async {
      final adapter = FakeResponseAdapter.ok([
        _categoryJson(jenis: 'pemasukan'),
      ]);
      final result = await _repo(adapter).fetchIncomes();

      expect(adapter.lastRequest!.queryParameters, {'jenis': 'pemasukan'});
      expect(result.single.isIncome, isTrue);
    });

    test('daftar kosong dikembalikan sebagai list kosong', () async {
      final adapter = FakeResponseAdapter.ok(<dynamic>[]);
      expect(await _repo(adapter).fetchAll(), isEmpty);
    });

    test('kategori default memiliki isSystemCategory true', () async {
      final adapter = FakeResponseAdapter.ok([
        _categoryJson(userId: null, isDefault: true),
      ]);
      final category = (await _repo(adapter).fetchAll()).single;

      expect(category.isDefault, isTrue);
      expect(category.userId, isNull);
      expect(category.isSystemCategory, isTrue);
    });

    test('jenis tak dikenal menjadi invalidResponse', () async {
      final adapter = FakeResponseAdapter.ok([
        _categoryJson(jenis: 'transfer'),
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

    test('401 diteruskan sebagai unauthorized', () async {
      final adapter = FakeResponseAdapter.error(401, 'Sesi berakhir.');
      await expectLater(
        _repo(adapter).fetchAll(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.unauthorized,
          ),
        ),
      );
    });
  });

  group('CategoryRepository.create', () {
    test('mengirim payload create dan mengurai hasil 201', () async {
      final adapter = FakeResponseAdapter(201, _categoryJson(id: 9));
      const draft = Category(
        id: 0,
        nama: '  Kopi  ',
        jenis: TransactionType.expense,
        ikon: 'coffee',
        warna: '#f97316',
      );

      final created = await _repo(adapter).create(draft);

      expect(adapter.lastRequest!.path, ApiEndpoints.categories);
      expect(adapter.lastRequest!.method, 'POST');
      expect(adapter.lastRequest!.data, {
        'nama': 'Kopi',
        'jenis': 'pengeluaran',
        'ikon': 'coffee',
        'warna': '#f97316',
      });
      expect(created.id, 9);
    });

    test(
      '409 duplikat menjadi validation error dengan pesan backend',
      () async {
        final adapter = FakeResponseAdapter.error(
          409,
          "Kategori 'Kopi' (pengeluaran) sudah ada.",
        );
        await expectLater(
          _repo(adapter).create(
            const Category(id: 0, nama: 'Kopi', jenis: TransactionType.expense),
          ),
          throwsA(
            isA<ApiException>().having(
              (e) => e.message,
              'message',
              "Kategori 'Kopi' (pengeluaran) sudah ada.",
            ),
          ),
        );
      },
    );
  });

  group('CategoryRepository.update', () {
    test('hanya mengirim field yang diberikan', () async {
      final adapter = FakeResponseAdapter.ok(_categoryJson(nama: 'Transport'));
      final updated = await _repo(adapter).update(3, nama: 'Transport');

      final request = adapter.lastRequest!;
      expect(request.path, ApiEndpoints.category(3));
      expect(request.method, 'PUT');
      expect(request.data, {'nama': 'Transport'});
      expect(updated.nama, 'Transport');
    });

    test('403 untuk kategori sistem diteruskan sebagai forbidden', () async {
      final adapter = FakeResponseAdapter.error(403, 'Akses kategori ditolak.');
      await expectLater(
        _repo(adapter).update(3, nama: 'X'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.forbidden,
          ),
        ),
      );
    });
  });

  group('CategoryRepository.delete', () {
    test('mengembalikan true saat server mengonfirmasi', () async {
      final adapter = FakeResponseAdapter.ok({
        'message': 'Kategori berhasil dihapus.',
        'id': 3,
      });

      expect(await _repo(adapter).delete(3), isTrue);
      expect(adapter.lastRequest!.path, ApiEndpoints.category(3));
      expect(adapter.lastRequest!.method, 'DELETE');
    });

    test('404 diteruskan sebagai notFound', () async {
      final adapter = FakeResponseAdapter.error(
        404,
        'Kategori tidak ditemukan.',
      );
      await expectLater(
        _repo(adapter).delete(99),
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
}
