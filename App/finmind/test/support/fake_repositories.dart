import 'dart:async';

import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/budget_prediction.dart';
import 'package:finmind/data/models/category.dart';
import 'package:finmind/data/models/dashboard_summary.dart';
import 'package:finmind/data/models/login_response.dart';
import 'package:finmind/data/models/ml_prediction.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/data/models/user.dart';
import 'package:finmind/data/repositories/auth_repository.dart';
import 'package:finmind/data/repositories/budget_repository.dart';
import 'package:finmind/data/repositories/category_repository.dart';
import 'package:finmind/data/repositories/dashboard_repository.dart';
import 'package:finmind/data/repositories/ml_repository.dart';
import 'package:finmind/data/repositories/transaction_repository.dart';

/// Factory DTO contoh yang dipakai bersama oleh tes cubit.
///
/// Nilai sengaja deterministik dan tidak bergantung waktu agar state cubit
/// dapat dibandingkan langsung dengan `equals`.
abstract final class FakeModels {
  static User user({
    int id = 1,
    String? nim = '244107020195',
    String email = 'arya.ramadhan@finmind.app',
    String nama = 'Arya Ramadhan',
    UserRole role = UserRole.mahasiswa,
  }) => User(id: id, email: email, nim: nim, nama: nama, role: role);

  static LoginResponse loginResponse({
    String token = 'token-baru',
    User? user,
  }) => LoginResponse(
    accessToken: token,
    tokenType: 'bearer',
    redirectUrl: '/mahasiswa/dashboard',
    user: user ?? FakeModels.user(),
  );

  static Category category({
    int id = 3,
    String nama = 'Makanan & Minuman',
    TransactionType jenis = TransactionType.expense,
    int? userId = 1,
    bool isDefault = false,
  }) => Category(
    id: id,
    nama: nama,
    jenis: jenis,
    ikon: 'restaurant',
    warna: '#3b82f6',
    userId: userId,
    isDefault: isDefault,
  );

  static Transaction transaction({
    int id = 10,
    int userId = 1,
    String kategori = 'Makanan & Minuman',
    double nominal = 18000,
    DateTime? tanggal,
    TransactionType jenis = TransactionType.expense,
    String catatan = '',
  }) => Transaction(
    id: id,
    userId: userId,
    kategori: kategori,
    nominal: nominal,
    tanggal: tanggal ?? DateTime(2024, 10, 29, 12, 45),
    jenis: jenis,
    catatan: catatan,
  );

  static DashboardSummary dashboardSummary({
    String targetMonth = '2024-10',
    double totalIncome = 3800000,
    double currentExpense = 1350000,
    List<Transaction> recentTransactions = const [],
  }) => DashboardSummary(
    targetMonth: targetMonth,
    totalIncome: totalIncome,
    currentExpense: currentExpense,
    netCashflow: totalIncome - currentExpense,
    monthlyBudget: 2000000,
    realRemainingBudget: 650000,
    mlPredictedExpense: 1500000,
    projectedEndBalance: 2300000,
    actualUtilizationPct: 67.5,
    projectedUtilizationPct: 75,
    riskStatus: RiskStatus.safe,
    mlMode: 'linear',
    recentTransactions: recentTransactions,
  );

  static BudgetPrediction budget({
    int id = 5,
    String periodeBulan = '2024-10',
    double monthlyBudget = 2000000,
    double currentExpense = 1350000,
    double mlPredictedExpense = 1500000,
    double? projectedEndBalance = 2300000,
    double? realRemainingBudget,
    double? projected7dExpense,
    double? lowerBound,
    double? upperBound,
    RiskStatus riskStatus = RiskStatus.safe,
    ModelStatus modelStatus = ModelStatus.ok,
    PredictionState predictionState = PredictionState.never,
    String? usageWarning,
    Map<String, dynamic> categoryPredictions = const {},
    String? asOfDate,
    int? historyDays,
    int? transactionCount,
    bool? amountsConsistent,
  }) => BudgetPrediction(
    id: id,
    userId: 1,
    periodeBulan: periodeBulan,
    monthlyBudget: monthlyBudget,
    currentExpense: currentExpense,
    mlPredictedExpense: mlPredictedExpense,
    projectedEndBalance: projectedEndBalance ?? 0,
    realRemainingBudget:
        realRemainingBudget ?? (monthlyBudget - currentExpense),
    projected7dExpense: projected7dExpense,
    lowerBound: lowerBound,
    upperBound: upperBound,
    riskStatus: riskStatus,
    modelStatus: modelStatus,
    predictionState: predictionState,
    usageWarning: usageWarning,
    categoryPredictions: categoryPredictions,
    asOfDate: asOfDate,
    historyDays: historyDays,
    transactionCount: transactionCount,
    amountsConsistent: amountsConsistent,
  );

