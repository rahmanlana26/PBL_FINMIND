import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';

import '../support/fake_api.dart';
import 'support/live_backend.dart';

/// Fase 5.2 — pengujian autentikasi terhadap backend FinMind sungguhan.
///
/// Seluruh tes memakai `ApiClient` + `AuthRepository` asli, sehingga jalur
/// kode yang diuji identik dengan yang dipakai aplikasi. Yang dipalsukan hanya
/// [FakeTokenStorage] karena `flutter_secure_storage` membutuhkan platform
/// channel yang tidak tersedia pada `flutter test`.
///
/// Bila backend tidak berjalan, seluruh grup dilewati dengan pesan yang
/// menjelaskan cara menyalakannya — bukan dilaporkan sebagai kegagalan.
void main() {
  // `skip:` pada `test()` dievaluasi saat deklarasi, jadi keterjangkauan
  // backend harus diketahui lebih dahulu — bukan di `setUpAll`.
  setUpAll(LiveBackend.probe);
  // Akun bawaan dibuat otomatis agar suite tidak bergantung pada akun manual.
  setUpAll(LiveBackend.ensureDefaultAccount);

  group('Fase 5.2 Autentikasi (backend nyata)', () {
    test('5.2.1 login benar mengembalikan token dan profil', () async {
      final storage = FakeTokenStorage();
      final repository = LiveBackend.authRepository(tokenStorage: storage);

      final response = await repository.login(
        email: LiveBackend.email,
        password: LiveBackend.password,
      );

      expect(response.accessToken, isNotEmpty);
      expect(response.tokenType.toLowerCase(), 'bearer');
      expect(response.user.email, LiveBackend.email);
      expect(response.user.nama, isNotEmpty);
      expect(response.user.role, UserRole.mahasiswa);
      expect(
        response.user.createdAt,
        isNotNull,
        reason: 'Backend /api/auth/login mengirim created_at',
      );
    }, skip: LiveBackend.skipOrRun);

    test('5.2.2 login salah ditolak 401 tanpa menyimpan token', () async {
      final storage = FakeTokenStorage();
      final repository = LiveBackend.authRepository(tokenStorage: storage);

      await expectLater(
        repository.login(email: LiveBackend.email, password: 'salah-sekali'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.unauthorized)
              .having((e) => e.statusCode, 'statusCode', 401),
        ),
      );
      expect(await storage.hasToken(), isFalse);
    }, skip: LiveBackend.skipOrRun);

    test('5.2.3 JWT tersimpan dan dipakai pada header Authorization', () async {
      final storage = FakeTokenStorage();
      final repository = LiveBackend.authRepository(tokenStorage: storage);

      await repository.login(
        email: LiveBackend.email,
        password: LiveBackend.password,
      );

      final token = await storage.readToken();
      expect(token, isNotNull);
      // JWT terdiri dari tiga segmen yang dipisahkan titik.
      expect(token!.split('.'), hasLength(3));
      expect(await storage.readAuthorizationHeader(), 'Bearer $token');
    }, skip: LiveBackend.skipOrRun);

    test('5.2.4 GET /api/auth/me memakai token tersimpan', () async {
      final storage = FakeTokenStorage();
      final repository = LiveBackend.authRepository(tokenStorage: storage);

      await repository.login(
        email: LiveBackend.email,
        password: LiveBackend.password,
      );
      final user = await repository.me();

      expect(user.email, LiveBackend.email);
      expect(user.nama, isNotEmpty);
      expect(user.createdAt, isNotNull);
    }, skip: LiveBackend.skipOrRun);

    test('5.2.5 auto-login: token lama dipakai ulang', () async {
      final storage = FakeTokenStorage();
      final first = LiveBackend.authRepository(tokenStorage: storage);
      await first.login(email: LiveBackend.email, password: LiveBackend.password);

      // Simulasi aplikasi dibuka ulang: repositori baru membaca token yang
      // sama dari penyimpanan.
      final second = LiveBackend.authRepository(tokenStorage: storage);
      expect(await second.hasSession(), isTrue);
      final user = await second.me();
      expect(user.email, LiveBackend.email);
    }, skip: LiveBackend.skipOrRun);

    test('5.2.6 logout menghapus token lokal', () async {
      final storage = FakeTokenStorage();
      final repository = LiveBackend.authRepository(tokenStorage: storage);

      await repository.login(
        email: LiveBackend.email,
        password: LiveBackend.password,
      );
      expect(await repository.hasSession(), isTrue);

      await repository.logout();

      expect(await repository.hasSession(), isFalse);
      expect(await repository.readToken(), isNull);
    }, skip: LiveBackend.skipOrRun);

    test('5.2.7 token rusak ditolak 401 dan token dibersihkan', () async {
      final storage = FakeTokenStorage(token: 'token.palsu.tidak.sah');
      var unauthorizedCalls = 0;
      final client = ApiClient(
        baseUrl: LiveBackend.baseUrl,
        tokenStorage: storage,
        onUnauthorized: () => unauthorizedCalls++,
      );
      final repository = LiveBackend.authRepository(
        client: client,
        tokenStorage: storage,
      );

      await expectLater(
        repository.me(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.unauthorized,
          ),
        ),
      );

      expect(unauthorizedCalls, 1, reason: 'onUnauthorized dipanggil sekali');
      expect(
        await storage.hasToken(),
        isFalse,
        reason: 'ApiClient menghapus token pada HTTP 401',
      );
    }, skip: LiveBackend.skipOrRun);

    test('5.2.8 HTTP 401 pada endpoint terproteksi tanpa token', () async {
      final storage = FakeTokenStorage();
      final repository = LiveBackend.authRepository(tokenStorage: storage);

      await expectLater(
        repository.me(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.unauthorized,
          ),
        ),
      );
    }, skip: LiveBackend.skipOrRun);

    test('5.2.9 server tidak tersedia menjadi network error', () async {
      // Port tertutup pada host lokal: koneksi ditolak, bukan timeout.
      final client = ApiClient(
        baseUrl: 'http://127.0.0.1:1',
        tokenStorage: FakeTokenStorage(),
      );

      await expectLater(
        client.get('/api/health', authenticated: false),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            anyOf(ApiErrorType.network, ApiErrorType.timeout),
          ),
        ),
      );
    });

    test('5.2.10 timeout diterjemahkan menjadi ApiErrorType.timeout', () async {
      // 10.255.255.1 adalah alamat non-routable: paket dibuang sehingga
      // koneksi berakhir sebagai timeout, bukan penolakan.
      final client = ApiClient(
        baseUrl: 'http://10.255.255.1:8000',
        tokenStorage: FakeTokenStorage(),
      );
      client.dio.options.connectTimeout = const Duration(milliseconds: 400);

      await expectLater(
        client.get('/api/health', authenticated: false),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.timeout,
          ),
        ),
      );
    });
  });
}
