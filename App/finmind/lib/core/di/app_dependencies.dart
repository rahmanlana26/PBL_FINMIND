import 'package:finmind/data/repositories/spending_pattern_repository.dart';
import 'package:finmind/presentation/bloc/spending_pattern/spending_pattern_cubit.dart';
import 'package:finmind/presentation/bloc/auth/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finmind/core/di/auth_session_binder.dart';
import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/repositories/auth_repository.dart';
import 'package:finmind/data/repositories/budget_repository.dart';
import 'package:finmind/data/repositories/category_repository.dart';
import 'package:finmind/data/repositories/dashboard_repository.dart';
import 'package:finmind/data/repositories/ml_repository.dart';
import 'package:finmind/data/repositories/transaction_repository.dart';
import 'package:finmind/presentation/bloc/auth/auth_cubit.dart';
import 'package:finmind/presentation/bloc/budget/budget_change.dart';
import 'package:finmind/presentation/bloc/budget/budget_cubit.dart';
import 'package:finmind/presentation/bloc/category/category_cubit.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:finmind/presentation/bloc/ml/ml_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_cubit.dart';

/// Kumpulan dependensi aplikasi FinMind.
///
/// Menyediakan enam repository dan enam cubit lewat satu tempat agar
/// pembuatan objek konsisten:
///
/// - Repository disediakan dengan [RepositoryProvider] (tidak pernah dibuat
///   ulang oleh widget di bawahnya).
/// - Cubit disediakan dengan [BlocProvider] sehingga otomatis ditutup
///   (`close()`) ketika [AppDependencies] dilepas.
/// - [TransactionChangeNotifier] dibagikan agar `TransactionCubit` dapat
///   memberi tahu `DashboardCubit`, `BudgetCubit`, dan `MlCubit` untuk
///   menyegarkan data setelah transaksi berubah.
/// - [BudgetChangeNotifier] dibagikan agar `BudgetCubit` dapat memberi tahu
///   `DashboardCubit` **dan** `MlCubit` setelah anggaran bulanan berubah
///   (anggaran adalah input proyeksi dan risiko).
///
/// [ApiClient] wajib diberikan dari luar supaya `onUnauthorized` dapat
/// diarahkan ke navigasi aplikasi. Untuk menghindari dependensi melingkar
/// (klien butuh cubit, cubit butuh repository, repository butuh klien),
/// `onUnauthorized` tidak menunjuk langsung ke `AuthCubit` melainkan ke
/// [AuthSessionBinder]. Bila [binder] diberikan, `AppDependencies` akan
/// mendaftarkan `AuthCubit`-nya ke binder tersebut sehingga setiap HTTP 401
/// diteruskan ke `AuthCubit.handleSessionExpired`.
class AppDependencies extends StatefulWidget {
  const AppDependencies({
    super.key,
    required this.apiClient,
    required this.child,
    this.authSessionBinder,
  });

  /// Klien HTTP tunggal yang dipakai seluruh repository.
  final ApiClient apiClient;

  /// Subtree aplikasi yang membutuhkan dependensi.
  final Widget child;

  /// Penghubung `ApiClient.onUnauthorized` → `AuthCubit`.
  ///
  /// Opsional agar tes lama tetap dapat membangun `AppDependencies` tanpa
  /// binder. Bila `null`, notifikasi 401 tidak diteruskan ke cubit (state
  /// tetap berubah karena `ApiException` diterjemahkan masing-masing cubit).
  final AuthSessionBinder? authSessionBinder;

  /// Membaca [ApiClient] dari `context`.
  static ApiClient apiClientOf(BuildContext context) =>
      context.read<ApiClient>();

  /// Membaca [AuthCubit] dari `context`.
  static AuthCubit authOf(BuildContext context) => context.read<AuthCubit>();

  /// Membaca [CategoryCubit] dari `context`.
  static CategoryCubit categoryOf(BuildContext context) =>
      context.read<CategoryCubit>();

  /// Membaca [TransactionCubit] dari `context`.
  static TransactionCubit transactionOf(BuildContext context) =>
      context.read<TransactionCubit>();

  /// Membaca [DashboardCubit] dari `context`.
  static DashboardCubit dashboardOf(BuildContext context) =>
      context.read<DashboardCubit>();

  /// Membaca [BudgetCubit] dari `context`.
  static BudgetCubit budgetOf(BuildContext context) =>
      context.read<BudgetCubit>();

  /// Membaca [MlCubit] dari `context`.
  static MlCubit mlOf(BuildContext context) => context.read<MlCubit>();

  @override
  State<AppDependencies> createState() => _AppDependenciesState();
}

