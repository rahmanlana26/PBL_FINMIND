import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/data/repositories/transaction_repository.dart';

import '../support/fake_api.dart';
import 'support/live_backend.dart';

/// Fase 5.3 — pengujian transaksi dan kategori terhadap backend sungguhan.
///
/// Setiap tes membuat transaksinya sendiri lalu menghapusnya kembali, sehingga
/// data pengguna uji tidak menumpuk dan angka dashboard tetap dapat
/// diprediksi. Prefix catatan [noteTag] dipakai agar sisa data dari tes yang
/// gagal di tengah jalan mudah dikenali.
const String noteTag = '[uji-integrasi-5.3]';

void main() {
  setUpAll(LiveBackend.probe);
  setUpAll(LiveBackend.ensureDefaultAccount);

  late ApiClient client;
  late TransactionRepository transactions;

  setUpAll(() async {
    final storage = FakeTokenStorage();
    final auth = LiveBackend.authRepository(tokenStorage: storage);
    await auth.login(email: LiveBackend.email, password: LiveBackend.password);
    client = ApiClient(baseUrl: LiveBackend.baseUrl, tokenStorage: storage);
    transactions = LiveBackend.transactionRepository(client);
  });

  /// Menghapus sisa transaksi bertanda [noteTag] agar tes idempoten.
  Future<void> cleanUp() async {
    final existing = await transactions.fetchAll(limit: 100);
    for (final item in existing) {
      if (item.catatan.startsWith(noteTag)) {
        await transactions.delete(item.id);
      }
    }
  }

  group('Fase 5.3 Transaksi (backend nyata)', () {
    setUp(cleanUp);

    test('5.3.1 mengambil kategori pemasukan dan pengeluaran', () async {
      final categories = LiveBackend.categoryRepository(client);

      final income = await categories.fetchIncomes();
      final expense = await categories.fetchExpenses();

      expect(income, isNotEmpty);
      expect(expense, isNotEmpty);
      expect(income.every((c) => c.jenis == TransactionType.income), isTrue);
      expect(expense.every((c) => c.jenis == TransactionType.expense), isTrue);
      expect(
        expense.any((c) => c.nama == 'Makanan & Minuman'),
        isTrue,
        reason: 'kategori bawaan backend tersedia',
      );
    }, skip: LiveBackend.skipOrRun);

    test('5.3.2 menambah pemasukan', () async {
      final created = await transactions.create(
        Transaction(
          id: 0,
          userId: 0,
          kategori: 'Uang Saku / Kiriman',
          nominal: 1000000,
          tanggal: DateTime.now(),
          jenis: TransactionType.income,
          catatan: '$noteTag pemasukan',
        ),
      );

      expect(created.id, greaterThan(0));
      expect(created.nominal, 1000000);
      expect(created.jenis, TransactionType.income);
      expect(created.catatan, '$noteTag pemasukan');
      expect(created.isIncome, isTrue);
    }, skip: LiveBackend.skipOrRun);

    test('5.3.3 menambah pengeluaran', () async {
      final created = await transactions.create(
        Transaction(
          id: 0,
          userId: 0,
          kategori: 'Makanan & Minuman',
          nominal: 27500,
          tanggal: DateTime.now(),
          jenis: TransactionType.expense,
          catatan: '$noteTag pengeluaran',
        ),
      );

      expect(created.nominal, 27500);
      expect(created.jenis, TransactionType.expense);
      expect(created.isExpense, isTrue);
      expect(created.signedNominal, -27500);
    }, skip: LiveBackend.skipOrRun);

    test('5.3.4 mengubah transaksi', () async {
      final created = await transactions.create(
        Transaction(
          id: 0,
          userId: 0,
          kategori: 'Makanan & Minuman',
          nominal: 20000,
          tanggal: DateTime.now(),
          jenis: TransactionType.expense,
          catatan: '$noteTag sebelum edit',
        ),
      );

      final updated = await transactions.update(
        created.id,
        nominal: 45000,
        catatan: '$noteTag sesudah edit',
      );

      expect(updated.id, created.id);
      expect(updated.nominal, 45000);
      expect(updated.catatan, '$noteTag sesudah edit');
      expect(
        updated.tanggal,
        created.tanggal,
        reason: 'field yang tidak dikirim tidak berubah',
      );
    }, skip: LiveBackend.skipOrRun);

    test('5.3.5 menghapus transaksi', () async {
      final created = await transactions.create(
        Transaction(
          id: 0,
          userId: 0,
          kategori: 'Transportasi',
          nominal: 15000,
          tanggal: DateTime.now(),
          jenis: TransactionType.expense,
          catatan: '$noteTag akan dihapus',
        ),
      );

      expect(await transactions.delete(created.id), isTrue);

      await expectLater(
        transactions.fetchById(created.id),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.notFound,
          ),
        ),
      );
    }, skip: LiveBackend.skipOrRun);

    test('5.3.6 filter jenis mengembalikan satu jenis saja', () async {
      await transactions.create(
        Transaction(
          id: 0,
          userId: 0,
          kategori: 'Uang Saku / Kiriman',
          nominal: 500000,
          tanggal: DateTime.now(),
          jenis: TransactionType.income,
          catatan: '$noteTag filter masuk',
        ),
      );
      await transactions.create(
        Transaction(
          id: 0,
          userId: 0,
          kategori: 'Makanan & Minuman',
          nominal: 30000,
          tanggal: DateTime.now(),
          jenis: TransactionType.expense,
          catatan: '$noteTag filter keluar',
        ),
      );

      final income = await transactions.fetchAll(jenis: TransactionType.income);
      final expense = await transactions.fetchAll(
        jenis: TransactionType.expense,
      );

      expect(income, isNotEmpty);
      expect(expense, isNotEmpty);
      expect(income.every((t) => t.isIncome), isTrue);
      expect(expense.every((t) => t.isExpense), isTrue);
    }, skip: LiveBackend.skipOrRun);

    test('5.3.7 filter kategori hanya mengembalikan kategori itu', () async {
      await transactions.create(
        Transaction(
          id: 0,
          userId: 0,
          kategori: 'Transportasi',
          nominal: 12000,
          tanggal: DateTime.now(),
          jenis: TransactionType.expense,
          catatan: '$noteTag filter transportasi',
        ),
      );

      final filtered = await transactions.fetchAll(kategori: 'Transportasi');

      expect(filtered, isNotEmpty);
      expect(filtered.every((t) => t.kategori == 'Transportasi'), isTrue);
    }, skip: LiveBackend.skipOrRun);

    test('5.3.8 filter bulan hanya mengembalikan bulan itu', () async {
      final now = DateTime.now();
      final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';

      await transactions.create(
        Transaction(
          id: 0,
          userId: 0,
          kategori: 'Makanan & Minuman',
          nominal: 21000,
          tanggal: now,
          jenis: TransactionType.expense,
          catatan: '$noteTag filter bulan',
        ),
      );

      final filtered = await transactions.fetchByMonth(month);

      expect(filtered, isNotEmpty);
      expect(filtered.every((t) => t.periodeBulan == month), isTrue);
    }, skip: LiveBackend.skipOrRun);

    test('5.3.9 pencarian lokal menyaring daftar tanpa request baru', () async {
      await transactions.create(
        Transaction(
          id: 0,
          userId: 0,
          kategori: 'Hiburan & Gaya Hidup',
          nominal: 60000,
          tanggal: DateTime.now(),
          jenis: TransactionType.expense,
          catatan: '$noteTag kata kunci unik zebra',
        ),
      );

      final all = await transactions.fetchAll(limit: 100);
      final needle = 'zebra';
      final matches = all
          .where(
            (t) =>
                t.catatan.toLowerCase().contains(needle) ||
                t.kategori.toLowerCase().contains(needle),
          )
          .toList(growable: false);

      expect(matches, hasLength(1));
      expect(matches.single.catatan, contains('zebra'));
    }, skip: LiveBackend.skipOrRun);

    test('5.3.10 refresh mengembalikan data yang sama', () async {
      final created = await transactions.create(
        Transaction(
          id: 0,
          userId: 0,
          kategori: 'Kesehatan',
          nominal: 33000,
          tanggal: DateTime.now(),
          jenis: TransactionType.expense,
          catatan: '$noteTag refresh',
        ),
      );

      final first = await transactions.fetchById(created.id);
      final second = await transactions.fetchById(created.id);

      expect(second.id, first.id);
      expect(second.nominal, first.nominal);
      expect(second.catatan, first.catatan);
      expect(second.tanggal, first.tanggal);
    }, skip: LiveBackend.skipOrRun);

    test(
      '5.3.11 konsistensi database: nilai tersimpan sama dengan kiriman',
      () async {
        const nominal = 777000.0;
        final created = await transactions.create(
          Transaction(
            id: 0,
            userId: 0,
            kategori: 'Beasiswa',
            nominal: nominal,
            tanggal: DateTime.now(),
            jenis: TransactionType.income,
            catatan: '$noteTag konsistensi',
          ),
        );

        final reloaded = await transactions.fetchById(created.id);
        expect(reloaded.nominal, nominal);
        expect(reloaded.jenis, TransactionType.income);
        expect(reloaded.kategori, 'Beasiswa');
      },
      skip: LiveBackend.skipOrRun,
    );

    test(
      '5.3.12 galat API validasi diterjemahkan dengan pesan backend',
      () async {
        // `nominal` wajib > 0 (backend memakai `gt=0`).
        await expectLater(
          transactions.create(
            Transaction(
              id: 0,
              userId: 0,
              kategori: 'Makanan & Minuman',
              nominal: 0,
              tanggal: DateTime.now(),
              jenis: TransactionType.expense,
              catatan: '$noteTag nominal nol',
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
      },
      skip: LiveBackend.skipOrRun,
    );
  });
}
