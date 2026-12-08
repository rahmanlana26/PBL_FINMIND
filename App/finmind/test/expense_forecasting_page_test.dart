import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/theme/app_theme.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/presentation/bloc/budget/budget_change.dart';
import 'package:finmind/presentation/bloc/ml/ml_cubit.dart';
import 'package:finmind/presentation/bloc/ml/ml_state.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';
import 'package:finmind/presentation/forecasting/pages/expense_forecasting_page.dart';

import 'support/fake_repositories.dart';

void main() {
  /// Membangun halaman dengan `MlCubit` asli di atas `FakeMlRepository`.
  Future<MlCubit> pumpPage(
    WidgetTester tester, {
    FakeMlRepository? repository,
    TransactionChangeNotifier? transactionNotifier,
    BudgetChangeNotifier? budgetNotifier,
    bool settle = true,
  }) async {
    await tester.binding.setSurfaceSize(const Size(390, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final cubit = MlCubit(
      mlRepository: repository ?? FakeMlRepository(),
      changeNotifier: transactionNotifier,
      budgetChangeNotifier: budgetNotifier,
    );
    addTearDown(cubit.close);

    await tester.pumpWidget(
      BlocProvider<MlCubit>.value(
        value: cubit,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(390, 1400)),
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const ExpenseForecastingPage(),
          ),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
    return cubit;
  }

  /// Menggulir [finder] ke area terlihat (daftar halaman bersifat lazy).
  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  group('ExpenseForecastingPage pemuatan awal', () {
    testWidgets('menampilkan loading saat snapshot dimuat', (tester) async {
      final repository = FakeMlRepository()..fetchGate = Completer<void>();
      await pumpPage(tester, repository: repository, settle: false);
      await tester.pump();
      await tester.pump();

      expect(find.text('Memuat prediksi'), findsOneWidget);
      expect(repository.fetchCalls, 1);

      repository.fetchGate!.complete();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('forecast-summary-card')),
        findsOneWidget,
      );
    });

    testWidgets('memuat snapshot periode bulan berjalan sekali saja', (
      tester,
    ) async {
      final repository = FakeMlRepository();
      await pumpPage(tester, repository: repository);

      expect(repository.fetchCalls, 1);
      expect(repository.predictCalls, 0);
      expect(repository.lastPeriodeBulan, isNotNull);
    });

    testWidgets('rebuild tidak memicu request berulang', (tester) async {
      final repository = FakeMlRepository();
      final cubit = await pumpPage(tester, repository: repository);
      expect(repository.fetchCalls, 1);

      // Emisi state baru memaksa halaman membangun ulang.
      cubit.emit(cubit.state.copyWith(targetMonth: cubit.state.targetMonth));
      await tester.pumpAndSettle();

      expect(repository.fetchCalls, 1);
      expect(repository.predictCalls, 0);
    });

    testWidgets('angka prediksi tampil setelah berhasil dimuat', (
      tester,
    ) async {
      await pumpPage(tester);

      expect(
        find.byKey(const ValueKey('forecast-summary-card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('forecast-monthly-budget-value')),
        findsOneWidget,
      );
      expect(find.text('Rp 2.000.000'), findsWidgets);
      expect(find.text('Rp 1.350.000'), findsWidgets);
    });

    testWidgets('error state menampilkan pesan dan tombol coba lagi', (
      tester,
    ) async {
      final repository = FakeMlRepository(fetchError: kNetworkError);
      await pumpPage(tester, repository: repository);

      expect(find.text('Prediksi belum bisa dimuat'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
      expect(find.byKey(const ValueKey('forecast-summary-card')), findsNothing);
    });

    testWidgets('tombol coba lagi memuat ulang snapshot', (tester) async {
      final repository = FakeMlRepository(fetchError: kNetworkError);
      await pumpPage(tester, repository: repository);
      expect(repository.fetchCalls, 1);

      repository.fetchError = null;
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(repository.fetchCalls, 2);
      expect(
        find.byKey(const ValueKey('forecast-summary-card')),
        findsOneWidget,
      );
    });

    testWidgets('empty state muncul saat tidak ada prediksi', (tester) async {
      final cubit = await pumpPage(tester);
      // Kembalikan cubit ke keadaan sukses tanpa prediksi.
      cubit.emit(const MlState(status: MlStatus.success));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('forecast-empty-state')),
        findsOneWidget,
      );
      expect(find.textContaining('Belum ada prediksi'), findsOneWidget);
    });
  });

  group('ExpenseForecastingPage prediksi bulanan & tujuh hari', () {
    testWidgets('prediksi bulanan dan sisa nyata ditampilkan terpisah', (
      tester,
    ) async {
      await pumpPage(tester);

      expect(
        find.byKey(const ValueKey('forecast-ml-predicted-row')),
        findsOneWidget,
      );
      expect(find.text('Rp 1.500.000'), findsWidgets);
      expect(
        find.byKey(const ValueKey('forecast-projected-balance-row')),
        findsOneWidget,
      );
      expect(find.text('Rp 2.300.000'), findsWidgets);
      // Sisa nyata berbeda dari proyeksi saldo akhir.
      expect(
        find.byKey(const ValueKey('forecast-remaining-row')),
        findsOneWidget,
      );
      expect(find.text('Rp 650.000'), findsWidgets);
      expect(find.text('Sisa anggaran nyata'), findsOneWidget);
    });

    testWidgets('total 7 hari ditampilkan tanpa rincian harian', (
      tester,
    ) async {
      final repository = FakeMlRepository();
      await pumpPage(tester, repository: repository);
      await reveal(
        tester,
        find.byKey(const ValueKey('forecast-seven-day-total')),
      );

      expect(find.text('Rp 900.000'), findsWidgets);
      expect(find.text('Estimasi 7 Hari ke Depan'), findsOneWidget);
      // Tidak ada lagi prediksi harian Senin–Minggu.
      for (final day in ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat']) {
        expect(find.text(day), findsNothing);
      }
      expect(find.text('Sabtu'), findsNothing);
      expect(find.text('Minggu'), findsNothing);
      expect(find.textContaining('Prediksi Harian'), findsNothing);
    });

    testWidgets('lower bound dan upper bound ditampilkan sebagai rentang', (
      tester,
    ) async {
      await pumpPage(tester);
      await reveal(
        tester,
        find.byKey(const ValueKey('forecast-seven-day-interval-row')),
      );

      expect(find.text('Rp 800.000 – Rp 1.100.000'), findsOneWidget);
      expect(find.text('Rentang estimasi'), findsOneWidget);
      expect(find.textContaining('toleransi ± Rp 150.000'), findsOneWidget);
    });

    testWidgets('tanpa batas interval menampilkan penjelasan', (tester) async {
      final repository = FakeMlRepository(
        prediction: FakeModels.mlPrediction(
          lowerBound: null,
          upperBound: null,
          tolerance: null,
        ),
      );
      await pumpPage(tester, repository: repository);
      await reveal(
        tester,
        find.byKey(const ValueKey('forecast-seven-day-no-interval')),
      );

      expect(
        find.byKey(const ValueKey('forecast-seven-day-no-interval')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('forecast-seven-day-interval-row')),
        findsNothing,
      );
    });

    testWidgets('laju mingguan dan deviasi ditampilkan', (tester) async {
      await pumpPage(tester);
      await reveal(
        tester,
        find.byKey(const ValueKey('forecast-weekly-pace-row')),
      );

      expect(find.text('Rp 960.000'), findsOneWidget);
      expect(find.text('Laju 7 hari terakhir'), findsOneWidget);
      expect(find.text('Deviasi -6.0%'), findsOneWidget);
      expect(find.text('normal'), findsOneWidget);
    });

    testWidgets('breakdown kategori berbentuk list ditampilkan', (
      tester,
    ) async {
      final repository = FakeMlRepository(
        prediction: FakeModels.mlPrediction(
          categoryPredictions: FakeModels.mlCategoryPredictions(),
        ),
      );
      await pumpPage(tester, repository: repository);
      await reveal(
        tester,
        find.byKey(const ValueKey('forecast-category-row-Hiburan')),
      );

      expect(find.text('Analisis Kategori'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('forecast-category-row-Makanan & Minuman')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('forecast-category-row-Transportasi')),
        findsOneWidget,
      );
      expect(find.text('Rp 600.000'), findsOneWidget);
      expect(find.textContaining('44.4%'), findsOneWidget);
      expect(find.textContaining('Total estimasi kategori'), findsOneWidget);
    });

    testWidgets('kategori kosong menampilkan keterangan', (tester) async {
      await pumpPage(tester);
      await reveal(
        tester,
        find.byKey(const ValueKey('forecast-category-empty')),
      );

      expect(
        find.byKey(const ValueKey('forecast-category-empty')),
        findsOneWidget,
      );
    });
  });

  group('ExpenseForecastingPage status model', () {
    testWidgets('ModelStatus OK menampilkan proyeksi lengkap', (tester) async {
      await pumpPage(tester);

      expect(find.text('Model aktif'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('forecast-model-message')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('forecast-projection-unavailable')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('forecast-ml-predicted-row')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('forecast-seven-day-total')),
        findsOneWidget,
      );
    });

    testWidgets('INSUFFICIENT_HISTORY menjelaskan riwayat belum cukup', (
      tester,
    ) async {
      final repository = FakeMlRepository(
        prediction: FakeModels.mlPrediction(
          modelStatus: ModelStatus.insufficientHistory,
          projected7dExpense: null,
          lowerBound: null,
          upperBound: null,
        ),
      );
      await pumpPage(tester, repository: repository);

      expect(find.text('Riwayat belum cukup'), findsWidgets);
      expect(
        find.byKey(const ValueKey('forecast-model-message')),
        findsOneWidget,
      );
      expect(find.textContaining('28 hari'), findsWidgets);
      // Tidak ada angka prediksi yang disajikan sebagai hasil model.
      expect(
        find.byKey(const ValueKey('forecast-projection-unavailable')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('forecast-ml-predicted-row')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('forecast-seven-day-total')),
        findsNothing,
      );
      expect(find.text('Rp 1.500.000'), findsNothing);
      expect(find.text('Rp 900.000'), findsNothing);
    });

    testWidgets('ML_UNAVAILABLE menjelaskan layanan tidak tersedia', (
      tester,
    ) async {
      final repository = FakeMlRepository(
        prediction: FakeModels.mlPrediction(
          modelStatus: ModelStatus.unavailable,
        ),
      );
      await pumpPage(tester, repository: repository);

      expect(find.text('Model tidak tersedia'), findsWidgets);
      expect(
        find.textContaining('Layanan prediksi tidak dapat dihubungi'),
        findsWidgets,
      );
      expect(
        find.byKey(const ValueKey('forecast-ml-predicted-row')),
        findsNothing,
      );
    });

    testWidgets('ML_DISABLED menjelaskan fitur dinonaktifkan', (tester) async {
      final repository = FakeMlRepository(
        prediction: FakeModels.mlPrediction(modelStatus: ModelStatus.disabled),
      );
      await pumpPage(tester, repository: repository);

      expect(find.text('Model dinonaktifkan'), findsWidgets);
      expect(
        find.textContaining('dinonaktifkan oleh administrator'),
        findsWidgets,
      );
      expect(
        find.byKey(const ValueKey('forecast-ml-predicted-row')),
        findsNothing,
      );
    });

    testWidgets('ML_INVALID_INPUT menjelaskan data belum valid', (
      tester,
    ) async {
      final repository = FakeMlRepository(
        prediction: FakeModels.mlPrediction(
          modelStatus: ModelStatus.invalidInput,
        ),
      );
      await pumpPage(tester, repository: repository);

      expect(find.text('Data belum valid'), findsWidgets);
      expect(
        find.textContaining('belum memenuhi syarat untuk diprediksi'),
        findsWidgets,
      );
      expect(
        find.byKey(const ValueKey('forecast-ml-predicted-row')),
        findsNothing,
      );
    });
  });

  group('ExpenseForecastingPage prediction_state', () {
    testWidgets('never memberi tahu belum ada hasil prediksi', (tester) async {
      final repository = FakeMlRepository(
        prediction: FakeModels.mlPrediction(
          predictionState: PredictionState.never,
        ),
      );
      await pumpPage(tester, repository: repository);

      expect(
        find.byKey(const ValueKey('forecast-never-message')),
        findsOneWidget,
      );
      expect(find.text('Status prediksi: Belum ada prediksi'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('forecast-stale-disclaimer')),
        findsNothing,
      );
    });

    testWidgets('fresh tidak menampilkan disclaimer usang', (tester) async {
      await pumpPage(tester);

      expect(find.text('Status prediksi: Terbaru'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('forecast-stale-disclaimer')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('forecast-never-message')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('forecast-ml-predicted-row')),
        findsOneWidget,
      );
    });

    testWidgets('stale wajib menampilkan disclaimer dan menyembunyikan angka', (
      tester,
    ) async {
      final repository = FakeMlRepository(
        prediction: FakeModels.mlPrediction(
          predictionState: PredictionState.stale,
        ),
      );
      await pumpPage(tester, repository: repository);

      expect(find.text('Status prediksi: Perlu diperbarui'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('forecast-stale-disclaimer')),
        findsOneWidget,
      );
      expect(find.textContaining('usang'), findsWidgets);
      expect(
        find.byKey(const ValueKey('forecast-projection-unavailable')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('forecast-ml-predicted-row')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('forecast-seven-day-total')),
        findsNothing,
      );
    });

    testWidgets('usage_warning ditampilkan bila tersedia', (tester) async {
      final repository = FakeMlRepository(
        prediction: FakeModels.mlPrediction(
          usageWarning: 'ml_beats_baseline=false',
        ),
      );
      await pumpPage(tester, repository: repository);

      expect(
        find.byKey(const ValueKey('forecast-usage-warning')),
        findsOneWidget,
      );
      expect(find.text('ml_beats_baseline=false'), findsOneWidget);
    });

    testWidgets('tanpa usage_warning tidak ada peringatan', (tester) async {
      await pumpPage(tester);

      expect(
        find.byKey(const ValueKey('forecast-usage-warning')),
        findsNothing,
      );
    });
  });

  group('ExpenseForecastingPage pemilihan periode', () {
    testWidgets('pemilih bulan tampil dengan periode aktif', (tester) async {
      final cubit = await pumpPage(tester);

      expect(
        find.byKey(const ValueKey('forecast-month-picker')),
        findsOneWidget,
      );
      expect(find.text('Expense Forecasting'), findsWidgets);
      expect(cubit.state.targetMonth, isNotNull);
    });

    testWidgets('memilih periode memuat snapshot periode tersebut', (
      tester,
    ) async {
      final repository = FakeMlRepository();
      final cubit = await pumpPage(tester, repository: repository);
      expect(repository.fetchCalls, 1);
      final active = cubit.state.targetMonth;

      // Menu minimal memuat bulan berjalan dan periode aktif.
      await tester.tap(find.byKey(const ValueKey('forecast-month-picker')));
      await tester.pumpAndSettle();

      final items = find.byType(PopupMenuItem<String>);
      expect(items, findsWidgets);
      final values = tester
          .widgetList<PopupMenuItem<String>>(items)
          .map((e) => e.value!)
          .toList();

      // Tutup menu tanpa memilih apa pun agar state tetap konsisten.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(repository.fetchCalls, 1);

      // Memuat periode lain lewat cubit (jalur yang sama dengan menu).
      final other = values.firstWhere(
        (value) => value != active,
        orElse: () => '2024-09',
      );
      await cubit.loadSaved(other);
      await tester.pumpAndSettle();

      expect(repository.fetchCalls, 2);
      expect(repository.lastPeriodeBulan, other);
      expect(repository.predictCalls, 0);
    });
  });

  group('ExpenseForecastingPage tombol jalankan prediksi', () {
    testWidgets('tombol tersedia dan tidak memanggil POST otomatis', (
      tester,
    ) async {
      final repository = FakeMlRepository();
      await pumpPage(tester, repository: repository);
      await reveal(tester, find.byKey(const ValueKey('forecast-run-button')));

      expect(find.text('Jalankan Prediksi'), findsOneWidget);
      expect(repository.predictCalls, 0);
      expect(find.byKey(const ValueKey('forecast-run-hint')), findsOneWidget);
    });

    testWidgets('menekan tombol menjalankan POST dengan periode aktif', (
      tester,
    ) async {
      final repository = FakeMlRepository();
      final cubit = await pumpPage(tester, repository: repository);
      await reveal(tester, find.byKey(const ValueKey('forecast-run-button')));

      await tester.tap(find.byKey(const ValueKey('forecast-run-button')));
      await tester.pumpAndSettle();

      expect(repository.predictCalls, 1);
      expect(repository.lastTargetMonth, cubit.state.targetMonth);
      expect(find.textContaining('berhasil diperbarui'), findsOneWidget);
    });

    testWidgets('menampilkan loading dan mencegah double submission', (
      tester,
    ) async {
      final repository = FakeMlRepository()..predictGate = Completer<void>();
      await pumpPage(tester, repository: repository);
      await reveal(tester, find.byKey(const ValueKey('forecast-run-button')));

      await tester.tap(find.byKey(const ValueKey('forecast-run-button')));
      await tester.pump();
      await tester.pump();

      expect(
        find.byKey(const ValueKey('forecast-predicting-indicator')),
        findsOneWidget,
      );
      expect(find.text('Menjalankan prediksi...'), findsOneWidget);

      // Ketukan kedua diabaikan karena tombol nonaktif.
      await tester.tap(
        find.byKey(const ValueKey('forecast-run-button')),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(repository.predictCalls, 1);

      repository.predictGate!.complete();
      await tester.pumpAndSettle();

      expect(repository.predictCalls, 1);
      expect(
        find.byKey(const ValueKey('forecast-predicting-indicator')),
        findsNothing,
      );
    });

    testWidgets('kegagalan POST menampilkan pesan galat', (tester) async {
      final repository = FakeMlRepository();
      await pumpPage(tester, repository: repository);
      await reveal(tester, find.byKey(const ValueKey('forecast-run-button')));

      repository.predictError = kNetworkError;
      await tester.tap(find.byKey(const ValueKey('forecast-run-button')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Gagal menghubungi server'), findsWidgets);
    });

    testWidgets('timeout prediksi dipulihkan tanpa mengunci tombol', (
      tester,
    ) async {
      final repository = FakeMlRepository(
        predictError: const ApiException(
          'Permintaan melebihi batas waktu.',
          type: ApiErrorType.timeout,
        ),
      );
      await pumpPage(tester, repository: repository);
      await reveal(tester, find.byKey(const ValueKey('forecast-run-button')));

      await tester.tap(find.byKey(const ValueKey('forecast-run-button')));
      await tester.pumpAndSettle();

      expect(find.textContaining('batas waktu'), findsWidgets);
      expect(find.text('Jalankan Prediksi'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('forecast-predicting-indicator')),
        findsNothing,
      );
      expect(repository.predictCalls, 1);
    });

    testWidgets('snapshot stale memakai label Perbarui Prediksi', (
      tester,
    ) async {
      final repository = FakeMlRepository(
        prediction: FakeModels.mlPrediction(
          predictionState: PredictionState.stale,
        ),
      );
      await pumpPage(tester, repository: repository);
      await reveal(tester, find.byKey(const ValueKey('forecast-run-button')));

      expect(find.text('Perbarui Prediksi'), findsOneWidget);
    });
  });
}