  /// Membangun `category_predictions` sesuai bentuk backend:
  /// `{month, total_actual, total_projected, breakdown, by_category}`.
  ///
  /// [breakdown] adalah **daftar** baris `{kategori, actual_expense,
  /// predicted_expense, share_percent}`.
  static Map<String, dynamic> categoryPredictions(
    List<Map<String, dynamic>> breakdown, {
    String month = '2024-10',
  }) {
    final totalActual = breakdown.fold<double>(
      0,
      (sum, item) => sum + (item['actual_expense'] as num).toDouble(),
    );
    final totalProjected = breakdown.fold<double>(
      0,
      (sum, item) => sum + (item['predicted_expense'] as num).toDouble(),
    );
    return {
      'month': month,
      'total_actual': totalActual,
      'total_projected': totalProjected,
      'breakdown': breakdown,
      'by_category': {
        for (final item in breakdown)
          item['kategori'] as String: item['predicted_expense'],
      },
    };
  }

  static MlPrediction mlPrediction({
    String periodeBulan = '2024-10',
    ModelStatus modelStatus = ModelStatus.ok,
    PredictionState predictionState = PredictionState.fresh,
    RiskStatus riskStatus = RiskStatus.safe,
    double? projected7dExpense = 900000,
    double? lowerBound = 800000,
    double? upperBound = 1100000,
    double? tolerance = 150000,
    double? recentWeeklyPace = 960000,
    double? deviationPct = -6.0,
    String? level = 'normal',
    String? levelRule = 'Laju 28 hari dalam rentang wajar',
    String? usageWarning,
    List<CategoryPredictionItem> categoryPredictions = const [],
  }) => MlPrediction(
    periodeBulan: periodeBulan,
    modelMode: 'linear',
    algorithm: 'RandomForestRegressor',
    trainingSamples: 120,
    monthlyBudget: 2000000,
    currentExpense: 1350000,
    mlPredictedExpense: 1500000,
    projected7dExpense: projected7dExpense,
    lowerBound: lowerBound,
    upperBound: upperBound,
    tolerance: tolerance,
    recentWeeklyPace: recentWeeklyPace,
    deviationPct: deviationPct,
    level: level,
    levelRule: levelRule,
    realRemainingBudget: 650000,
    projectedEndBalance: 2300000,
    riskStatus: riskStatus,
    modelStatus: modelStatus,
    predictionState: predictionState,
    usageWarning: usageWarning,
    asOfDate: '2024-10-31',
    historyDays: 45,
    transactionCount: 120,
    categoryPredictions: categoryPredictions,
  );

  /// Rincian kategori untuk `MlPrediction.category_predictions` (bentuk list).
  static List<CategoryPredictionItem> mlCategoryPredictions() => const [
    CategoryPredictionItem(
      kategori: 'Makanan & Minuman',
      actualExpense: 600000,
      predictedExpense: 700000,
      sharePercent: 44.4,
    ),
    CategoryPredictionItem(
      kategori: 'Transportasi',
      actualExpense: 450000,
      predictedExpense: 500000,
      sharePercent: 33.3,
    ),
    CategoryPredictionItem(
      kategori: 'Hiburan',
      actualExpense: 300000,
      predictedExpense: 300000,
      sharePercent: 22.3,
    ),
  ];
}

