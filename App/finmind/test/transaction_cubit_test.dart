import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_state.dart';

import 'support/fake_repositories.dart';

void main() {
  group('TransactionCubit.load', () {
    test('state awal adalah initial', () {
      final cubit = TransactionCubit(
        transactionRepository: FakeTransactionRepository(),
      );

      expect(cubit.state.status, TransactionStatus.initial);
      expect(cubit.state.transactions, isEmpty);
      expect(cubit.state.targetMonth, isNull);
      expect(cubit.state.jenisFilter, isNull);
    });

    test('memuat transaksi dan menghitung total', () async {
      final repo = FakeTransactionRepository(
        transactions: [
          FakeModels.transaction(id: 1, nominal: 18000),
          FakeModels.transaction(id: 2, nominal: 15000),
          FakeModels.transaction(
            id: 3,
            nominal: 1500000,
            jenis: TransactionType.income,
          ),
        ],
      );
      final cubit = TransactionCubit(transactionRepository: repo);

      await cubit.load();

      expect(cubit.state.status, TransactionStatus.success);
      expect(cubit.state.transactions, hasLength(3));
      expect(cubit.state.totalExpense, 33000);
      expect(cubit.state.totalIncome, 1500000);
      expect(cubit.state.netCashflow, 1467000);
      expect(cubit.state.hasData, isTrue);
    });

    test('meneruskan filter bulan, jenis, dan limit', () async {
      final repo = FakeTransactionRepository();
      final cubit = TransactionCubit(transactionRepository: repo);

      await cubit.load(
        targetMonth: '2024-10',
        jenis: TransactionType.expense,
        limit: 25,
      );

      expect(repo.lastTargetMonth, '2024-10');
      expect(repo.lastJenis, TransactionType.expense);
      expect(repo.lastLimit, 25);
      expect(cubit.state.targetMonth, '2024-10');
      expect(cubit.state.jenisFilter, TransactionType.expense);
    });

    test('memuat ulang tanpa filter mengosongkan filter tersimpan', () async {
      final repo = FakeTransactionRepository();
      final cubit = TransactionCubit(transactionRepository: repo);
      await cubit.load(targetMonth: '2024-10', jenis: TransactionType.income);

      await cubit.load();

      expect(cubit.state.targetMonth, isNull);
      expect(cubit.state.jenisFilter, isNull);
    });

    test('memancarkan loading sebelum success', () async {
      final cubit = TransactionCubit(
        transactionRepository: FakeTransactionRepository(),
      );
      final statuses = <TransactionStatus>[];
      final sub = cubit.stream.listen((s) => statuses.add(s.status));

      await cubit.load();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(statuses, [TransactionStatus.loading, TransactionStatus.success]);
    });

    test('daftar kosong tetap success dan menandai isEmpty', () async {
      final cubit = TransactionCubit(
        transactionRepository: FakeTransactionRepository(transactions: []),
      );

      await cubit.load();

      expect(cubit.state.status, TransactionStatus.success);
      expect(cubit.state.isEmpty, isTrue);
      expect(cubit.state.totalIncome, 0);
      expect(cubit.state.totalExpense, 0);
    });

    test('kegagalan jaringan menjadi failure + error', () async {
      final cubit = TransactionCubit(
        transactionRepository: FakeTransactionRepository(
          fetchError: kNetworkError,
        ),
      );

      await cubit.load();

      expect(cubit.state.status, TransactionStatus.failure);
      expect(cubit.state.hasError, isTrue);
      expect(cubit.state.error?.type, ApiErrorType.network);
    });

    test('401 ditandai sessionExpired', () async {
      final cubit = TransactionCubit(
        transactionRepository: FakeTransactionRepository(
          fetchError: kUnauthorizedError,
        ),
      );

      await cubit.load();

      expect(cubit.state.error?.sessionExpired, isTrue);
      expect(cubit.state.error?.statusCode, 401);
    });

    test('reload memakai filter yang sedang aktif', () async {
      final repo = FakeTransactionRepository();
      final cubit = TransactionCubit(transactionRepository: repo);
      await cubit.load(targetMonth: '2024-10', jenis: TransactionType.expense);

      repo.lastTargetMonth = null;
      repo.lastJenis = null;
      await cubit.reload();

      expect(repo.lastTargetMonth, '2024-10');
      expect(repo.lastJenis, TransactionType.expense);
    });
  });

  group('TransactionCubit.create', () {
    test('berhasil menyimpan lalu memuat ulang daftar', () async {
      final repo = FakeTransactionRepository();
      final cubit = TransactionCubit(transactionRepository: repo);
      await cubit.load();
      final before = cubit.state.transactions.length;

      final created = await cubit.create(
        FakeModels.transaction(id: 77, kategori: 'Transportasi'),
      );

      expect(created, isNotNull);
      expect(created!.kategori, 'Transportasi');
      expect(repo.createCalls, 1);
      expect(repo.fetchCalls, 2);
      expect(cubit.state.transactions, hasLength(before + 1));
      expect(cubit.state.isSubmitting, isFalse);
      expect(cubit.state.error, isNull);
    });

    test('memancarkan sinyal created ke pendengar', () async {
      final notifier = TransactionChangeNotifier();
      addTearDown(notifier.dispose);
      final events = <TransactionChange>[];
      final sub = notifier.stream.listen(events.add);

      final cubit = TransactionCubit(
        transactionRepository: FakeTransactionRepository(),
        changeNotifier: notifier,
      );
      await cubit.create(FakeModels.transaction(id: 42));

      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(events, hasLength(1));
      expect(events.single.kind, TransactionChangeKind.created);
      expect(events.single.transactionId, 42);
    });

    test('gagal validasi tidak memancarkan sinyal', () async {
      final notifier = TransactionChangeNotifier();
      addTearDown(notifier.dispose);
      final events = <TransactionChange>[];
      final sub = notifier.stream.listen(events.add);

      final cubit = TransactionCubit(
        transactionRepository: FakeTransactionRepository(
          createError: kValidationError,
        ),
        changeNotifier: notifier,
      );
      final created = await cubit.create(FakeModels.transaction());

      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(created, isNull);
      expect(events, isEmpty);
      expect(cubit.state.error?.type, ApiErrorType.validation);
      expect(cubit.state.isSubmitting, isFalse);
    });

    test('operasi tulis kedua diabaikan selama masih submitting', () async {
      final repo = FakeTransactionRepository();
      final cubit = TransactionCubit(transactionRepository: repo);

      final first = cubit.create(FakeModels.transaction(id: 1));
      final second = cubit.create(FakeModels.transaction(id: 2));
      await Future.wait([first, second]);

      expect(repo.createCalls, 1);
    });
  });

  group('TransactionCubit.update', () {
    test('berhasil mengubah lalu memancarkan sinyal updated', () async {
      final notifier = TransactionChangeNotifier();
      addTearDown(notifier.dispose);
      final events = <TransactionChange>[];
      final sub = notifier.stream.listen(events.add);

      final repo = FakeTransactionRepository();
      final cubit = TransactionCubit(
        transactionRepository: repo,
        changeNotifier: notifier,
      );
      await cubit.load();

      final updated = await cubit.update(10, nominal: 25000);

      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(updated, isNotNull);
      expect(updated!.nominal, 25000);
      expect(repo.updateCalls, 1);
      expect(events.single.kind, TransactionChangeKind.updated);
      expect(events.single.transactionId, 10);
      expect(cubit.state.isSubmitting, isFalse);
    });

    test(
      'gagal mengubah menyimpan error dan tidak memancarkan sinyal',
      () async {
        final notifier = TransactionChangeNotifier();
        addTearDown(notifier.dispose);
        final events = <TransactionChange>[];
        final sub = notifier.stream.listen(events.add);

        final cubit = TransactionCubit(
          transactionRepository: FakeTransactionRepository(
            updateError: kNetworkError,
          ),
          changeNotifier: notifier,
        );
        await cubit.load();

        final updated = await cubit.update(10, nominal: 25000);

        await Future<void>.delayed(Duration.zero);
        await sub.cancel();

        expect(updated, isNull);
        expect(events, isEmpty);
        expect(cubit.state.error?.type, ApiErrorType.network);
      },
    );
  });

  group('TransactionCubit.delete', () {
    test('berhasil menghapus lalu memancarkan sinyal deleted', () async {
      final notifier = TransactionChangeNotifier();
      addTearDown(notifier.dispose);
      final events = <TransactionChange>[];
      final sub = notifier.stream.listen(events.add);

      final repo = FakeTransactionRepository();
      final cubit = TransactionCubit(
        transactionRepository: repo,
        changeNotifier: notifier,
      );
      await cubit.load();

      final deleted = await cubit.delete(10);

      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(deleted, isTrue);
      expect(repo.deleteCalls, 1);
      expect(events.single.kind, TransactionChangeKind.deleted);
      expect(events.single.transactionId, 10);
      expect(cubit.state.isSubmitting, isFalse);
    });

    test('404 saat menghapus menyimpan error tanpa sinyal', () async {
      final notifier = TransactionChangeNotifier();
      addTearDown(notifier.dispose);
      final events = <TransactionChange>[];
      final sub = notifier.stream.listen(events.add);

      final cubit = TransactionCubit(
        transactionRepository: FakeTransactionRepository(
          deleteError: const ApiException(
            'Transaksi tidak ditemukan.',
            type: ApiErrorType.notFound,
            statusCode: 404,
          ),
        ),
        changeNotifier: notifier,
      );
      await cubit.load();

      final deleted = await cubit.delete(99);

      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(deleted, isFalse);
      expect(events, isEmpty);
      expect(cubit.state.error?.statusCode, 404);
    });
  });

  group('TransactionCubit.refresh & clearError', () {
    test('refresh memperbarui daftar tanpa status loading', () async {
      final repo = FakeTransactionRepository(transactions: []);
      final cubit = TransactionCubit(transactionRepository: repo);
      await cubit.load();
      expect(cubit.state.isEmpty, isTrue);

      repo.transactions = [
        FakeModels.transaction(id: 1),
        FakeModels.transaction(id: 2),
      ];
      await cubit.refresh();

      expect(cubit.state.status, TransactionStatus.success);
      expect(cubit.state.transactions, hasLength(2));
    });

    test('refresh gagal hanya mencatat error', () async {
      final repo = FakeTransactionRepository();
      final cubit = TransactionCubit(transactionRepository: repo);
      await cubit.load();

      repo.fetchError = kNetworkError;
      await cubit.refresh();

      expect(cubit.state.status, TransactionStatus.success);
      expect(cubit.state.error?.type, ApiErrorType.network);
    });

    test('clearError mengosongkan pesan kesalahan', () async {
      final cubit = TransactionCubit(
        transactionRepository: FakeTransactionRepository(
          fetchError: kNetworkError,
        ),
      );
      await cubit.load();
      expect(cubit.state.error, isNotNull);

      cubit.clearError();

      expect(cubit.state.error, isNull);
    });
  });

  group('TransactionChangeNotifier', () {
    test('tidak melempar saat notify dipanggil setelah dispose', () async {
      final notifier = TransactionChangeNotifier();
      await notifier.dispose();

      expect(
        () => notifier.notify(
          const TransactionChange(kind: TransactionChangeKind.created),
        ),
        returnsNormally,
      );
    });
  });
}
