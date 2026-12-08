import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/common/widgets/category_picker.dart';
import 'package:finmind/core/configs/theme/app_theme.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/category.dart';
import 'package:finmind/presentation/bloc/category/category_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_cubit.dart';
import 'package:finmind/presentation/choses_mode/pages/tambah_pemasukan_page.dart';
import 'package:finmind/presentation/choses_mode/pages/tambah_pengeluaran_page.dart';

import 'support/fake_repositories.dart';

/// Kategori pemasukan contoh dari "backend" palsu.
final List<Category> _incomeCategories = [
  const Category(
    id: 11,
    nama: 'Uang Saku',
    jenis: TransactionType.income,
    ikon: 'people',
    warna: '#10b981',
  ),
  const Category(
    id: 12,
    nama: 'Beasiswa Unggulan',
    jenis: TransactionType.income,
    ikon: 'school',
    warna: '#2563eb',
  ),
];

/// Kategori pengeluaran contoh dari "backend" palsu.
final List<Category> _expenseCategories = [
  const Category(
    id: 21,
    nama: 'Makanan & Minuman',
    jenis: TransactionType.expense,
    ikon: 'restaurant',
    warna: '#3b82f6',
  ),
  const Category(
    id: 22,
    nama: 'Transportasi Kampus',
    jenis: TransactionType.expense,
    ikon: 'directions_bus',
    warna: '#f59e0b',
  ),
];

