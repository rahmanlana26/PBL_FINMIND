import 'package:finmind/core/utils/date_period.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/presentation/bloc/budget/budget_change.dart';
import 'package:finmind/presentation/bloc/ml/ml_cubit.dart';
import 'package:finmind/presentation/bloc/ml/ml_state.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';

import 'support/fake_repositories.dart';

void main() {
  group('MlCubit.loadPrediction', () {
    test('state awal adalah initial tanpa prediksi', () {
      final cubit = MlCubit(mlRepository: FakeMlRepository());

      expect(cubit.state.status, MlStatus.initial);
      expect(cubit.state.prediction, isNull);
      expect(cubit.state.canShowProjection, isFalse);
      expect(cubit.state.modelStatus, ModelStatus.unknown);
      expect(cubit.listensToTransactionChanges, isFalse);
    });

    test('memuat prediksi dan mengekspos angka turunan', () async {
      final cubit = MlCubit(mlRepository: FakeMlRepository());

      await cubit.loadPrediction(targetMonth: '2024-10');

      expect(cubit.state.status, MlStatus.success);
      expect(cubit.state.hasData, isTrue);
      expect(cubit.state.canShowProjection, isTrue);
      expect(cubit.state.modelStatus, ModelStatus.ok);
      expect(cubit.state.modelMessage, isNull);
      expect(cubit.state.monthlyBudget, 2000000);
      expect(cubit.state.currentExpense, 1350000);
      expect(cubit.state.predictedExpense, 1500000);
      expect(cubit.state.riskStatus, RiskStatus.safe);
      expect(cubit.state.needsMoreHistory, isFalse);
    });

    test('memancarkan loading sebelum success', () async {
      final cubit = MlCubit(mlRepository: FakeMlRepository());
      final statuses = <MlStatus>[];
      final sub = cubit.stream.listen((s) => statuses.add(s.status));

      await cubit.loadPrediction();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(statuses, [MlStatus.loading, MlStatus.success]);
    });

    test(
      'tanpa targetMonth memakai bulan berjalan lewat GET snapshot',
      () async {
        final repo = FakeMlRepository();
        final cubit = MlCubit(mlRepository: repo);

        await cubit.loadPrediction();

        expect(repo.predictCalls, 0);
        expect(repo.fetchCalls, 1);
        expect(repo.lastTargetMonth, isNull);
        expect(cubit.state.targetMonth, DatePeriod.currentApiMonth());
      },
    );

    test('kegagalan jaringan menjadi failure + error', () async {
      final cubit = MlCubit(
        mlRepository: FakeMlRepository(fetchError: kNetworkError),
      );

      await cubit.loadPrediction();

      expect(cubit.state.status, MlStatus.failure);
      expect(cubit.state.hasError, isTrue);
      expect(cubit.state.prediction, isNull);
      expect(cubit.state.error?.type, ApiErrorType.network);
    });

    test('401 ditandai sessionExpired', () async {
      final cubit = MlCubit(
        mlRepository: FakeMlRepository(fetchError: kUnauthorizedError),
      );

      await cubit.loadPrediction();

      expect(cubit.state.error?.sessionExpired, isTrue);
      expect(cubit.state.error?.statusCode, 401);
    });

    test('model tidak tersedia tidak boleh menampilkan proyeksi', () async {
      final cubit = MlCubit(
        mlRepository: FakeMlRepository(
          prediction: FakeModels.mlPrediction(
            modelStatus: ModelStatus.insufficientHistory,
          ),
        ),
      );

      await cubit.loadPrediction();

      expect(cubit.state.canShowProjection, isFalse);
      expect(cubit.state.modelStatus, ModelStatus.insufficientHistory);
      expect(cubit.state.modelMessage, isNotNull);
      expect(cubit.state.needsMoreHistory, isTrue);
    });
  });

  group('MlCubit.loadSaved', () {
    test('membaca snapshot tersimpan untuk periode tertentu', () async {
      final repo = FakeMlRepository();
      final cubit = MlCubit(mlRepository: repo);

      await cubit.loadSaved('2024-09');

      expect(repo.fetchCalls, 1);
      expect(repo.predictCalls, 0);
      expect(repo.lastPeriodeBulan, '2024-09');
      expect(cubit.state.status, MlStatus.success);
      expect(cubit.state.targetMonth, '2024-09');
      expect(cubit.state.prediction?.periodeBulan, '2024-09');
    });

    test('gagal membaca snapshot menjadi failure', () async {
      final cubit = MlCubit(
        mlRepository: FakeMlRepository(fetchError: kNetworkError),
      );

      await cubit.loadSaved('2024-09');

      expect(cubit.state.status, MlStatus.failure);
      expect(cubit.state.error?.type, ApiErrorType.network);
    });
  });

  group('MlCubit.predict', () {
    test('menjalankan perhitungan ulang dan mengembalikan prediksi', () async {
      final repo = FakeMlRepository();
      final cubit = MlCubit(mlRepository: repo);

      final prediction = await cubit.predict(targetMonth: '2024-10');

      expect(prediction, isNotNull);
      expect(repo.predictCalls, 1);
      expect(cubit.state.status, MlStatus.success);
      expect(cubit.state.isPredicting, isFalse);
      expect(cubit.state.targetMonth, '2024-10');
    });

    test('memancarkan isPredicting true selama proses', () async {
      final cubit = MlCubit(mlRepository: FakeMlRepository());
      final flags = <bool>[];
      final sub = cubit.stream.listen((s) => flags.add(s.isPredicting));

      await cubit.predict();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(flags.first, isTrue);
      expect(flags.last, isFalse);
    });

    test('gagal menghitung menyimpan error dan mengembalikan null', () async {
      final cubit = MlCubit(
        mlRepository: FakeMlRepository(predictError: kValidationError),
      );

      final prediction = await cubit.predict();

      expect(prediction, isNull);
      expect(cubit.state.error?.type, ApiErrorType.validation);
      expect(cubit.state.isPredicting, isFalse);
    });

    test('panggilan predict kedua diabaikan selama masih berjalan', () async {
      final repo = FakeMlRepository();
      final cubit = MlCubit(mlRepository: repo);

      final first = cubit.predict();
      final second = cubit.predict();
      await Future.wait([first, second]);

      expect(repo.predictCalls, 1);
    });
  });

  group('MlCubit.refresh & auto-refresh', () {
    test('refresh tanpa periode membaca snapshot', () async {
      final repo = FakeMlRepository();
      final cubit = MlCubit(mlRepository: repo);
      await cubit.loadPrediction();

      await cubit.refresh();

      expect(repo.fetchCalls, 2);
      expect(repo.predictCalls, 0);
    });

    test('refresh dengan periode memakai snapshot tersimpan', () async {
      final repo = FakeMlRepository();
      final cubit = MlCubit(mlRepository: repo);
      await cubit.loadSaved('2024-10');
      expect(repo.fetchCalls, 1);

      await cubit.refresh();

      expect(repo.fetchCalls, 2);
      expect(repo.predictCalls, 0);
    });

    test('refresh gagal hanya mencatat error', () async {
      final repo = FakeMlRepository();
      final cubit = MlCubit(mlRepository: repo);
      await cubit.loadPrediction();

      repo.fetchError = kNetworkError;
      await cubit.refresh();

      expect(cubit.state.status, MlStatus.success);
      expect(cubit.state.error?.type, ApiErrorType.network);
    });

    test('memuat ulang snapshot setelah transaksi berubah', () async {
      final notifier = TransactionChangeNotifier();
      addTearDown(notifier.dispose);
      final repo = FakeMlRepository();
      final cubit = MlCubit(mlRepository: repo, changeNotifier: notifier);
      addTearDown(cubit.close);
      await cubit.loadPrediction();
      expect(repo.fetchCalls, 1);

      notifier.notify(
        const TransactionChange(kind: TransactionChangeKind.updated),
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(repo.fetchCalls, 2);
    });

    test('tidak memuat ulang bila prediksi belum pernah dimuat', () async {
      final notifier = TransactionChangeNotifier();
      addTearDown(notifier.dispose);
      final repo = FakeMlRepository();
      final cubit = MlCubit(mlRepository: repo, changeNotifier: notifier);
      addTearDown(cubit.close);

      notifier.notify(
        const TransactionChange(kind: TransactionChangeKind.created),
      );
      await Future<void>.delayed(Duration.zero);

      expect(repo.predictCalls, 0);
      expect(cubit.state.status, MlStatus.initial);
    });

    test('close() melepas langganan perubahan transaksi', () async {
      final notifier = TransactionChangeNotifier();
      addTearDown(notifier.dispose);
      final repo = FakeMlRepository();
      final cubit = MlCubit(mlRepository: repo, changeNotifier: notifier);
      await cubit.loadPrediction();

      await cubit.close();
      expect(cubit.listensToTransactionChanges, isFalse);

      notifier.notify(
        const TransactionChange(kind: TransactionChangeKind.deleted),
      );
      await Future<void>.delayed(Duration.zero);

      expect(repo.fetchCalls, 1);
    });

    test('clearError mengosongkan pesan kesalahan', () async {
      final cubit = MlCubit(
        mlRepository: FakeMlRepository(fetchError: kNetworkError),
      );
      await cubit.loadPrediction();
      expect(cubit.state.error, isNotNull);

      cubit.clearError();

      expect(cubit.state.error, isNull);
    });
  });

  group('MlCubit sinkronisasi anggaran', () {
    test('mendengarkan perubahan anggaran bila notifier diberikan', () {
      final budgetNotifier = BudgetChangeNotifier();
      addTearDown(budgetNotifier.dispose);
      final cubit = MlCubit(
        mlRepository: FakeMlRepository(),
        budgetChangeNotifier: budgetNotifier,
      );
      addTearDown(cubit.close);

      expect(cubit.listensToBudgetChanges, isTrue);
      expect(cubit.listensToTransactionChanges, isFalse);
    });

    test('memuat ulang snapshot setelah anggaran berubah', () async {
      final budgetNotifier = BudgetChangeNotifier();
      addTearDown(budgetNotifier.dispose);
      final repo = FakeMlRepository();
      final cubit = MlCubit(
        mlRepository: repo,
        budgetChangeNotifier: budgetNotifier,
      );
      addTearDown(cubit.close);
      await cubit.loadSaved('2024-10');
      expect(repo.fetchCalls, 1);

      budgetNotifier.notify(
        const BudgetChange(
          kind: BudgetChangeKind.updated,
          periodeBulan: '2024-10',
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(repo.fetchCalls, 2);
      expect(repo.lastPeriodeBulan, '2024-10');
    });

    test('anggaran dibuat juga memicu penyegaran', () async {
      final budgetNotifier = BudgetChangeNotifier();
      addTearDown(budgetNotifier.dispose);
      final repo = FakeMlRepository();
      final cubit = MlCubit(
        mlRepository: repo,
        budgetChangeNotifier: budgetNotifier,
      );
      addTearDown(cubit.close);
      await cubit.loadSaved('2024-10');

      budgetNotifier.notify(
        const BudgetChange(
          kind: BudgetChangeKind.created,
          periodeBulan: '2024-10',
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(repo.fetchCalls, 2);
    });

    test('tidak memuat ulang saat prediksi masih initial', () async {
      final budgetNotifier = BudgetChangeNotifier();
      addTearDown(budgetNotifier.dispose);
      final repo = FakeMlRepository();
      final cubit = MlCubit(
        mlRepository: repo,
        budgetChangeNotifier: budgetNotifier,
      );
      addTearDown(cubit.close);

      budgetNotifier.notify(const BudgetChange(kind: BudgetChangeKind.updated));
      await Future<void>.delayed(Duration.zero);

      expect(repo.fetchCalls, 0);
      expect(repo.predictCalls, 0);
      expect(cubit.state.status, MlStatus.initial);
    });

    test('close() melepas langganan perubahan anggaran', () async {
      final budgetNotifier = BudgetChangeNotifier();
      addTearDown(budgetNotifier.dispose);
      final repo = FakeMlRepository();
      final cubit = MlCubit(
        mlRepository: repo,
        budgetChangeNotifier: budgetNotifier,
      );
      await cubit.loadSaved('2024-10');

      await cubit.close();
      expect(cubit.listensToBudgetChanges, isFalse);
      expect(cubit.listensToTransactionChanges, isFalse);

      budgetNotifier.notify(const BudgetChange(kind: BudgetChangeKind.updated));
      await Future<void>.delayed(Duration.zero);

      expect(repo.fetchCalls, 1);
    });

    test('transaksi dan anggaran berubah tidak memicu request ganda', () async {
      final transactionNotifier = TransactionChangeNotifier();
      final budgetNotifier = BudgetChangeNotifier();
      addTearDown(transactionNotifier.dispose);
      addTearDown(budgetNotifier.dispose);
      final repo = FakeMlRepository();
      final cubit = MlCubit(
        mlRepository: repo,
        changeNotifier: transactionNotifier,
        budgetChangeNotifier: budgetNotifier,
      );
      addTearDown(cubit.close);
      await cubit.loadSaved('2024-10');
      expect(repo.fetchCalls, 1);

      // Satu perubahan transaksi + satu perubahan anggaran = dua penyegaran
      // terpisah, bukan empat (satu per notifier per arah).
      transactionNotifier.notify(
        const TransactionChange(kind: TransactionChangeKind.updated),
      );
      await Future<void>.delayed(Duration.zero);
      expect(repo.fetchCalls, 2);

      budgetNotifier.notify(const BudgetChange(kind: BudgetChangeKind.updated));
      await Future<void>.delayed(Duration.zero);

      expect(repo.fetchCalls, 3);
      expect(repo.predictCalls, 0);
    });
  });
}
