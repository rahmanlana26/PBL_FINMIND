import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/data/repositories/auth_repository.dart';
import 'package:finmind/presentation/bloc/budget/budget_change.dart';
import 'package:finmind/presentation/bloc/budget/budget_cubit.dart';
import 'package:finmind/presentation/bloc/budget/budget_state.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_state.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_state.dart';

import '../support/fake_api.dart';
import 'support/live_backend.dart';

/// Fase 5.6 — alur pengguna menyeluruh terhadap backend sungguhan.
///
/// Tes ini menjalankan satu perjalanan utuh (login → tulis data → dashboard →
/// anggaran → ML → logout) memakai cubit dan repositori asli, lalu memastikan
/// angka yang dilihat pengguna di setiap layar berasal dari database yang sama.
const String noteTag = '[uji-integrasi-5.6]';

void main() {
  setUpAll(LiveBackend.probe);

  final now = DateTime.now();
  final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';

  group('Fase 5.6 Alur pengguna end-to-end (backend nyata)', () {
    test('5.6.1 login sampai logout tanpa kehilangan data', () async {
      // Akun khusus alur ini: alur membandingkan agregat dashboard sebelum dan
      // sesudah penulisan, sehingga tidak boleh ada berkas uji lain yang
      // menulis ke akun yang sama secara paralel.
      final account = await LiveBackend.ensureStudentAccount('5601');
      final storage = FakeTokenStorage();
      final client = ApiClient(
        baseUrl: LiveBackend.baseUrl,
        tokenStorage: storage,
      );
      final auth = AuthRepository(apiClient: client, tokenStorage: storage);
      final transactionRepo = LiveBackend.transactionRepository(client);
      final budgetRepo = LiveBackend.budgetRepository(client);
      final dashboardRepo = LiveBackend.dashboardRepository(client);
      final mlRepo = LiveBackend.mlRepository(client);

      // ── 1. Login ──
      final login = await auth.login(
        email: account.email,
        password: account.password,
      );
      expect(login.accessToken, isNotEmpty);

      final transactionChanges = TransactionChangeNotifier();
      final budgetChanges = BudgetChangeNotifier();
      final transactionCubit = TransactionCubit(
        transactionRepository: transactionRepo,
        changeNotifier: transactionChanges,
      );
      final dashboardCubit = DashboardCubit(
        dashboardRepository: dashboardRepo,
        changeNotifier: transactionChanges,
        budgetChangeNotifier: budgetChanges,
      );
      final budgetCubit = BudgetCubit(
        budgetRepository: budgetRepo,
        changeNotifier: transactionChanges,
        budgetChangeNotifier: budgetChanges,
      );
      addTearDown(() async {
        await transactionCubit.close();
        await dashboardCubit.close();
        await budgetCubit.close();
        await transactionChanges.dispose();
        await budgetChanges.dispose();
      });

      // Bersihkan sisa data uji sebelumnya agar agregat awal dapat diprediksi.
      final stale = await transactionRepo.fetchAll(limit: 100);
      for (final item in stale) {
        if (item.catatan.startsWith(noteTag)) {
          await transactionRepo.delete(item.id);
        }
      }

      // ── 2. Dashboard awal ──
      await dashboardCubit.load(targetMonth: month);
      expect(dashboardCubit.state.status, DashboardStatus.success);
      final baseline = dashboardCubit.state.summary!;

      // ── 3. Tambah pemasukan ──
      final income = await transactionRepo.create(
        Transaction(
          id: 0,
          userId: 0,
          kategori: 'Uang Saku / Kiriman',
          nominal: 3000000,
          tanggal: now,
          jenis: TransactionType.income,
          catatan: '$noteTag pemasukan',
        ),
      );
      expect(income.isIncome, isTrue);

      // ── 4. Tambah pengeluaran ──
      final expense = await transactionRepo.create(
        Transaction(
          id: 0,
          userId: 0,
          kategori: 'Makanan & Minuman',
          nominal: 250000,
          tanggal: now,
          jenis: TransactionType.expense,
          catatan: '$noteTag pengeluaran',
        ),
      );
      expect(expense.isExpense, isTrue);

      // ── 5. Edit transaksi ──
      final edited = await transactionRepo.update(
        expense.id,
        nominal: 300000,
        catatan: '$noteTag pengeluaran (diedit)',
      );
      expect(edited.nominal, 300000);

      // ── 6. Buat anggaran ──
      final createdBudget = await budgetRepo.upsert(
        periodeBulan: month,
        monthlyBudget: 2000000,
      );
      expect(createdBudget.monthlyBudget, 2000000);

      // ── 7. Perbarui anggaran ──
      final updatedBudget = await budgetRepo.updateMonthlyBudget(
        month,
        monthlyBudget: 2500000,
      );
      expect(updatedBudget.monthlyBudget, 2500000);

      // ── 8. Dashboard refresh: angka harus mencerminkan penulisan di atas ──
      await dashboardCubit.load(targetMonth: month);
      expect(dashboardCubit.state.status, DashboardStatus.success);
      final after = dashboardCubit.state.summary!;

      expect(
        after.rawTransactionIncome,
        baseline.rawTransactionIncome + 3000000,
        reason: 'pemasukan baru harus terhitung di dashboard',
      );
      expect(
        after.currentExpense,
        baseline.currentExpense + 300000,
        reason: 'pengeluaran memakai nominal hasil edit, bukan nilai awal',
      );
      expect(after.monthlyBudget, 2500000);
      expect(
        after.netCashflow,
        closeTo(after.totalIncome - after.currentExpense, 0.01),
      );

      // ── 9. Daftar transaksi lewat cubit memuat data yang sama ──
      await transactionCubit.load(targetMonth: month);
      expect(transactionCubit.state.status, TransactionStatus.success);
      final listed = transactionCubit.state.transactions;
      final listedIncome = listed.firstWhere((t) => t.id == income.id);
      final listedExpense = listed.firstWhere((t) => t.id == edited.id);

      expect(listedIncome.nominal, 3000000);
      expect(listedExpense.nominal, 300000);
      expect(listedExpense.catatan, contains('diedit'));

      // ── 10. Anggaran lewat cubit konsisten dengan dashboard ──
      await budgetCubit.load();
      expect(budgetCubit.state.status, BudgetStatus.success);
      final budgetOfMonth = budgetCubit.state.budgets.firstWhere(
        (b) => b.periodeBulan == month,
      );
      expect(budgetOfMonth.monthlyBudget, 2500000);
      expect(
        budgetOfMonth.currentExpense,
        closeTo(after.currentExpense, 0.01),
        reason: 'anggaran dan dashboard membaca realisasi yang sama',
      );

      // ── 11. Forecasting (ML) memakai realisasi yang sama ──
      final prediction = await mlRepo.predict(targetMonth: month);
      expect(prediction.periodeBulan, month);
      expect(prediction.currentExpense, closeTo(after.currentExpense, 0.01));

      // ── 12. Logout ──
      await auth.logout();
      expect(await auth.hasSession(), isFalse);
      expect(await auth.readToken(), isNull);

      // ── 13. Data tetap ada di database meski sesi berakhir ──
      final storageResumed = FakeTokenStorage();
      final resumed = AuthRepository(
        apiClient: ApiClient(
          baseUrl: LiveBackend.baseUrl,
          tokenStorage: storageResumed,
        ),
        tokenStorage: storageResumed,
      );
      await resumed.login(email: account.email, password: account.password);
      final afterRelogin = await LiveBackend.transactionRepository(
        ApiClient(baseUrl: LiveBackend.baseUrl, tokenStorage: storageResumed),
      ).fetchAll(targetMonth: month);

      expect(
        afterRelogin.where((t) => t.id == income.id),
        hasLength(1),
        reason: 'pemasukan tetap ada setelah logout dan login ulang',
      );
      expect(
        afterRelogin.where((t) => t.id == edited.id).single.nominal,
        300000,
      );
    }, skip: LiveBackend.skipOrRun);
  });
}
