import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_state.dart';

import 'support/fake_repositories.dart';

/// Tes tambahan `TransactionCubit` untuk dukungan filter `kategori`, `offset`,
/// dan pemuatan detail yang ditambahkan pada Fase 4.3.
void main() {
  group('TransactionCubit.load dengan filter kategori', () {
    test('meneruskan kategori apa adanya ke repository', () async {
      final repo = FakeTransactionRepository(transactions: const []);
      final cubit = TransactionCubit(transactionRepository: repo);

      await cubit.load(kategori: 'Makan Harian Kampus');

      expect(repo.lastKategori, 'Makan Harian Kampus');
      expect(cubit.state.kategoriFilter, 'Makan Harian Kampus');
    });

    test('kategori kosong dianggap tanpa filter', () async {
      final repo = FakeTransactionRepository(transactions: const []);
      final cubit = TransactionCubit(transactionRepository: repo);

      await cubit.load(kategori: '   ');

      expect(repo.lastKategori, isNull);
      expect(cubit.state.kategoriFilter, isNull);
    });

    test('kategori tidak mengubah huruf besar/kecil nama', () async {
      final repo = FakeTransactionRepository(transactions: const []);
      final cubit = TransactionCubit(transactionRepository: repo);

      await cubit.load(kategori: '  Uang Saku Orang Tua  ');

      // Hanya spasi tepi yang dibuang; kapitalisasi dipertahankan agar sama
      // persis dengan `Category.nama` di backend.
      expect(repo.lastKategori, 'Uang Saku Orang Tua');
    });

    test('meneruskan limit dan offset ke repository', () async {
      final repo = FakeTransactionRepository(transactions: const []);
      final cubit = TransactionCubit(transactionRepository: repo);

      await cubit.load(limit: 25, offset: 50);

      expect(repo.lastLimit, 25);
      expect(repo.lastOffset, 50);
    });

    test('reload mempertahankan seluruh filter aktif', () async {
      final repo = FakeTransactionRepository(transactions: const []);
      final cubit = TransactionCubit(transactionRepository: repo);

      await cubit.load(
        targetMonth: '2024-10',
        jenis: TransactionType.expense,
        kategori: 'Makan Harian Kampus',
      );
      await cubit.reload();

      expect(repo.lastTargetMonth, '2024-10');
      expect(repo.lastJenis, TransactionType.expense);
      expect(repo.lastKategori, 'Makan Harian Kampus');
    });

    test('refresh mempertahankan filter kategori', () async {
      final repo = FakeTransactionRepository(transactions: const []);
      final cubit = TransactionCubit(transactionRepository: repo);

      await cubit.load(kategori: 'Bensin Motor');
      await cubit.refresh();

      expect(repo.lastKategori, 'Bensin Motor');
    });

    test('load tanpa filter mengosongkan filter sebelumnya', () async {
      final repo = FakeTransactionRepository(transactions: const []);
      final cubit = TransactionCubit(transactionRepository: repo);

      await cubit.load(
        targetMonth: '2024-10',
        jenis: TransactionType.income,
        kategori: 'Bensin Motor',
      );
      await cubit.load();

      expect(cubit.state.targetMonth, isNull);
      expect(cubit.state.jenisFilter, isNull);
      expect(cubit.state.kategoriFilter, isNull);
      expect(cubit.state.hasActiveFilter, isFalse);
    });
  });

  group('TransactionCubit.loadDetail', () {
    test('mengembalikan transaksi dari GET /api/transactions/{id}', () async {
      final repo = FakeTransactionRepository(
        transactions: [FakeModels.transaction(id: 7, catatan: 'Kopi')],
      );
      final cubit = TransactionCubit(transactionRepository: repo);

      final hasil = await cubit.loadDetail(7);

      expect(repo.fetchByIdCalls, 1);
      expect(hasil?.id, 7);
      expect(hasil?.catatan, 'Kopi');
    });

    test(
      'sesi kedaluwarsa dicatat sebagai galat tanpa mengubah daftar',
      () async {
        final repo = FakeTransactionRepository(
          transactions: [FakeModels.transaction(id: 7)],
        );
        final cubit = TransactionCubit(transactionRepository: repo);
        await cubit.load();
        final daftarAwal = cubit.state.transactions;

        repo.fetchError = kUnauthorizedError;
        final hasil = await cubit.loadDetail(7);

        expect(hasil, isNull);
        expect(cubit.state.error, isNotNull);
        // Daftar yang sudah tampil tidak dikosongkan oleh kegagalan detail.
        expect(cubit.state.transactions, daftarAwal);
        expect(cubit.state.status, TransactionStatus.success);
      },
    );
  });

  group('TransactionCubit operasi tulis gagal', () {
    test('create gagal mengembalikan null dan mencatat galat', () async {
      final repo = FakeTransactionRepository(transactions: const [])
        ..createError = kUnauthorizedError;
      final cubit = TransactionCubit(transactionRepository: repo);

      final hasil = await cubit.create(FakeModels.transaction(id: 0));

      expect(hasil, isNull);
      expect(cubit.state.isSubmitting, isFalse);
      expect(cubit.state.error?.type, ApiErrorType.unauthorized);
    });

    test(
      'delete gagal mengembalikan false dan tidak memancarkan perubahan',
      () async {
        final repo = FakeTransactionRepository(
          transactions: [FakeModels.transaction(id: 3)],
        )..deleteError = kNetworkError;
        final cubit = TransactionCubit(transactionRepository: repo);

        final hasil = await cubit.delete(3);

        expect(hasil, isFalse);
        expect(repo.deleteCalls, 1);
        expect(cubit.state.error, isNotNull);
      },
    );
  });
}
