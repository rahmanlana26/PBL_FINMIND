import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/common/widgets/category_picker.dart';
import 'package:finmind/core/configs/theme/app_theme.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/category.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/presentation/bloc/budget/budget_cubit.dart';
import 'package:finmind/presentation/bloc/category/category_cubit.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:finmind/presentation/bloc/ml/ml_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_cubit.dart';
import 'package:finmind/presentation/choses_mode/pages/detail_transaksi_page.dart';
import 'package:finmind/presentation/choses_mode/pages/edit_transaksi_page.dart';
import 'package:finmind/presentation/choses_mode/pages/tambah_pemasukan_page.dart';

import 'support/fake_repositories.dart';

/// Tes detail, ubah, hapus transaksi, dan sinkronisasi lewat
/// `TransactionChangeNotifier`.
void main() {
  const kategoriBackend = <Category>[
    Category(
      id: 31,
      nama: 'Makan Harian Kampus',
      jenis: TransactionType.expense,
      ikon: 'restaurant',
      warna: '#3b82f6',
    ),
    Category(
      id: 33,
      nama: 'Uang Saku Orang Tua',
      jenis: TransactionType.income,
      ikon: 'people',
      warna: '#10b981',
    ),
  ];

  Transaction transaksiContoh({
    int id = 10,
    String kategori = 'Makan Harian Kampus',
    double nominal = 18000,
    TransactionType jenis = TransactionType.expense,
    String catatan = 'Makan siang di kantin',
  }) => Transaction(
    id: id,
    userId: 1,
    kategori: kategori,
    nominal: nominal,
    tanggal: DateTime(2024, 10, 29),
    jenis: jenis,
    catatan: catatan,
  );

  Future<void> pumpHalaman(
    WidgetTester tester,
    Widget halaman, {
    required TransactionCubit transactionCubit,
    Size size = const Size(390, 844),
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final categoryCubit = CategoryCubit(
      categoryRepository: FakeCategoryRepository(categories: kategoriBackend),
    );
    addTearDown(categoryCubit.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<CategoryCubit>.value(value: categoryCubit),
          BlocProvider<TransactionCubit>.value(value: transactionCubit),
        ],
        child: MediaQuery(
          data: MediaQueryData(size: size),
          child: MaterialApp(theme: AppTheme.lightTheme, home: halaman),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('Detail transaksi', () {
    testWidgets('menampilkan data dari GET /api/transactions/{id}', (
      tester,
    ) async {
      final repo = FakeTransactionRepository(transactions: [transaksiContoh()]);
      final cubit = TransactionCubit(transactionRepository: repo);
      addTearDown(cubit.close);

      await pumpHalaman(
        tester,
        DetailTransaksiPage(transaksi: transaksiContoh()),
        transactionCubit: cubit,
      );

      expect(repo.fetchByIdCalls, 1);
      expect(find.text('Detail Transaksi'), findsOneWidget);
      expect(find.text('Makan siang di kantin'), findsWidgets);
      expect(find.text('Makan Harian Kampus'), findsWidgets);
      expect(find.text('-Rp 18.000'), findsOneWidget);
      expect(find.text('29 Okt 2024'), findsOneWidget);
      // Jam dan metode pembayaran tidak disediakan backend.
      expect(find.textContaining('QRIS'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('hapus meminta konfirmasi lebih dulu', (tester) async {
      final repo = FakeTransactionRepository(transactions: [transaksiContoh()]);
      final cubit = TransactionCubit(transactionRepository: repo);
      addTearDown(cubit.close);

      await pumpHalaman(
        tester,
        DetailTransaksiPage(transaksi: transaksiContoh()),
        transactionCubit: cubit,
      );

      await tester.tap(find.byKey(DetailTransaksiPage.deleteButtonKey));
      await tester.pumpAndSettle();

      expect(find.text('Hapus Transaksi?'), findsOneWidget);
      // Belum ada penghapusan sebelum dikonfirmasi.
      expect(repo.deleteCalls, 0);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(repo.deleteCalls, 0);
      expect(find.text('Hapus Transaksi?'), findsNothing);
    });

    testWidgets('konfirmasi hapus memanggil DELETE lalu memuat ulang', (
      tester,
    ) async {
      final repo = FakeTransactionRepository(transactions: [transaksiContoh()]);
      final cubit = TransactionCubit(transactionRepository: repo);
      addTearDown(cubit.close);

      await pumpHalaman(
        tester,
        DetailTransaksiPage(transaksi: transaksiContoh()),
        transactionCubit: cubit,
      );
      final callsAwal = repo.fetchCalls;

      await tester.tap(find.byKey(DetailTransaksiPage.deleteButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(DetailTransaksiPage.confirmDeleteKey));
      await tester.pumpAndSettle();

      expect(repo.deleteCalls, 1);
      // Daftar dimuat ulang supaya data terbaru yang tampil.
      expect(repo.fetchCalls, greaterThan(callsAwal));
      expect(cubit.state.transactions, isEmpty);
    });
  });

  group('Ubah transaksi', () {
    testWidgets('menyimpan lewat TransactionCubit.update', (tester) async {
      final repo = FakeTransactionRepository(transactions: [transaksiContoh()]);
      final cubit = TransactionCubit(transactionRepository: repo);
      addTearDown(cubit.close);

      await pumpHalaman(
        tester,
        EditTransaksiPage(transaksi: transaksiContoh()),
        transactionCubit: cubit,
      );

      await tester.enterText(
        find.byKey(EditTransaksiPage.nominalFieldKey),
        '25000',
      );
      await tester.enterText(
        find.byKey(EditTransaksiPage.catatanFieldKey),
        'Makan malam',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(EditTransaksiPage.submitButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(EditTransaksiPage.submitButtonKey));
      await tester.pumpAndSettle();

      expect(repo.updateCalls, 1);
      expect(repo.lastUpdateNominal, 25000);
      expect(repo.lastUpdateCatatan, 'Makan malam');
    });

    testWidgets('menolak nominal nol tanpa memanggil backend', (tester) async {
      final repo = FakeTransactionRepository(transactions: [transaksiContoh()]);
      final cubit = TransactionCubit(transactionRepository: repo);
      addTearDown(cubit.close);

      await pumpHalaman(
        tester,
        EditTransaksiPage(transaksi: transaksiContoh()),
        transactionCubit: cubit,
      );

      await tester.enterText(
        find.byKey(EditTransaksiPage.nominalFieldKey),
        '0',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(EditTransaksiPage.submitButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(EditTransaksiPage.submitButtonKey));
      await tester.pumpAndSettle();

      expect(repo.updateCalls, 0);
      expect(
        find.text('Nominal transaksi harus lebih dari nol.'),
        findsOneWidget,
      );
    });
  });

  group('Tambah transaksi', () {
    testWidgets('menampilkan pesan saat backend menolak', (tester) async {
      final repo = FakeTransactionRepository(transactions: const [])
        ..createError = kValidationError;
      final cubit = TransactionCubit(transactionRepository: repo);
      addTearDown(cubit.close);

      await pumpHalaman(
        tester,
        const TambahPemasukanPage(),
        transactionCubit: cubit,
      );

      await tester.tap(find.byKey(CategoryPicker.tileKey(33)));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(TambahPemasukanPage.nominalFieldKey),
        '500000',
      );
      await tester.pumpAndSettle();

      // Tombol simpan berada di bawah lipatan layar, jadi digulir dulu.
      await tester.scrollUntilVisible(
        find.byKey(TambahPemasukanPage.submitButtonKey),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TambahPemasukanPage.submitButtonKey));
      await tester.pumpAndSettle();

      expect(repo.createCalls, 1);
      // `TransactionCubit.create` menelan galat dan mengembalikan `null`,
      // sehingga halaman menampilkan pesan gagal yang ramah pengguna.
      expect(
        find.text('Gagal menyimpan pemasukan. Silakan coba lagi.'),
        findsOneWidget,
      );
      // Data dummy tidak dipakai sebagai fallback saat gagal.
      expect(cubit.state.transactions, isEmpty);
    });
  });

  group('Sinkronisasi TransactionChangeNotifier', () {
    test('create/update/delete memancarkan perubahan dan menyegarkan '
        'dashboard, anggaran, serta prediksi', () async {
      final notifier = TransactionChangeNotifier();
      addTearDown(notifier.dispose);

      final dashboardRepo = FakeDashboardRepository();
      final budgetRepo = FakeBudgetRepository();
      final mlRepo = FakeMlRepository();

      final dashboardCubit = DashboardCubit(
        dashboardRepository: dashboardRepo,
        changeNotifier: notifier,
      );
      final budgetCubit = BudgetCubit(
        budgetRepository: budgetRepo,
        changeNotifier: notifier,
      );
      final mlCubit = MlCubit(mlRepository: mlRepo, changeNotifier: notifier);
      addTearDown(dashboardCubit.close);
      addTearDown(budgetCubit.close);
      addTearDown(mlCubit.close);

      // Dimuat sekali agar `_reloadForChange` tidak dilewati (status != initial).
      await dashboardCubit.load();
      await budgetCubit.load();
      await mlCubit.loadPrediction();

      final dashboardAwal = dashboardRepo.fetchCalls;
      final budgetAwal = budgetRepo.fetchAllCalls;
      final mlAwal = mlRepo.fetchCalls;

      final perubahan = <TransactionChange>[];
      final sub = notifier.stream.listen(perubahan.add);
      addTearDown(sub.cancel);

      final transactionRepo = FakeTransactionRepository(
        transactions: [transaksiContoh()],
      );
      final transactionCubit = TransactionCubit(
        transactionRepository: transactionRepo,
        changeNotifier: notifier,
      );
      addTearDown(transactionCubit.close);

      await transactionCubit.create(transaksiContoh(id: 0));
      await transactionCubit.update(10, nominal: 30000);
      await transactionCubit.delete(10);
      // Beri kesempatan listener lain menyelesaikan penyegaran.
      await Future<void>.delayed(Duration.zero);

      expect(perubahan.map((c) => c.kind).toList(), [
        TransactionChangeKind.created,
        TransactionChangeKind.updated,
        TransactionChangeKind.deleted,
      ]);
      expect(dashboardRepo.fetchCalls, greaterThan(dashboardAwal));
      expect(budgetRepo.fetchAllCalls, greaterThan(budgetAwal));
      expect(mlRepo.fetchCalls, greaterThan(mlAwal));
      expect(mlRepo.predictCalls, 0);
    });

    test('cubit yang belum dimuat tidak ikut memanggil API', () async {
      final notifier = TransactionChangeNotifier();
      addTearDown(notifier.dispose);

      final dashboardRepo = FakeDashboardRepository();
      final dashboardCubit = DashboardCubit(
        dashboardRepository: dashboardRepo,
        changeNotifier: notifier,
      );
      addTearDown(dashboardCubit.close);

      final transactionRepo = FakeTransactionRepository(
        transactions: [transaksiContoh()],
      );
      final transactionCubit = TransactionCubit(
        transactionRepository: transactionRepo,
        changeNotifier: notifier,
      );
      addTearDown(transactionCubit.close);

      await transactionCubit.create(transaksiContoh(id: 0));
      await Future<void>.delayed(Duration.zero);

      // Belum pernah dimuat → tidak ada request dashboard yang terbuang.
      expect(dashboardRepo.fetchCalls, 0);
    });
  });
}
