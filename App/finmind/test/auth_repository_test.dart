import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/api_endpoints.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/repositories/auth_repository.dart';

import 'support/fake_api.dart';

Map<String, dynamic> _loginBody({
  String nim = '244107020195',
  String email = 'arya.ramadhan@finmind.app',
  String nama = 'Arya Ramadhan',
  String role = 'mahasiswa',
  String token = 'jwt-abc',
}) => {
  'access_token': token,
  'token_type': 'bearer',
  'redirect_url': '/mahasiswa/dashboard',
  'user': {
    'id': 1,
    'nim': nim,
    'email': email,
    'nama': nama,
    'role': role,
    'created_at': '2024-10-01T08:30:00',
  },
};

void main() {
  test('register mengirim data akun ke server tanpa menyimpan sesi', () async {
    final adapter = FakeResponseAdapter(201, _loginBody()['user']);
    final storage = FakeTokenStorage();
    final repository = AuthRepository(
      apiClient: buildTestApiClient(adapter: adapter, tokenStorage: storage),
    );
    final user = await repository.register(
      nama: ' Arya Ramadhan ',
      email: ' Arya@Finmind.app ',
      password: 'SandiAkun123',
      nim: ' 123 ',
    );
    expect(user.nama, 'Arya Ramadhan');
    expect(adapter.lastRequest!.path, ApiEndpoints.register);
    expect(adapter.lastRequest!.data, {
      'nama': 'Arya Ramadhan',
      'email': 'arya@finmind.app',
      'password': 'SandiAkun123',
      'nim': '123',
    });
    expect(adapter.lastRequest!.headers.containsKey('Authorization'), isFalse);
    expect(await storage.hasToken(), isFalse);
  });

  test('register menampilkan kegagalan duplikat dari server', () async {
    final repository = AuthRepository(
      apiClient: buildTestApiClient(
        adapter: FakeResponseAdapter.error(409, 'Email sudah terdaftar.'),
      ),
    );
    await expectLater(
      repository.register(
        nama: 'Budi',
        email: 'budi@example.com',
        password: 'SandiAkun123',
      ),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Email sudah terdaftar.',
        ),
      ),
    );
  });

  group('AuthRepository.login', () {
    test(
      'mengirim body email+password ke /api/auth/login tanpa token',
      () async {
        final adapter = FakeResponseAdapter.ok(_loginBody());
        final tokenStorage = FakeTokenStorage();
        final repository = AuthRepository(
          apiClient: buildTestApiClient(
            adapter: adapter,
            tokenStorage: tokenStorage,
          ),
          tokenStorage: tokenStorage,
        );

        await repository.login(
          email: '  Arya.Ramadhan@FinMind.app  ',
          password: 'rahasia',
        );

        final request = adapter.lastRequest!;
        expect(request.path, ApiEndpoints.login);
        expect(request.method, 'POST');
        // Email dinormalkan (dipangkas + huruf kecil) seperti backend.
        expect(request.data, {
          'email': 'arya.ramadhan@finmind.app',
          'password': 'rahasia',
        });
        expect(request.headers.containsKey('Authorization'), isFalse);
      },
    );

    test('menyimpan access_token sehingga sesi lokal aktif', () async {
      final adapter = FakeResponseAdapter.ok(_loginBody(token: 'jwt-xyz'));
      final tokenStorage = FakeTokenStorage();
      final repository = AuthRepository(
        apiClient: buildTestApiClient(
          adapter: adapter,
          tokenStorage: tokenStorage,
        ),
        tokenStorage: tokenStorage,
      );

      final response = await repository.login(
        email: 'arya@finmind.app',
        password: 'p',
      );

      expect(response.accessToken, 'jwt-xyz');
      expect(response.user.email, 'arya.ramadhan@finmind.app');
      expect(response.role, UserRole.mahasiswa);
      expect(await tokenStorage.readToken(), 'jwt-xyz');
      expect(await repository.hasSession(), isTrue);
    });

    test('role admin terbaca dan redirect_url bukan route Flutter', () async {
      final adapter = FakeResponseAdapter.ok(
        _loginBody(email: 'admin@finmind.app', role: 'admin'),
      );
      final tokenStorage = FakeTokenStorage();
      final repository = AuthRepository(
        apiClient: buildTestApiClient(
          adapter: adapter,
          tokenStorage: tokenStorage,
        ),
        tokenStorage: tokenStorage,
      );

      final response = await repository.login(
        email: 'admin@finmind.app',
        password: 'p',
      );

      expect(response.isAdmin, isTrue);
      expect(response.user.role, UserRole.admin);
      expect(response.redirectUrl, '/mahasiswa/dashboard');
    });

    test('401 melempar ApiException dengan pesan detail backend', () async {
      final adapter = FakeResponseAdapter.error(
        401,
        'Email atau password tidak valid.',
      );
      final tokenStorage = FakeTokenStorage();
      final repository = AuthRepository(
        apiClient: buildTestApiClient(
          adapter: adapter,
          tokenStorage: tokenStorage,
        ),
        tokenStorage: tokenStorage,
      );

      await expectLater(
        repository.login(email: 'arya@finmind.app', password: 'salah'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.unauthorized)
              .having((e) => e.statusCode, 'statusCode', 401)
              .having(
                (e) => e.message,
                'message',
                'Email atau password tidak valid.',
              ),
        ),
      );
      expect(await tokenStorage.readToken(), isNull);
    });

    test('respons tanpa access_token menjadi invalidResponse', () async {
      final adapter = FakeResponseAdapter.ok({
        'user': {'id': 1},
      });
      final tokenStorage = FakeTokenStorage();
      final repository = AuthRepository(
        apiClient: buildTestApiClient(
          adapter: adapter,
          tokenStorage: tokenStorage,
        ),
        tokenStorage: tokenStorage,
      );

      await expectLater(
        repository.login(email: 'arya@finmind.app', password: 'p'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.invalidResponse,
          ),
        ),
      );
    });

    test(
      'body kosong menjadi invalidResponse, bukan FormatException',
      () async {
        final adapter = FakeResponseAdapter(200, null);
        final tokenStorage = FakeTokenStorage();
        final repository = AuthRepository(
          apiClient: buildTestApiClient(
            adapter: adapter,
            tokenStorage: tokenStorage,
          ),
          tokenStorage: tokenStorage,
        );

        await expectLater(
          repository.login(email: 'arya@finmind.app', password: 'p'),
          throwsA(
            isA<ApiException>().having(
              (e) => e.type,
              'type',
              ApiErrorType.invalidResponse,
            ),
          ),
        );
      },
    );
  });

  group('AuthRepository.me', () {
    test('mengirim Bearer token dan mengurai User', () async {
      final adapter = FakeResponseAdapter.ok({
        'id': 7,
        'nim': '244107020195',
        'nama': 'Arya Ramadhan',
        'role': 'mahasiswa',
        'created_at': null,
      });
      final tokenStorage = FakeTokenStorage(token: 'jwt-abc');
      final repository = AuthRepository(
        apiClient: buildTestApiClient(
          adapter: adapter,
          tokenStorage: tokenStorage,
        ),
        tokenStorage: tokenStorage,
      );

      final user = await repository.me();

      expect(adapter.lastRequest!.path, ApiEndpoints.me);
      expect(adapter.lastRequest!.headers['Authorization'], 'Bearer jwt-abc');
      expect(user.id, 7);
      expect(user.initials, 'AR');
      expect(user.createdAt, isNull);
    });

    test('401 menghapus token dan memberi tahu onUnauthorized', () async {
      var unauthorizedCalled = false;
      final adapter = FakeResponseAdapter.error(
        401,
        'Sesi Anda sudah berakhir.',
      );
      final tokenStorage = FakeTokenStorage(token: 'jwt-abc');
      final repository = AuthRepository(
        apiClient: buildTestApiClient(
          adapter: adapter,
          tokenStorage: tokenStorage,
          onUnauthorized: () => unauthorizedCalled = true,
        ),
        tokenStorage: tokenStorage,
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
      expect(unauthorizedCalled, isTrue);
      expect(await tokenStorage.readToken(), isNull);
    });

    test('respons kosong menjadi invalidResponse', () async {
      final adapter = FakeResponseAdapter(200, null);
      final tokenStorage = FakeTokenStorage(token: 'jwt-abc');
      final repository = AuthRepository(
        apiClient: buildTestApiClient(
          adapter: adapter,
          tokenStorage: tokenStorage,
        ),
        tokenStorage: tokenStorage,
      );

      await expectLater(
        repository.me(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.invalidResponse,
          ),
        ),
      );
    });
  });

  group('AuthRepository.logout', () {
    test('memanggil endpoint logout dan menghapus token lokal', () async {
      final adapter = FakeResponseAdapter.ok({'message': 'Logout berhasil.'});
      final tokenStorage = FakeTokenStorage(token: 'jwt-abc');
      final repository = AuthRepository(
        apiClient: buildTestApiClient(
          adapter: adapter,
          tokenStorage: tokenStorage,
        ),
        tokenStorage: tokenStorage,
      );

      await repository.logout();

      expect(adapter.lastRequest!.path, ApiEndpoints.logout);
      expect(adapter.lastRequest!.method, 'POST');
      expect(await tokenStorage.readToken(), isNull);
      expect(await repository.hasSession(), isFalse);
    });

    test('token tetap dihapus meski server gagal (5xx)', () async {
      final adapter = FakeResponseAdapter.error(500, 'Server error.');
      final tokenStorage = FakeTokenStorage(token: 'jwt-abc');
      final repository = AuthRepository(
        apiClient: buildTestApiClient(
          adapter: adapter,
          tokenStorage: tokenStorage,
        ),
        tokenStorage: tokenStorage,
      );

      await expectLater(
        repository.logout(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.server,
          ),
        ),
      );
      expect(await tokenStorage.readToken(), isNull);
    });

    test('401 saat logout dianggap wajar dan tidak dilempar', () async {
      final adapter = FakeResponseAdapter.error(401, 'Token kedaluwarsa.');
      final tokenStorage = FakeTokenStorage(token: 'jwt-abc');
      final repository = AuthRepository(
        apiClient: buildTestApiClient(
          adapter: adapter,
          tokenStorage: tokenStorage,
        ),
        tokenStorage: tokenStorage,
      );

      await repository.logout();

      expect(await tokenStorage.readToken(), isNull);
    });
  });
}
