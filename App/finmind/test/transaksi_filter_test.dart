import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/theme/app_theme.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/category.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/presentation/bloc/category/category_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_cubit.dart';
import 'package:finmind/presentation/choses_mode/pages/transaksi_page.dart';

import 'support/fake_repositories.dart';

void main() {
  /// Kategori dengan nama yang **berbeda** dari daftar `AppConstants` supaya
  /// jelas sumbernya adalah respons backend.
  const backendCategories = <Category>[
    Category(
      id: 31,
      nama: 'Makan Harian Kampus',
      jenis: TransactionType.expense,
      ikon: 'restaurant',
      warna: '#3b82f6',
    ),
    Category(
      id: 32,
      nama: 'Bensin Motor',
      jenis: TransactionType.expense,
      ikon: 'local_gas_station',
      warna: '#f59e0b',
    ),
    Category(
      id: 33,
      nama: 'Uang Saku Orang Tua',
      jenis: TransactionType.income,
      ikon: 'people',
      warna: '#10b981',
    ),
  ];

  Future<CategoryCubit> pumpTransaksi(
    WidgetTester tester, {
    List<Category> categories = backendCategories,
    List<Transaction>? transactions,
  }) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final cubit = CategoryCubit(
      categoryRepository: FakeCategoryRepository(categories: categories),
    );
    addTearDown(cubit.close);
    final transaksiCubit = TransactionCubit(
      transactionRepository: FakeTransactionRepository(
        transactions: transactions ?? const [],
      ),
    );
    addTearDown(transaksiCubit.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<CategoryCubit>.value(value: cubit),
          BlocProvider<TransactionCubit>.value(value: transaksiCubit),
        ],
        child: MediaQuery(
          data: const MediaQueryData(size: Size(390, 844)),
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const TransaksiPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cubit;
  }

  /// Menggulir baris chip filter secara horizontal sampai chip [label] tampil.
  ///
  /// Chip berada di `ListView` horizontal sehingga chip di luar viewport tidak
  /// dibangun dan tidak dapat diketuk tanpa menggulir.
  Future<void> scrollToChip(WidgetTester tester, String label) async {
    final chip = find.byKey(TransaksiPage.filterChipKey(label));
    if (chip.evaluate().isNotEmpty) return;
    // `ListView` pertama pada halaman ini adalah daftar utama (vertikal),
    // sedangkan baris chip adalah `ListView` horizontal di dalamnya.
    final horizontalList = find.byWidgetPredicate(
      (widget) =>
          widget is ListView && widget.scrollDirection == Axis.horizontal,
    );
    await tester.scrollUntilVisible(
      chip,
      120,
      scrollable: find
          .descendant(
            of: horizontalList.first,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
  }

  group('Filter transaksi memakai nama kategori backend', () {
    testWidgets('chip filter berisi nama persis dari respons backend', (
      tester,
    ) async {
      await pumpTransaksi(tester);

      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('Pengeluaran'), findsWidgets);
      expect(find.text('Pemasukan'), findsWidgets);

      // Nama dari backend, bukan dari AppConstants. Digulir dulu karena chip
      // berada pada baris horizontal yang lebih lebar dari layar.
      await scrollToChip(tester, 'Makan Harian Kampus');
      expect(find.text('Makan Harian Kampus'), findsOneWidget);
      await scrollToChip(tester, 'Bensin Motor');
      expect(find.text('Bensin Motor'), findsOneWidget);
      await scrollToChip(tester, 'Uang Saku Orang Tua');
      expect(find.text('Uang Saku Orang Tua'), findsOneWidget);

      // Nama kategori lama tidak boleh muncul sebagai chip filter.
      expect(
        find.byKey(TransaksiPage.filterChipKey('Makanan & Minuman')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('chip kategori dapat dipilih tanpa galat', (tester) async {
      await pumpTransaksi(tester);

      await scrollToChip(tester, 'Makan Harian Kampus');
      await tester.tap(
        find.byKey(TransaksiPage.filterChipKey('Makan Harian Kampus')),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('kategori tanpa transaksi menampilkan empty state', (
      tester,
    ) async {
      await pumpTransaksi(tester);

      // Backend tidak mengembalikan transaksi untuk filter apa pun, sehingga
      // memilih chip kategori menampilkan empty state yang menyebut filter aktif.
      await scrollToChip(tester, 'Bensin Motor');
      await tester.tap(find.byKey(TransaksiPage.filterChipKey('Bensin Motor')));
      await tester.pumpAndSettle();

      expect(find.text('Tidak Ada Transaksi'), findsOneWidget);
      expect(find.textContaining('kategori "Bensin Motor"'), findsOneWidget);
    });

    testWidgets('filter tetap berfungsi saat kategori gagal dimuat', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final cubit = CategoryCubit(
        categoryRepository: FakeCategoryRepository(fetchError: kNetworkError),
      );
      addTearDown(cubit.close);
      final transaksiCubit = TransactionCubit(
        transactionRepository: FakeTransactionRepository(
          transactions: const [],
        ),
      );
      addTearDown(transaksiCubit.close);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<CategoryCubit>.value(value: cubit),
            BlocProvider<TransactionCubit>.value(value: transaksiCubit),
          ],
          child: MediaQuery(
            data: const MediaQueryData(size: Size(390, 844)),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const TransaksiPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Chip dasar tetap tersedia walau kategori tidak termuat.
      expect(cubit.state.hasError, isTrue);
      expect(find.byKey(TransaksiPage.filterChipKey('Semua')), findsOneWidget);
      expect(
        find.byKey(TransaksiPage.filterChipKey('Pengeluaran')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
