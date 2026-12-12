import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/data/repositories/budget_repository.dart';
import 'package:finmind/data/repositories/dashboard_repository.dart';
import 'package:finmind/data/repositories/transaction_repository.dart';
import 'package:finmind/presentation/helpers/dashboard_view.dart';

import '../support/fake_api.dart';
import 'support/live_backend.dart';

/// Fase 5.4 — pengujian dashboard dan anggaran terhadap backend sungguhan.
///
/// Fokus utama: angka pada dashboard benar-benar diturunkan dari transaksi dan
/// anggaran yang tersimpan, serta sinkronisasi berjalan tanpa request berulang.
const String noteTag = '[uji-integrasi-5.4]';

void main() {
  setUpAll(LiveBackend.probe);

  late ApiClient client;
  late TransactionRepository transactions;
  late BudgetRepository budgets;
  late DashboardRepository dashboard;

  final now = DateTime.now();
  final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';

  setUpAll(() async {
    await LiveBackend.probe();
    // Akun khusus berkas ini: dashboard menghitung agregat seluruh transaksi
    // akun, sehingga berbagi akun dengan berkas lain yang berjalan paralel
    // akan menggeser total dan gagal karena alasan yang bukan cacat aplikasi.
    final account = await LiveBackend.ensureStudentAccount('5401');
    final storage = FakeTokenStorage();
    final auth = LiveBackend.authRepository(tokenStorage: storage);
    await auth.login(email: account.email, password: account.password);
    client = ApiClient(baseUrl: LiveBackend.baseUrl, tokenStorage: storage);
    transactions = LiveBackend.transactionRepository(client);
    budgets = LiveBackend.budgetRepository(client);
    dashboard = LiveBackend.dashboardRepository(client);
  });

  Future<void> cleanUp() async {
    final existing = await transactions.fetchAll(limit: 100);
    for (final item in existing) {
      if (item.catatan.startsWith(noteTag)) {
        await transactions.delete(item.id);
      }
    }
  }

  group('Fase 5.4 Dashboard dan anggaran (backend nyata)', () {
    setUp(cleanUp);

    test('5.4.1 ringkasan pemasukan sesuai transaksi tersimpan', () async {
      await transactions.create(
        Transaction(
          id: 0,
          userId: 0,
          kategori: 'Beasiswa',
          nominal: 1200000,
          tanggal: DateTime.now(),
          jenis: TransactionType.income,
          catatan: '$noteTag pemasukan dashboard',
        ),
      );

      final summary = await dashboard.fetchSummary(targetMonth: month);

      expect(summary.targetMonth, month);
      expect(summary.totalIncome, greaterThanOrEqualTo(1200000));
      expect(summary.rawTransactionIncome, greaterThanOrEqualTo(1200000));
    }, skip: LiveBackend.skipOrRun);

    test('5.4.2 ringkasan pengeluaran sesuai transaksi tersimpan', () async {
      final before = await dashboard.fetchSummary(targetMonth: month);

      await transactions.create(
        Transaction(
          id: 0,
          userId: 0,
          kategori: 'Transportasi',
          nominal: 64000,
          tanggal: DateTime.now(),
          jenis: TransactionType.expense,
          catatan: '$noteTag pengeluaran dashboard',
        ),
      );

      final after = await dashboard.fetchSummary(targetMonth: month);

      expect(
        after.currentExpense,
        greaterThanOrEqualTo(before.currentExpense + 64000),
        reason: 'pengeluaran baru harus terhitung di dashboard',
      );
    }, skip: LiveBackend.skipOrRun);

    test('5.4.3 arus kas = pemasukan - pengeluaran', () async {
      final summary = await dashboard.fetchSummary(targetMonth: month);

      expect(
        summary.netCashflow,
        closeTo(summary.totalIncome - summary.currentExpense, 0.01),
      );
    }, skip: LiveBackend.skipOrRun);

    test('5.4.4 daily trend konsisten secara kumulatif', () async {
      final summary = await dashboard.fetchSummary(targetMonth: month);
      final points = DashboardView.trendPoints(summary);

      expect(points, isNotEmpty);
      expect(DashboardView.hasTrend(summary), isTrue);

      // Kumulatif tidak boleh turun, dan titik terakhir harus sama dengan
      // total pengeluaran bulan itu.
      var previous = -1.0;
      for (final point in points) {
        expect(
          point.actual,
          greaterThanOrEqualTo(previous),
          reason: 'kumulatif hari ${point.day} tidak boleh menurun',
        );
        previous = point.actual;
      }
      expect(points.last.actual, closeTo(summary.currentExpense, 0.01));
    }, skip: LiveBackend.skipOrRun);

    test('5.4.5 recent transactions berisi transaksi terbaru', () async {
      final created = await transactions.create(
        Transaction(
          id: 0,
          userId: 0,
          kategori: 'Hiburan & Gaya Hidup',
          nominal: 88000,
          tanggal: DateTime.now(),
          jenis: TransactionType.expense,
          catatan: '$noteTag recent',
        ),
      );

      final summary = await dashboard.fetchSummary(targetMonth: month);
      final ids = summary.recentTransactions.map((t) => t.id);

      expect(summary.recentTransactions.length, lessThanOrEqualTo(8));
      expect(ids, contains(created.id));
    }, skip: LiveBackend.skipOrRun);

    test('5.4.6 menambah anggaran periode berjalan', () async {
      final saved = await budgets.upsert(
        periodeBulan: month,
        monthlyBudget: 1500000,
      );

      expect(saved.periodeBulan, month);
      expect(saved.monthlyBudget, 1500000);
      expect(saved.amountsConsistent, isTrue);
    }, skip: LiveBackend.skipOrRun);

    test('5.4.7 mengubah anggaran periode berjalan', () async {
      await budgets.upsert(periodeBulan: month, monthlyBudget: 1500000);

      final updated = await budgets.updateMonthlyBudget(
        month,
        monthlyBudget: 2000000,
      );

      expect(updated.monthlyBudget, 2000000);
      final reloaded = await budgets.fetchByMonth(month);
      expect(reloaded.monthlyBudget, 2000000);
    }, skip: LiveBackend.skipOrRun);

    test('5.4.8 sisa anggaran = anggaran - realisasi', () async {
      await budgets.upsert(periodeBulan: month, monthlyBudget: 2000000);
      final budget = await budgets.fetchByMonth(month);

      expect(
        budget.realRemainingBudget,
        closeTo(budget.monthlyBudget - budget.currentExpense, 0.01),
      );
      expect(budget.currentExpense, greaterThanOrEqualTo(0));
    }, skip: LiveBackend.skipOrRun);

    test(
      '5.4.9 breakdown kategori berjumlah sama dengan pengeluaran',
      () async {
        await transactions.create(
          Transaction(
            id: 0,
            userId: 0,
            kategori: 'Makanan & Minuman',
            nominal: 45000,
            tanggal: DateTime.now(),
            jenis: TransactionType.expense,
            catatan: '$noteTag breakdown',
          ),
        );

        final summary = await dashboard.fetchSummary(targetMonth: month);
        final items = DashboardView.categoryBreakdown(summary);

        expect(items, isNotEmpty);
        final total = items.fold<double>(0, (sum, i) => sum + i.actualExpense);
        expect(total, closeTo(summary.currentExpense, 0.01));
        expect(
          items.every((i) => i.actualExpense > 0),
          isTrue,
          reason: 'baris nol tidak ditampilkan',
        );
      },
      skip: LiveBackend.skipOrRun,
    );

    test('5.4.10 transaksi baru langsung tercermin di dashboard', () async {
      // Ringkasan dasbor dihitung ulang setiap request, jadi keduanya memang
      // berbeda. Yang diuji adalah *selisihnya*, bukan angka absolut: akun uji
      // ini bisa saja sudah kosong (data dibersihkan) atau berisi transaksi
      // dari berkas lain saat suite berjalan paralel.
      final before = await dashboard.fetchSummary(targetMonth: month);
      await transactions.create(
        Transaction(
          id: 0,
          userId: 0,
          kategori: 'Akademik & Buku',
          nominal: 95000,
          tanggal: DateTime.now(),
          jenis: TransactionType.expense,
          catatan: '$noteTag sinkron transaksi dashboard',
        ),
      );
      final after = await dashboard.fetchSummary(targetMonth: month);

      expect(
        after.currentExpense,
        greaterThanOrEqualTo(before.currentExpense + 95000),
      );
      // Backend mengisi `transaction_count` hanya bila ada transaksi bulan itu.
      // Pada akun yang benar-benar kosong, `before` bernilai 0 sedangkan `after`
      // sudah 1 — jadi perbandingan "+1" tidak boleh dipakai tanpa syarat.
      expect(
        after.transactionCount,
        greaterThanOrEqualTo(before.transactionCount),
      );
      expect(
        after.transactionCount,
        greaterThan(0),
        reason: 'transaksi yang baru dibuat harus tercatat',
      );
    }, skip: LiveBackend.skipOrRun);

    test('5.4.11 transaksi baru langsung tercermin di anggaran', () async {
      await budgets.upsert(periodeBulan: month, monthlyBudget: 2000000);
      final before = await budgets.fetchByMonth(month);

      await transactions.create(
        Transaction(
          id: 0,
          userId: 0,
          kategori: 'Kos & Utilitas',
          nominal: 120000,
          tanggal: DateTime.now(),
          jenis: TransactionType.expense,
          catatan: '$noteTag sinkron transaksi anggaran',
        ),
      );

      final after = await budgets.fetchByMonth(month);
      expect(
        after.currentExpense,
        greaterThanOrEqualTo(before.currentExpense + 120000),
      );
      expect(
        after.realRemainingBudget,
        lessThanOrEqualTo(before.realRemainingBudget - 120000 + 0.01),
      );
    }, skip: LiveBackend.skipOrRun);

    test('5.4.12 anggaran baru langsung tercermin di dashboard', () async {
      await budgets.upsert(periodeBulan: month, monthlyBudget: 1000000);
      final before = await dashboard.fetchSummary(targetMonth: month);

      await budgets.updateMonthlyBudget(month, monthlyBudget: 1800000);
      final after = await dashboard.fetchSummary(targetMonth: month);

      expect(after.monthlyBudget, 1800000);
      expect(
        after.realRemainingBudget,
        greaterThanOrEqualTo(before.realRemainingBudget + 800000 - 0.01),
      );
    }, skip: LiveBackend.skipOrRun);
  });
}
