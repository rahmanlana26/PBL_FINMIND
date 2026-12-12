import 'dart:io';

import 'package:finmind/core/configs/api_config.dart';
import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/repositories/auth_repository.dart';
import 'package:finmind/data/repositories/budget_repository.dart';
import 'package:finmind/data/repositories/category_repository.dart';
import 'package:finmind/data/repositories/dashboard_repository.dart';
import 'package:finmind/data/repositories/ml_repository.dart';
import 'package:finmind/data/repositories/transaction_repository.dart';

import '../../support/fake_api.dart';

/// Konfigurasi backend FinMind yang dipakai uji integrasi Fase 5.
///
/// Uji integrasi hanya dijalankan bila backend benar-benar hidup, karena
/// kegagalan lingkungan tidak boleh dilaporkan sebagai bug aplikasi. Semua
/// nilai dapat ditimpa lewat `--dart-define`:
///
/// ```
/// flutter test test/integration --dart-define=API_BASE_URL=http://127.0.0.1:8000 \
///   --dart-define=FINMIND_TEST_NIM=244107029999 \
///   --dart-define=FINMIND_TEST_PASSWORD=Test1234
/// ```
class LiveBackend {
  LiveBackend._();

  /// Base URL backend. Default mengikuti [ApiConfig.baseUrl] (127.0.0.1:8000
  /// pada desktop), sehingga `flutter test` di mesin pengembang langsung
  /// menunjuk server lokal.
  static String get baseUrl => ApiConfig.normalizeBaseUrl(
    const String.fromEnvironment('API_BASE_URL', defaultValue: '') == ''
        ? 'http://127.0.0.1:${ApiConfig.backendPort}'
        : const String.fromEnvironment('API_BASE_URL'),
  );

  /// Email akun uji integrasi.
  ///
  /// Nilai bawaan menunjuk akun khusus uji yang dibuat otomatis oleh
  /// [ensureDefaultAccount] (lihat `setUpAll` pada berkas uji), sehingga suite
  /// tetap berjalan walau database baru dibersihkan.
  static const String email = String.fromEnvironment(
    'FINMIND_TEST_EMAIL',
    defaultValue: 'uji.default@finmind.app',
  );

  /// Password akun uji integrasi.
  static const String password = String.fromEnvironment(
    'FINMIND_TEST_PASSWORD',
    defaultValue: 'Test1234',
  );

  /// Email admin, dipakai untuk menyiapkan akun uji terisolasi.
  static const String adminEmail = String.fromEnvironment(
    'FINMIND_TEST_ADMIN_EMAIL',
    defaultValue: 'admin@finmind.app',
  );

  /// Password admin.
  static const String adminPassword = String.fromEnvironment(
    'FINMIND_TEST_ADMIN_PASSWORD',
    defaultValue: 'Admin123',
  );

  /// Membuat (atau memakai ulang) akun mahasiswa khusus untuk satu berkas uji.
  ///
  /// `flutter test` menjalankan beberapa berkas secara paralel. Dashboard dan
  /// prediksi dihitung backend dari **seluruh** transaksi milik satu akun,
  /// sehingga dua berkas yang berbagi akun akan saling menggeser agregat dan
  /// menghasilkan kegagalan yang menyesatkan — bukan cacat aplikasi. Setiap
  /// berkas yang memeriksa agregat karena itu memakai akunnya sendiri.
  ///
  /// Akun dibuat lewat `POST /api/dashboard/admin/users`; bila email sudah ada
  /// (HTTP 409), akun yang ada langsung dipakai sehingga tes tetap idempoten.
  static Future<({String email, String password})> ensureStudentAccount(
    String suffix,
  ) async {
    final email = 'uji$suffix@finmind.app';
    const password = 'Test1234';

    final adminStorage = FakeTokenStorage();
    final admin = AuthRepository(
      apiClient: createClient(tokenStorage: adminStorage),
      tokenStorage: adminStorage,
    );
    await admin.login(email: adminEmail, password: adminPassword);

    final client = createClient(tokenStorage: adminStorage);
    try {
      await client.post(
        '/api/dashboard/admin/users',
        data: {
          'email': email,
          'password': password,
          'nama': 'Uji Integrasi $suffix',
          'role': 'mahasiswa',
        },
      );
    } on ApiException {
      // Sudah ada dari eksekusi sebelumnya; pakai akun yang sama.
    }
    await admin.logout();

    return (email: email, password: password);
  }