/// `AuthRepository` palsu yang hanya mencatat pemanggilan.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.hasToken = true,
    this.user,
    this.loginResponse,
    this.meError,
    this.loginError,
    this.logoutError,
  });

  bool hasToken;
  User? user;
  LoginResponse? loginResponse;
  ApiException? meError;
  ApiException? loginError;
  ApiException? logoutError;

  /// Bila diisi, `login()` menunggu future ini sebelum menjawab. Dipakai tes
  /// widget untuk mengamati state loading (`isSubmitting`).
  Future<void>? loginGate;

  /// Bila diisi, `me()` menunggu future ini sebelum menjawab. Dipakai tes
  /// widget untuk mengamati layar splash selama sesi diperiksa.
  Future<void>? meGate;

  /// Bila diisi, `logout()` menunggu future ini sebelum menjawab. Dipakai tes
  /// widget untuk mengamati status `isSubmitting` selama logout berjalan.
  Future<void>? logoutGate;

  int meCalls = 0;
  int loginCalls = 0;
  int logoutCalls = 0;
  String? lastEmail;
  String? lastPassword;

  @override
  Future<bool> hasSession() async => hasToken;

  @override
  Future<User> me() async {
    meCalls++;
    final error = meError;
    await meGate;
    if (error != null) throw error;
    return user ?? FakeModels.user();
  }

  @override
  Future<LoginResponse> login({
    required String email,
    required String password,
  }) async {
    loginCalls++;
    lastEmail = email;
    lastPassword = password;
    final error = loginError;
    await loginGate;
    if (error != null) throw error;
    return loginResponse ?? FakeModels.loginResponse();
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
    final error = logoutError;
    await logoutGate;
    if (error != null) throw error;
    hasToken = false;
  }

  @override
  Future<String?> readToken() async => hasToken ? 'token-uji' : null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// `CategoryRepository` palsu.
class FakeCategoryRepository implements CategoryRepository {
  FakeCategoryRepository({
    List<Category>? categories,
    this.fetchError,
    this.createError,
    this.updateError,
    this.deleteError,
  }) : categories = categories ?? [FakeModels.category()];

  List<Category> categories;
  ApiException? fetchError;
  ApiException? createError;
  ApiException? updateError;
  ApiException? deleteError;

  int fetchCalls = 0;
  int createCalls = 0;
  int updateCalls = 0;
  int deleteCalls = 0;
  TransactionType? lastJenis;

  /// Bila diisi, `fetchAll()` menunggu future ini sebelum menjawab. Dipakai tes
  /// widget untuk mengamati state loading.
  Future<void>? fetchGate;

  @override
  Future<List<Category>> fetchAll({TransactionType? jenis}) async {
    fetchCalls++;
    lastJenis = jenis;
    final gate = fetchGate;
    if (gate != null) await gate;
    final error = fetchError;
    if (error != null) throw error;
    if (jenis == null) return categories;
    return categories.where((c) => c.jenis == jenis).toList();
  }

  @override
  Future<List<Category>> fetchExpenses() =>
      fetchAll(jenis: TransactionType.expense);

  @override
  Future<List<Category>> fetchIncomes() =>
      fetchAll(jenis: TransactionType.income);

  @override
  Future<Category> create(Category category) async {
    createCalls++;
    final error = createError;
    if (error != null) throw error;
    categories = [...categories, category];
    return category;
  }

  @override
  Future<Category> update(
    int id, {
    String? nama,
    TransactionType? jenis,
    String? ikon,
    String? warna,
  }) async {
    updateCalls++;
    final error = updateError;
    if (error != null) throw error;
    return FakeModels.category(
      id: id,
      nama: nama ?? 'Diperbarui',
      jenis: jenis ?? TransactionType.expense,
    );
  }