class _AppDependenciesState extends State<AppDependencies> {
  late final AuthRepository _authRepository;
  late final CategoryRepository _categoryRepository;
  late final TransactionRepository _transactionRepository;
  late final DashboardRepository _dashboardRepository;
  late final BudgetRepository _budgetRepository;
  late final MlRepository _mlRepository;
  late final SpendingPatternRepository _spendingRepository;
  late final TransactionChangeNotifier _transactionChangeNotifier;
  late final BudgetChangeNotifier _budgetChangeNotifier;

  @override
  void initState() {
    super.initState();
    final apiClient = widget.apiClient;
    _authRepository = AuthRepository(apiClient: apiClient);
    _categoryRepository = CategoryRepository(apiClient: apiClient);
    _transactionRepository = TransactionRepository(apiClient: apiClient);
    _dashboardRepository = DashboardRepository(apiClient: apiClient);
    _budgetRepository = BudgetRepository(apiClient: apiClient);
    _mlRepository = MlRepository(apiClient: apiClient);
    _spendingRepository = SpendingPatternRepository(apiClient: apiClient);
    _transactionChangeNotifier = TransactionChangeNotifier();
    _budgetChangeNotifier = BudgetChangeNotifier();
  }

  @override
  void dispose() {
    // Lepas cubit lebih dulu: `ApiClient.onUnauthorized` bisa terpicu oleh
    // request yang masih berjalan, dan binder tidak boleh menyentuh cubit
    // yang sudah ditutup.
    widget.authSessionBinder?.unbind();
    _transactionChangeNotifier.dispose();
    _budgetChangeNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<ApiClient>.value(value: widget.apiClient),
        RepositoryProvider<AuthRepository>.value(value: _authRepository),
        RepositoryProvider<CategoryRepository>.value(
          value: _categoryRepository,
        ),
        RepositoryProvider<TransactionRepository>.value(
          value: _transactionRepository,
        ),
        RepositoryProvider<DashboardRepository>.value(
          value: _dashboardRepository,
        ),
        RepositoryProvider<BudgetRepository>.value(value: _budgetRepository),
        RepositoryProvider<MlRepository>.value(value: _mlRepository),
        RepositoryProvider<SpendingPatternRepository>.value(
          value: _spendingRepository,
        ),
        RepositoryProvider<TransactionChangeNotifier>.value(
          value: _transactionChangeNotifier,
        ),
        RepositoryProvider<BudgetChangeNotifier>.value(
          value: _budgetChangeNotifier,
        ),
      ],
      child: BlocProvider<AuthCubit>(
        lazy: false,
        create: (_) {
          final cubit = AuthCubit(authRepository: _authRepository);
          widget.authSessionBinder?.bind(cubit);
          return cubit;
        },
        child: BlocBuilder<AuthCubit, AuthState>(
          buildWhen: (previous, current) =>
              previous.user?.id != current.user?.id,
          builder: (context, session) => MultiBlocProvider(
            // Recreate financial state and navigation on account/session changes.
            key: ValueKey(session.user?.id),
            providers: [
              BlocProvider<SpendingPatternCubit>(
                create: (_) => SpendingPatternCubit(
                  repository: _spendingRepository,
                  changes: _transactionChangeNotifier,
                ),
              ),
              BlocProvider<CategoryCubit>(
                lazy: false,
                create: (_) =>
                    CategoryCubit(categoryRepository: _categoryRepository),
              ),
              BlocProvider<TransactionCubit>(
                lazy: false,
                create: (_) => TransactionCubit(
                  transactionRepository: _transactionRepository,
                  changeNotifier: _transactionChangeNotifier,
                ),
              ),
              BlocProvider<DashboardCubit>(
                lazy: false,
                create: (_) => DashboardCubit(
                  dashboardRepository: _dashboardRepository,
                  changeNotifier: _transactionChangeNotifier,
                  budgetChangeNotifier: _budgetChangeNotifier,
                ),
              ),
              BlocProvider<BudgetCubit>(
                lazy: false,
                create: (_) => BudgetCubit(
                  budgetRepository: _budgetRepository,
                  changeNotifier: _transactionChangeNotifier,
                  budgetChangeNotifier: _budgetChangeNotifier,
                ),
              ),
              BlocProvider<MlCubit>(
                lazy: false,
                create: (_) => MlCubit(
                  mlRepository: _mlRepository,
                  changeNotifier: _transactionChangeNotifier,
                  // `monthly_budget` adalah input prediksi, jadi perubahan anggaran
                  // harus menyegarkan halaman forecasting juga.
                  budgetChangeNotifier: _budgetChangeNotifier,
                ),
              ),
            ],
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