  /// Memastikan akun bawaan ([email]) ada.
  ///
  /// Berkas uji yang hanya memakai satu akun (autentikasi & transaksi) memanggil
  /// ini di `setUpAll` agar tidak bergantung pada akun yang dibuat manual.
  /// Idempoten: bila akun sudah ada, pemanggilan dilewati oleh backend (409).
  static Future<void> ensureDefaultAccount() async {
    if (email == 'uji.default@finmind.app') {
      await ensureStudentAccount('.default');
      return;
    }
    // Email kustom dari `--dart-define`: pemanggil menyediakan akunnya sendiri.
  }

  /// Bulan yang dipakai uji. `null` berarti bulan berjalan di server.
  static const String targetMonth = String.fromEnvironment(
    'FINMIND_TEST_MONTH',
    defaultValue: '',
  );

  static bool? _reachable;

  /// `true` bila `/api/health` dapat dijangkau.
  ///
  /// Hasil di-cache karena dipanggil pada setiap `setUpAll` dan tidak boleh
  /// memperlambat seluruh suite.
  static Future<bool> isReachable() async {
    if (_reachable != null) return _reachable!;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
    try {
      final request = await client.getUrl(Uri.parse('$baseUrl/api/health'));
      final response = await request.close().timeout(
        const Duration(seconds: 5),
      );
      await response.drain<void>();
      _reachable = response.statusCode == 200;
    } on Object {
      _reachable = false;
    } finally {
      client.close(force: true);
    }
    return _reachable!;
  }

  /// Pemeriksaan **sinkron** untuk argumen `skip:` pada `test()`.
  ///
  /// `skip:` dievaluasi saat deklarasi tes, jauh sebelum `setUpAll` berjalan,
  /// sehingga hasil `isReachable()` yang asinkron belum tersedia. Karena itu
  /// `main()` wajib memanggil [probe] lebih dahulu; [skipOrRun] lalu hanya
  /// membaca hasilnya.
  ///
  /// Mengembalikan `false` (tes dijalankan) bila [probe] belum dipanggil, agar
  /// tes tidak pernah hilang diam-diam: kegagalan koneksi akan muncul sebagai
  /// kegagalan tes yang jelas.
  static dynamic get skipOrRun => _reachable == false ? skipReason : false;

  /// Menjalankan [isReachable] sekali dan menyimpan hasilnya.
  static Future<void> probe() async {
    await isReachable();
  }

  /// Alasan uji dilewati, dipakai pada pesan `skip`.
  static String get skipReason =>
      'Backend FinMind tidak berjalan di $baseUrl. '
      'Jalankan backend lebih dahulu, lalu ulangi dengan '
      '--dart-define=API_BASE_URL=http://host:8000.';

  /// Membuat [ApiClient] yang benar-benar menghubungi jaringan.
  static ApiClient createClient({FakeTokenStorage? tokenStorage}) {
    return ApiClient(
      baseUrl: baseUrl,
      tokenStorage: tokenStorage ?? FakeTokenStorage(),
    );
  }

  /// Repositori yang sudah terhubung ke backend sungguhan.
  static AuthRepository authRepository({
    ApiClient? client,
    FakeTokenStorage? tokenStorage,
  }) {
    final storage = tokenStorage ?? FakeTokenStorage();
    return AuthRepository(
      apiClient: client ?? createClient(tokenStorage: storage),
      tokenStorage: storage,
    );
  }

  static TransactionRepository transactionRepository(ApiClient client) =>
      TransactionRepository(apiClient: client);

  static CategoryRepository categoryRepository(ApiClient client) =>
      CategoryRepository(apiClient: client);

  static BudgetRepository budgetRepository(ApiClient client) =>
      BudgetRepository(apiClient: client);

  static DashboardRepository dashboardRepository(ApiClient client) =>
      DashboardRepository(apiClient: client);

  static MlRepository mlRepository(ApiClient client) =>
      MlRepository(apiClient: client);
}
