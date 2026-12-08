import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/theme/app_theme.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/category.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/presentation/bloc/category/category_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_state.dart';
import 'package:finmind/presentation/choses_mode/pages/transaksi_page.dart';

import 'support/fake_repositories.dart';

/// Tes integrasi `TransaksiPage` ↔ `TransactionCubit` ↔ backend.
///
/// Seluruh data berasal dari `FakeTransactionRepository`, bukan dari konstanta
/// dummy, sehingga tes ikut membuktikan tidak ada fallback data palsu saat
/// backend gagal/kosong.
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

  /// Transaksi hari ini agar masuk grup "Hari Ini".
  Transaction transaksiHariIni({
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
    tanggal: DateTime.now(),
    jenis: jenis,
    catatan: catatan,
  );

  /// Transaksi 10 hari lalu agar masuk grup "lebih lama".
  Transaction transaksiLama({
    int id = 11,
    String kategori = 'Uang Saku Orang Tua',
    double nominal = 800000,
    TransactionType jenis = TransactionType.income,
    String catatan = 'Transfer bulanan',
  }) => Transaction(
    id: id,
    userId: 1,
    kategori: kategori,
    nominal: nominal,
    tanggal: DateTime.now().subtract(const Duration(days: 10)),
    jenis: jenis,
    catatan: catatan,
  );

  Future<(TransactionCubit, FakeTransactionRepository)> pumpTransaksi(
    WidgetTester tester, {
    FakeTransactionRepository? repo,
    bool settle = true,
    Size size = const Size(390, 844),
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final categoryCubit = CategoryCubit(
      categoryRepository: FakeCategoryRepository(categories: kategoriBackend),
    );
    addTearDown(categoryCubit.close);

    final transactionRepo =
        repo ?? FakeTransactionRepository(transactions: const []);
    final transactionCubit = TransactionCubit(
      transactionRepository: transactionRepo,
    );
    addTearDown(transactionCubit.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<CategoryCubit>.value(value: categoryCubit),
          BlocProvider<TransactionCubit>.value(value: transactionCubit),
        ],
        child: MediaQuery(
          data: MediaQueryData(size: size),
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const TransaksiPage(),
          ),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
    return (transactionCubit, transactionRepo);
  }

  /// Menggulir baris chip horizontal sampai chip [label] tampil.
  ///
  /// Chip berada di `ListView` horizontal, sehingga chip di luar viewport tidak
  /// dibangun. Gulir ke kanan dulu; bila tidak ketemu, gulir balik ke kiri.
  Future<void> scrollToChip(WidgetTester tester, String label) async {
    final chip = find.byKey(TransaksiPage.filterChipKey(label));
    if (chip.evaluate().isNotEmpty) return;
    final horizontalList = find.byWidgetPredicate(
      (widget) =>
          widget is ListView && widget.scrollDirection == Axis.horizontal,
    );
    final scrollable = find
        .descendant(of: horizontalList.first, matching: find.byType(Scrollable))
        .first;

    for (final delta in <double>[120, -120]) {
      try {
        await tester.scrollUntilVisible(
          chip,
          delta,
          scrollable: scrollable,
          maxScrolls: 30,
        );
        await tester.pumpAndSettle();
        if (chip.evaluate().isNotEmpty) return;
      } on StateError {
        // Arah ini sudah mentok; coba arah sebaliknya.
      }
    }
  }

  group('Daftar transaksi dari backend', () {
    testWidgets('menampilkan transaksi hasil GET /api/transactions', (
      tester,
    ) async {
      final repo = FakeTransactionRepository(
        transactions: [transaksiHariIni(), transaksiLama()],
      );
      final (cubit, _) = await pumpTransaksi(tester, repo: repo);

      expect(repo.fetchCalls, 1, reason: 'data dimuat sekali saat initState');
      expect(cubit.state.status, TransactionStatus.success);

      expect(find.text('Makan siang di kantin'), findsOneWidget);
      expect(find.text('Transfer bulanan'), findsOneWidget);
      // Nominal juga muncul di kartu arus kas, jadi jumlahnya lebih dari satu.
      expect(find.text('-Rp 18.000'), findsWidgets);
      expect(find.text('+Rp 800.000'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('menampilkan loading state selama pemuatan', (tester) async {
      final gate = Completer<void>();
      final repo = FakeTransactionRepository(transactions: [transaksiHariIni()])
        ..fetchGate = gate.future;
      await pumpTransaksi(tester, repo: repo, settle: false);
      await tester.pump();

      expect(find.text('Memuat transaksi'), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Memuat transaksi'), findsNothing);
      expect(find.text('Makan siang di kantin'), findsOneWidget);
    });

    testWidgets(
      'menampilkan empty state saat backend tidak mengembalikan data',
      (tester) async {
        await pumpTransaksi(tester);

        expect(find.text('Belum Ada Transaksi'), findsOneWidget);
        expect(find.textContaining('menambahkan pemasukan'), findsOneWidget);
      },
    );
  });

  group('Penanganan galat dan retry', () {
    testWidgets('menampilkan error state lalu berhasil setelah retry', (
      tester,
    ) async {
      final repo = FakeTransactionRepository(transactions: [transaksiHariIni()])
        ..fetchError = kNetworkError;
      final (cubit, _) = await pumpTransaksi(tester, repo: repo);

      expect(cubit.state.status, TransactionStatus.failure);
      expect(find.text('Transaksi gagal dimuat'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
      // Tidak boleh ada fallback data sukses saat gagal.
      expect(find.text('Makan siang di kantin'), findsNothing);

      // Perbaiki koneksi lalu tekan Coba Lagi.
      repo.fetchError = null;
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(cubit.state.status, TransactionStatus.success);
      expect(find.text('Makan siang di kantin'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('error state tidak muncul bila data lama masih ada', (
      tester,
    ) async {
      final repo = FakeTransactionRepository(
        transactions: [transaksiHariIni()],
      );
      final (cubit, _) = await pumpTransaksi(tester, repo: repo);
      expect(find.text('Makan siang di kantin'), findsOneWidget);

      // Refresh gagal: data lama dipertahankan, galat hanya dicatat.
      repo.fetchError = kNetworkError;
      await cubit.refresh();
      await tester.pumpAndSettle();

      expect(cubit.state.error, isNotNull);
      expect(find.text('Makan siang di kantin'), findsOneWidget);
      expect(find.text('Transaksi gagal dimuat'), findsNothing);
    });
  });

  group('Filter jenis', () {
    testWidgets('filter pengeluaran mengirim jenis=pengeluaran', (
      tester,
    ) async {
      final repo = FakeTransactionRepository(
        transactions: [transaksiHariIni(), transaksiLama()],
      );
      final (cubit, _) = await pumpTransaksi(tester, repo: repo);
      expect(repo.lastJenis, isNull);

      await tester.tap(find.byKey(TransaksiPage.filterChipKey('Pengeluaran')));
      await tester.pumpAndSettle();

      expect(repo.lastJenis, TransactionType.expense);
      expect(cubit.state.jenisFilter, TransactionType.expense);
    });

    testWidgets('filter pemasukan mengirim jenis=pemasukan', (tester) async {
      final repo = FakeTransactionRepository(
        transactions: [transaksiHariIni(), transaksiLama()],
      );
      final (cubit, _) = await pumpTransaksi(tester, repo: repo);

      await tester.tap(find.byKey(TransaksiPage.filterChipKey('Pemasukan')));
      await tester.pumpAndSettle();

      expect(repo.lastJenis, TransactionType.income);
      expect(cubit.state.jenisFilter, TransactionType.income);
    });
  });

  group('Filter kategori', () {
    testWidgets('mengirim nama kategori apa adanya dari backend', (
      tester,
    ) async {
      final repo = FakeTransactionRepository(
        transactions: [transaksiHariIni()],
      );
      final (cubit, _) = await pumpTransaksi(tester, repo: repo);

      await scrollToChip(tester, 'Makan Harian Kampus');
      await tester.tap(
        find.byKey(TransaksiPage.filterChipKey('Makan Harian Kampus')),
      );
      await tester.pumpAndSettle();

      // Harus identik dengan `Category.nama`, tanpa perubahan huruf besar/kecil.
      expect(repo.lastKategori, 'Makan Harian Kampus');
      expect(cubit.state.kategoriFilter, 'Makan Harian Kampus');
    });

    testWidgets('chip "Semua" mengosongkan filter kategori', (tester) async {
      final repo = FakeTransactionRepository(
        transactions: [transaksiHariIni()],
      );
      final (_, _) = await pumpTransaksi(tester, repo: repo);

      await scrollToChip(tester, 'Makan Harian Kampus');
      await tester.tap(
        find.byKey(TransaksiPage.filterChipKey('Makan Harian Kampus')),
      );
      await tester.pumpAndSettle();
      expect(repo.lastKategori, isNotNull);

      await scrollToChip(tester, 'Semua');
      await tester.tap(find.byKey(TransaksiPage.filterChipKey('Semua')));
      await tester.pumpAndSettle();

      expect(repo.lastKategori, isNull);
      expect(repo.lastJenis, isNull);
    });
  });

  group('Filter periode bulan', () {
    testWidgets('memilih bulan mengirim target_month berformat YYYY-MM', (
      tester,
    ) async {
      final repo = FakeTransactionRepository(
        transactions: [transaksiHariIni()],
      );
      final (cubit, _) = await pumpTransaksi(tester, repo: repo);
      expect(repo.lastTargetMonth, isNull);
      expect(find.text('Seluruh Periode'), findsOneWidget);

      await tester.tap(find.byKey(TransaksiPage.monthPickerKey));
      await tester.pumpAndSettle();

      // Dialog tanggal muncul; tekan OK untuk memakai bulan yang terpilih.
      expect(find.text('OK'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      final bulan = cubit.state.targetMonth;
      expect(bulan, isNotNull);
      expect(
        RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(bulan!),
        isTrue,
        reason: 'backend hanya menerima YYYY-MM, bukan label tampilan',
      );
      expect(repo.lastTargetMonth, bulan);
    });

    testWidgets('tombol "Semua Bulan" menghapus filter periode', (
      tester,
    ) async {
      final repo = FakeTransactionRepository(
        transactions: [transaksiHariIni()],
      );
      final (cubit, _) = await pumpTransaksi(tester, repo: repo);

      await cubit.load(targetMonth: '2024-10');
      await tester.pumpAndSettle();
      expect(find.text('Semua Bulan'), findsOneWidget);

      await tester.tap(find.text('Semua Bulan'));
      await tester.pumpAndSettle();

      expect(cubit.state.targetMonth, isNull);
      expect(repo.lastTargetMonth, isNull);
      expect(find.text('Seluruh Periode'), findsOneWidget);
    });
  });

  group('Pencarian lokal', () {
    testWidgets('menyaring berdasarkan catatan tanpa request baru', (
      tester,
    ) async {
      final repo = FakeTransactionRepository(
        transactions: [transaksiHariIni(), transaksiLama()],
      );
      final (_, _) = await pumpTransaksi(tester, repo: repo);
      final callsSebelum = repo.fetchCalls;

      await tester.enterText(
        find.byKey(TransaksiPage.searchFieldKey),
        'kantin',
      );
      await tester.pumpAndSettle();

      expect(find.text('Makan siang di kantin'), findsOneWidget);
      expect(find.text('Transfer bulanan'), findsNothing);
      // Pencarian lokal: tidak ada request tambahan ke backend.
      expect(repo.fetchCalls, callsSebelum);
    });

    testWidgets('menyaring berdasarkan nama kategori', (tester) async {
      final repo = FakeTransactionRepository(
        transactions: [transaksiHariIni(), transaksiLama()],
      );
      await pumpTransaksi(tester, repo: repo);

      await tester.enterText(
        find.byKey(TransaksiPage.searchFieldKey),
        'uang saku',
      );
      await tester.pumpAndSettle();

      expect(find.text('Transfer bulanan'), findsOneWidget);
      expect(find.text('Makan siang di kantin'), findsNothing);
    });

    testWidgets('hasil pencarian tidak merusak data sumber', (tester) async {
      final repo = FakeTransactionRepository(
        transactions: [transaksiHariIni(), transaksiLama()],
      );
      final (cubit, _) = await pumpTransaksi(tester, repo: repo);
      final jumlahSumber = cubit.state.transactions.length;

      await tester.enterText(
        find.byKey(TransaksiPage.searchFieldKey),
        'kantin',
      );
      await tester.pumpAndSettle();
      expect(cubit.state.transactions.length, jumlahSumber);

      // Mengosongkan pencarian memunculkan seluruh data lagi.
      await tester.enterText(find.byKey(TransaksiPage.searchFieldKey), '');
      await tester.pumpAndSettle();
      expect(find.text('Makan siang di kantin'), findsOneWidget);
      expect(find.text('Transfer bulanan'), findsOneWidget);
    });

    testWidgets('pencarian tanpa hasil menampilkan empty state', (
      tester,
    ) async {
      final repo = FakeTransactionRepository(
        transactions: [transaksiHariIni()],
      );
      await pumpTransaksi(tester, repo: repo);

      await tester.enterText(
        find.byKey(TransaksiPage.searchFieldKey),
        'tidak ada yang cocok',
      );
      await tester.pumpAndSettle();

      expect(find.text('Tidak Ada Transaksi'), findsOneWidget);
      // Teks pencarian juga tampil di kolom input, jadi jumlahnya lebih dari satu.
      expect(find.textContaining('tidak ada yang cocok'), findsWidgets);
    });
  });

  group('Pull-to-refresh', () {
    testWidgets('menarik daftar memuat ulang dari backend', (tester) async {
      final repo = FakeTransactionRepository(
        transactions: [transaksiHariIni()],
      );
      final (cubit, _) = await pumpTransaksi(tester, repo: repo);
      final callsAwal = repo.fetchCalls;

      // Data baru muncul di server setelah pengguna menarik daftar.
      repo.transactions = [transaksiHariIni(), transaksiLama()];

      await tester.fling(
        find.byKey(TransaksiPage.refreshIndicatorKey),
        const Offset(0, 320),
        1000,
      );
      await tester.pumpAndSettle();

      expect(repo.fetchCalls, greaterThan(callsAwal));
      expect(cubit.state.transactions, hasLength(2));
      expect(find.text('Transfer bulanan'), findsOneWidget);
    });
  });
}
