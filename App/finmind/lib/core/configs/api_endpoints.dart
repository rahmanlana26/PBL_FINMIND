/// Daftar path endpoint backend FinMind (`finmind-BE`).
///
/// Semua path relatif terhadap [ApiConfig.baseUrl] dan sudah memuat prefiks
/// `/api`, sehingga dapat langsung dipakai sebagai argumen [ApiClient].
///
/// Sumber kebenaran: `app/routers/*.py` pada repositori backend.
class ApiEndpoints {
  ApiEndpoints._();

  // ── Autentikasi (`app/routers/auth.py`) ──
  /// `POST` — login REST API. Body: `{ "email": String, "password": String }`.
  static const String login = '/api/auth/login';
  static const String register = '/api/auth/register';

  /// `GET` — profil pengguna aktif (butuh Bearer token).
  static const String me = '/api/auth/me';

  /// `POST` — logout. Backend hanya menghapus cookie, token di klien harus
  /// dibersihkan sendiri oleh [TokenStorage].
  static const String logout = '/api/auth/logout';

  // ── Transaksi (`app/routers/transactions.py`) ──
  /// `GET` (filter: `target_month`, `jenis`, `kategori`, `limit`, `offset`)
  /// dan `POST`.
  static const String transactions = '/api/transactions';

  /// `PUT` & `DELETE` per id.
  static String transaction(int id) => '/api/transactions/$id';

  // ── Kategori (`app/routers/categories.py`) ──
  /// `GET` (filter: `jenis`) dan `POST`.
  static const String categories = '/api/categories';

  /// `PUT` & `DELETE` per id.
  static String category(int id) => '/api/categories/$id';

  // ── Anggaran (`app/routers/budgets.py`) ──
  /// `GET` seluruh periode & `POST` (body: `periode_bulan`, `monthly_budget`).
  static const String budgets = '/api/budgets';

  /// `GET` & `PUT` untuk satu periode `YYYY-MM`.
  static String budget(String periodeBulan) => '/api/budgets/$periodeBulan';

  // ── Dashboard (`app/routers/dashboard.py`) ──
  /// `GET` ringkasan mahasiswa (query: `target_month=YYYY-MM`).
  static const String dashboardSummary = '/api/dashboard/summary';

  /// `GET` ringkasan agregat platform (khusus role `admin`).
  static const String dashboardAdminSummary = '/api/dashboard/admin/summary';

  // ── Machine Learning (`app/routers/ml_predictions.py`) ──
  /// `POST` prediksi (query: `target_month=YYYY-MM`).
  static const String mlPredict = '/api/ml/predict';

  /// `GET` prediksi tersimpan untuk satu periode `YYYY-MM`.
  static String mlPredictions(String periodeBulan) =>
      '/api/ml/predictions/$periodeBulan';

  static const String spendingPattern = '/api/analysis/spending-pattern';

  // ── Kesehatan layanan (`app/main.py`) ──
  /// `GET` status backend.
  static const String health = '/api/health';

  /// `GET` status integrasi layanan FinMind-ML.
  static const String healthMl = '/api/health/ml';
}