void main() {
  /// Membungkus halaman formulir dengan cubit yang dibutuhkannya.
  ///
  /// `CategoryCubit` dipakai bersama halaman, `TransactionCubit` diperlukan
  /// karena tombol simpan membaca `isSubmitting`.
  Future<
    ({
      CategoryCubit categoryCubit,
      TransactionCubit transactionCubit,
      FakeCategoryRepository categoryRepo,
      FakeTransactionRepository transactionRepo,
    })
  >
  pumpForm(
    WidgetTester tester,
    Widget page, {
    List<Category>? categories,
    FakeCategoryRepository? categoryRepository,
    FakeTransactionRepository? transactionRepository,
  }) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final categoryRepo =
        categoryRepository ??
        FakeCategoryRepository(categories: categories ?? _expenseCategories);
    final transactionRepo =
        transactionRepository ??
        FakeTransactionRepository(transactions: const []);
    final categoryCubit = CategoryCubit(categoryRepository: categoryRepo);
    final transactionCubit = TransactionCubit(
      transactionRepository: transactionRepo,
    );
    addTearDown(categoryCubit.close);
    addTearDown(transactionCubit.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<CategoryCubit>.value(value: categoryCubit),
          BlocProvider<TransactionCubit>.value(value: transactionCubit),
        ],
        child: MediaQuery(
          data: const MediaQueryData(size: Size(390, 844)),
          child: MaterialApp(theme: AppTheme.lightTheme, home: page),
        ),
      ),
    );
    await tester.pumpAndSettle();

    return (
      categoryCubit: categoryCubit,
      transactionCubit: transactionCubit,
      categoryRepo: categoryRepo,
      transactionRepo: transactionRepo,
    );
  }

  /// Menggulir formulir sampai tombol simpan terlihat lalu menekannya.
  ///
  /// Tombol berada di akhir `ListView` sehingga tidak ter-render pada layar
  /// 390x844 tanpa menggulir lebih dulu.
  Future<void> tapSubmit(WidgetTester tester, Key submitKey) async {
    await tester.scrollUntilVisible(
      find.byKey(submitKey),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(submitKey));
    await tester.pumpAndSettle();
  }

  group('Kategori pemasukan dimuat dari backend', () {
    testWidgets('menampilkan kategori pemasukan dari GET /api/categories', (
      tester,
    ) async {
      final harness = await pumpForm(
        tester,
        const TambahPemasukanPage(),
        categories: _incomeCategories,
      );

      // Backend dipanggil dengan `jenis=pemasukan`.
      expect(harness.categoryRepo.fetchCalls, 1);
      expect(harness.categoryRepo.lastJenis, TransactionType.income);

      // Nama kategori berasal dari respons backend, bukan AppConstants.
      expect(find.text('Uang Saku'), findsOneWidget);
      expect(find.text('Beasiswa Unggulan'), findsOneWidget);
      expect(find.text('2 Kategori'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tidak menampilkan kategori pengeluaran pada form pemasukan', (
      tester,
    ) async {
      await pumpForm(
        tester,
        const TambahPemasukanPage(),
        categories: [..._incomeCategories, ..._expenseCategories],
      );

      expect(find.text('Uang Saku'), findsOneWidget);
      expect(find.text('Makanan & Minuman'), findsNothing);
      expect(find.text('Transportasi Kampus'), findsNothing);
    });
  });

  group('Kategori pengeluaran dimuat dari backend', () {
    testWidgets('menampilkan kategori pengeluaran dari GET /api/categories', (
      tester,
    ) async {
      final harness = await pumpForm(
        tester,
        const TambahPengeluaranPage(),
        categories: _expenseCategories,
      );

      expect(harness.categoryRepo.fetchCalls, 1);
      expect(harness.categoryRepo.lastJenis, TransactionType.expense);

      expect(find.text('Makanan & Minuman'), findsOneWidget);
      expect(find.text('Transportasi Kampus'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tidak menampilkan kategori pemasukan pada form pengeluaran', (
      tester,
    ) async {
      await pumpForm(
        tester,
        const TambahPengeluaranPage(),
        categories: [..._incomeCategories, ..._expenseCategories],
      );

      expect(find.text('Makanan & Minuman'), findsOneWidget);
      expect(find.text('Uang Saku'), findsNothing);
    });
  });

  group('Kondisi loading', () {
    testWidgets('menampilkan indikator loading selama request berjalan', (
      tester,
    ) async {
      final gate = Completer<void>();
      final repo = FakeCategoryRepository(categories: _expenseCategories)
        ..fetchGate = gate.future;

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final categoryCubit = CategoryCubit(categoryRepository: repo);
      final transactionCubit = TransactionCubit(
        transactionRepository: FakeTransactionRepository(
          transactions: const [],
        ),
      );
      addTearDown(categoryCubit.close);
      addTearDown(transactionCubit.close);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<CategoryCubit>.value(value: categoryCubit),
            BlocProvider<TransactionCubit>.value(value: transactionCubit),
          ],
          child: MediaQuery(
            data: const MediaQueryData(size: Size(390, 844)),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const TambahPengeluaranPage(),
            ),
          ),
        ),
      );
      // Dua frame: post-frame callback memicu `load()`, state menjadi loading.
      await tester.pump();
      await tester.pump();

      expect(categoryCubit.state.isLoading, isTrue);
      expect(find.text('Memuat kategori'), findsOneWidget);
      // Kategori belum tampil karena respons masih ditahan.
      expect(find.text('Makanan & Minuman'), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();

      expect(categoryCubit.state.isLoading, isFalse);
      expect(find.text('Makanan & Minuman'), findsOneWidget);
      expect(find.text('Memuat kategori'), findsNothing);
    });
  });

  group('Kondisi error', () {
    testWidgets('menampilkan pesan gagal dan tombol coba lagi', (tester) async {
      final repo = FakeCategoryRepository(fetchError: kNetworkError);
      final harness = await pumpForm(
        tester,
        const TambahPengeluaranPage(),
        categoryRepository: repo,
      );

      expect(harness.categoryCubit.state.hasError, isTrue);
      expect(find.text('Kategori gagal dimuat'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
      expect(find.text('Makanan & Minuman'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tombol coba lagi memuat ulang dan menampilkan kategori', (
      tester,
    ) async {
      final repo = FakeCategoryRepository(fetchError: kNetworkError);
      await pumpForm(
        tester,
        const TambahPengeluaranPage(),
        categoryRepository: repo,
      );

      // Kondisi jaringan pulih, lalu pengguna menekan "Coba Lagi".
      repo
        ..fetchError = null
        ..categories = _expenseCategories;

      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(repo.fetchCalls, 2);
      expect(find.text('Kategori gagal dimuat'), findsNothing);
      expect(find.text('Makanan & Minuman'), findsOneWidget);
    });
  });

  group('Kondisi kosong', () {
    testWidgets('menampilkan empty state saat backend tanpa kategori', (
      tester,
    ) async {
      final harness = await pumpForm(
        tester,
        const TambahPemasukanPage(),
        categories: const [],
      );

      expect(harness.categoryCubit.state.isEmpty, isTrue);
      expect(find.text('Belum Ada Kategori'), findsOneWidget);
      expect(find.text('Muat Ulang'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('empty state hanya untuk jenis form yang dibuka', (
      tester,
    ) async {
      // Hanya ada kategori pengeluaran; form pemasukan harus kosong.
      await pumpForm(
        tester,
        const TambahPemasukanPage(),
        categories: _expenseCategories,
      );

      expect(find.text('Belum Ada Kategori'), findsOneWidget);
      expect(find.text('Makanan & Minuman'), findsNothing);
    });
  });

  group('Pemilihan kategori', () {
    testWidgets('menandai kategori terpilih setelah diketuk', (tester) async {
      await pumpForm(
        tester,
        const TambahPemasukanPage(),
        categories: _incomeCategories,
      );

      final target = find.byKey(CategoryPicker.tileKey(12));
      expect(target, findsOneWidget);

      await tester.tap(target);
      await tester.pumpAndSettle();

      // Nama kategori tetap tampil satu kali (tidak terduplikasi) dan tidak
      // ada galat layout setelah state terpilih berubah.
      expect(find.text('Beasiswa Unggulan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Kategori terpilih dikirim pada payload transaksi', () {
    testWidgets('form pemasukan mengirim category_id dan jenis pemasukan', (
      tester,
    ) async {
      final harness = await pumpForm(
        tester,
        const TambahPemasukanPage(),
        categories: _incomeCategories,
      );

      await tester.tap(find.byKey(CategoryPicker.tileKey(12)));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(TambahPemasukanPage.nominalFieldKey),
        '250000',
      );
      await tester.pumpAndSettle();
      await tapSubmit(tester, TambahPemasukanPage.submitButtonKey);

      expect(harness.transactionRepo.createCalls, 1);
      final created = harness.transactionRepo.transactions.first;
      expect(created.categoryId, 12);
      expect(created.kategori, 'Beasiswa Unggulan');
      expect(created.jenis, TransactionType.income);
      expect(created.nominal, 250000);
    });

    testWidgets('form pengeluaran mengirim category_id dan jenis pengeluaran', (
      tester,
    ) async {
      final harness = await pumpForm(
        tester,
        const TambahPengeluaranPage(),
        categories: _expenseCategories,
      );

      await tester.tap(find.byKey(CategoryPicker.tileKey(22)));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(TambahPengeluaranPage.nominalFieldKey),
        '18000',
      );
      await tester.pumpAndSettle();
      await tapSubmit(tester, TambahPengeluaranPage.submitButtonKey);

      expect(harness.transactionRepo.createCalls, 1);
      final created = harness.transactionRepo.transactions.first;
      expect(created.categoryId, 22);
      expect(created.kategori, 'Transportasi Kampus');
      expect(created.jenis, TransactionType.expense);
      expect(created.nominal, 18000);
    });

    testWidgets(
      'menahan simpan dan menampilkan pesan bila kategori belum dipilih',
      (tester) async {
        final harness = await pumpForm(
          tester,
          const TambahPemasukanPage(),
          categories: _incomeCategories,
        );

        await tester.enterText(
          find.byKey(TambahPemasukanPage.nominalFieldKey),
          '50000',
        );
        await tester.pumpAndSettle();
        await tapSubmit(tester, TambahPemasukanPage.submitButtonKey);

        expect(harness.transactionRepo.createCalls, 0);
        expect(
          find.text('Pilih kategori pemasukan terlebih dahulu.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('menahan simpan bila nominal belum diisi', (tester) async {
      final harness = await pumpForm(
        tester,
        const TambahPengeluaranPage(),
        categories: _expenseCategories,
      );

      await tester.tap(find.byKey(CategoryPicker.tileKey(21)));
      await tester.pumpAndSettle();
      await tapSubmit(tester, TambahPengeluaranPage.submitButtonKey);

      expect(harness.transactionRepo.createCalls, 0);
      expect(
        find.text('Nominal pengeluaran harus lebih dari nol.'),
        findsOneWidget,
      );
    });
  });
}