  @override
  Future<bool> delete(int id) async {
    deleteCalls++;
    final error = deleteError;
    if (error != null) throw error;
    categories = categories.where((c) => c.id != id).toList();
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// `TransactionRepository` palsu.
class FakeTransactionRepository implements TransactionRepository {
  FakeTransactionRepository({
    List<Transaction>? transactions,
    this.fetchError,
    this.createError,
    this.updateError,
    this.deleteError,
  }) : transactions = transactions ?? [FakeModels.transaction()];

  List<Transaction> transactions;
  ApiException? fetchError;
  ApiException? createError;
  ApiException? updateError;
  ApiException? deleteError;

  int fetchCalls = 0;
  int createCalls = 0;
  int updateCalls = 0;
  int deleteCalls = 0;
  int fetchByIdCalls = 0;
  String? lastTargetMonth;
  TransactionType? lastJenis;
  String? lastKategori;
  int? lastLimit;
  int? lastOffset;
  String? lastUpdateKategori;
  double? lastUpdateNominal;
  DateTime? lastUpdateTanggal;
  String? lastUpdateCatatan;
  Transaction? lastCreateDraft;

  /// Bila diisi, `fetchAll()` menunggu future ini sebelum menjawab. Dipakai tes
  /// widget untuk mengamati state loading.
  Future<void>? fetchGate;

  /// Bila diisi, `delete()` menunggu future ini sebelum menjawab.
  Future<void>? deleteGate;

  @override
  Future<List<Transaction>> fetchAll({
    String? targetMonth,
    TransactionType? jenis,
    String? kategori,
    int limit = 100,
    int offset = 0,
  }) async {
    fetchCalls++;
    lastTargetMonth = targetMonth;
    lastJenis = jenis;
    lastKategori = kategori;
    lastLimit = limit;
    lastOffset = offset;
    final gate = fetchGate;
    if (gate != null) await gate;
    final error = fetchError;
    if (error != null) throw error;
    return transactions;
  }

  @override
  Future<List<Transaction>> fetchByMonth(
    String targetMonth, {
    TransactionType? jenis,
    String? kategori,
    int limit = 100,
    int offset = 0,
  }) => fetchAll(
    targetMonth: targetMonth,
    jenis: jenis,
    kategori: kategori,
    limit: limit,
    offset: offset,
  );

  @override
  Future<Transaction> fetchById(int id) async {
    fetchByIdCalls++;
    final error = fetchError;
    if (error != null) throw error;
    return transactions.firstWhere(
      (t) => t.id == id,
      orElse: () => transactions.first,
    );
  }

  @override
  Future<Transaction> create(Transaction draft) async {
    createCalls++;
    lastCreateDraft = draft;
    final error = createError;
    if (error != null) throw error;
    transactions = [draft, ...transactions];
    return draft;
  }

  @override
  Future<Transaction> update(
    int id, {
    int? categoryId,
    String? kategori,
    double? nominal,
    DateTime? tanggal,
    TransactionType? jenis,
    String? catatan,
  }) async {
    updateCalls++;
    lastUpdateKategori = kategori;
    lastUpdateNominal = nominal;
    lastUpdateTanggal = tanggal;
    lastUpdateCatatan = catatan;
    final error = updateError;
    if (error != null) throw error;
    final updated = FakeModels.transaction(
      id: id,
      kategori: kategori ?? 'Diperbarui',
      nominal: nominal ?? 0,
      tanggal: tanggal,
      catatan: catatan ?? '',
    );
    transactions = [for (final t in transactions) t.id == id ? updated : t];
    return updated;
  }

  @override
  Future<bool> delete(int id) async {
    deleteCalls++;
    final gate = deleteGate;
    if (gate != null) await gate;
    final error = deleteError;
    if (error != null) throw error;
    transactions = transactions.where((t) => t.id != id).toList();
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// `DashboardRepository` palsu.
class FakeDashboardRepository implements DashboardRepository {
  FakeDashboardRepository({this.summary, this.fetchError});

  DashboardSummary? summary;
  ApiException? fetchError;

  int fetchCalls = 0;
  String? lastTargetMonth;

  /// Bila diisi, `fetchSummary()` menunggu future ini sebelum menjawab. Dipakai
  /// tes widget untuk mengamati state loading.
  Future<void>? fetchGate;

  @override
  Future<DashboardSummary> fetchSummary({String? targetMonth}) async {
    fetchCalls++;
    lastTargetMonth = targetMonth;
    final gate = fetchGate;
    if (gate != null) await gate;
    final error = fetchError;
    if (error != null) throw error;
    return summary ?? FakeModels.dashboardSummary();
  }

  @override
  Future<Never> fetchAdminSummary({String? targetMonth}) async {
    throw UnsupportedError('belum dimodelkan');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// `BudgetRepository` palsu.
class FakeBudgetRepository implements BudgetRepository {
  FakeBudgetRepository({List<BudgetPrediction>? budgets, this.fetchError})
    : budgets = budgets ?? [FakeModels.budget()];

  List<BudgetPrediction> budgets;
  ApiException? fetchError;
  ApiException? upsertError;

  int fetchAllCalls = 0;
  int fetchByMonthCalls = 0;
  int upsertCalls = 0;
  int updateCalls = 0;
  String? lastPeriodeBulan;
  double? lastMonthlyBudget;

  /// Bila diisi, `fetchAll()` menunggu future ini sebelum menjawab. Dipakai tes
  /// widget untuk mengamati state loading.
  Future<void>? fetchGate;

  /// Bila diisi, `upsert()`/`updateMonthlyBudget()` menunggu future ini —
  /// berguna untuk menguji double-submit dan status `isSubmitting`.
  Future<void>? writeGate;

  @override
  Future<List<BudgetPrediction>> fetchAll() async {
    fetchAllCalls++;
    final gate = fetchGate;
    if (gate != null) await gate;
    final error = fetchError;
    if (error != null) throw error;
    return budgets;
  }

  @override
  Future<BudgetPrediction> fetchByMonth(String periodeBulan) async {
    fetchByMonthCalls++;
    lastPeriodeBulan = periodeBulan;
    final gate = fetchGate;
    if (gate != null) await gate;
    final error = fetchError;
    if (error != null) throw error;
    return budgets.firstWhere(
      (b) => b.periodeBulan == periodeBulan,
      orElse: () => FakeModels.budget(periodeBulan: periodeBulan),
    );
  }

  @override
  Future<BudgetPrediction> upsert({
    required String periodeBulan,
    required double monthlyBudget,
  }) async {
    upsertCalls++;
    lastPeriodeBulan = periodeBulan;
    lastMonthlyBudget = monthlyBudget;
    final gate = writeGate;
    if (gate != null) await gate;
    final error = upsertError;
    if (error != null) throw error;
    final saved = FakeModels.budget(
      periodeBulan: periodeBulan,
      monthlyBudget: monthlyBudget,
    );
    budgets = [saved, ...budgets.where((b) => b.periodeBulan != periodeBulan)];
    return saved;
  }

  @override
  Future<BudgetPrediction> updateMonthlyBudget(
    String periodeBulan, {
    required double monthlyBudget,
  }) async {
    updateCalls++;
    lastPeriodeBulan = periodeBulan;
    lastMonthlyBudget = monthlyBudget;
    final gate = writeGate;
    if (gate != null) await gate;
    final error = upsertError;
    if (error != null) throw error;
    final updated = FakeModels.budget(
      periodeBulan: periodeBulan,
      monthlyBudget: monthlyBudget,
    );
    budgets = [
      updated,
      ...budgets.where((b) => b.periodeBulan != periodeBulan),
    ];
    return updated;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// `MlRepository` palsu.
class FakeMlRepository implements MlRepository {
  FakeMlRepository({this.prediction, this.predictError, this.fetchError});

  MlPrediction? prediction;
  ApiException? predictError;
  ApiException? fetchError;

  /// Bila diisi, `predict()` menunggu future ini sebelum menjawab. Dipakai tes
  /// widget untuk mengamati `isPredicting` dan mencegah double submission.
  Completer<void>? predictGate;

  /// Bila diisi, `fetchPrediction()` menunggu future ini sebelum menjawab.
  /// Dipakai tes widget untuk mengamati layar loading.
  Completer<void>? fetchGate;

  int predictCalls = 0;
  int fetchCalls = 0;
  String? lastTargetMonth;
  String? lastPeriodeBulan;

  @override
  Future<MlPrediction> predict({String? targetMonth}) async {
    predictCalls++;
    lastTargetMonth = targetMonth;
    final gate = predictGate;
    if (gate != null) await gate.future;
    final error = predictError;
    if (error != null) throw error;
    return prediction ??
        FakeModels.mlPrediction(periodeBulan: periodeBulanFor(targetMonth));
  }

  @override
  Future<MlPrediction> fetchPrediction(String periodeBulan) async {
    fetchCalls++;
    lastPeriodeBulan = periodeBulan;
    final gate = fetchGate;
    if (gate != null) await gate.future;
    final error = fetchError;
    if (error != null) throw error;
    return prediction ?? FakeModels.mlPrediction(periodeBulan: periodeBulan);
  }

  /// Periode yang dipakai fake saat `targetMonth` kosong.
  static String periodeBulanFor(String? targetMonth) =>
      targetMonth ?? '2024-10';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Kesalahan jaringan standar untuk tes cabang error.
const ApiException kNetworkError = ApiException(
  'Gagal menghubungi server.',
  type: ApiErrorType.network,
);

/// Kesalahan sesi berakhir (HTTP 401).
const ApiException kUnauthorizedError = ApiException(
  'Sesi berakhir.',
  type: ApiErrorType.unauthorized,
  statusCode: 401,
);

/// Kesalahan validasi (HTTP 400/422).
const ApiException kValidationError = ApiException(
  'Nominal harus lebih dari nol.',
  type: ApiErrorType.validation,
  statusCode: 422,
);
