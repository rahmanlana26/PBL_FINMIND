import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/presentation/bloc/auth/auth_cubit.dart';
import 'package:finmind/presentation/bloc/auth/auth_state.dart';

import 'support/fake_repositories.dart';

void main() {
  group('AuthCubit.checkSession', () {
    test('tanpa token langsung unauthenticated tanpa request me()', () async {
      final repo = FakeAuthRepository(hasToken: false);
      final cubit = AuthCubit(authRepository: repo);

      expect(cubit.state.status, AuthStatus.unknown);
      expect(cubit.state.isChecking, isTrue);

      await cubit.checkSession();

      expect(cubit.state.status, AuthStatus.unauthenticated);
      expect(cubit.state.user, isNull);
      expect(cubit.state.error, isNull);
      expect(repo.meCalls, 0);
    });

    test('token valid memulihkan sesi dan mengisi user', () async {
      final user = FakeModels.user(role: UserRole.admin);
      final repo = FakeAuthRepository(hasToken: true, user: user);
      final cubit = AuthCubit(authRepository: repo);

      await cubit.checkSession();

      expect(cubit.state.status, AuthStatus.authenticated);
      expect(cubit.state.user, user);
      expect(cubit.state.role, UserRole.admin);
      expect(cubit.state.isAdmin, isTrue);
      expect(repo.meCalls, 1);
    });

    test('401 saat pemeriksaan sesi menjadi unauthenticated + error', () async {
      final repo = FakeAuthRepository(meError: kUnauthorizedError);
      final cubit = AuthCubit(authRepository: repo);

      await cubit.checkSession();

      expect(cubit.state.status, AuthStatus.unauthenticated);
      expect(cubit.state.user, isNull);
      expect(cubit.state.error?.sessionExpired, isTrue);
      expect(cubit.state.error?.statusCode, 401);
    });

    test(
      'kegagalan jaringan tetap unauthenticated dan error tersimpan',
      () async {
        final repo = FakeAuthRepository(meError: kNetworkError);
        final cubit = AuthCubit(authRepository: repo);

        await cubit.checkSession();

        expect(cubit.state.status, AuthStatus.unauthenticated);
        expect(cubit.state.error?.type, ApiErrorType.network);
        expect(cubit.state.error?.message, contains('Periksa koneksi'));
      },
    );
  });

  group('AuthCubit.login', () {
    test('berhasil mengisi user dan role mahasiswa', () async {
      final repo = FakeAuthRepository();
      final cubit = AuthCubit(authRepository: repo);

      await cubit.login(email: ' arya@finmind.app ', password: 'rahasia');

      expect(cubit.state.status, AuthStatus.authenticated);
      expect(cubit.state.user?.email, 'arya.ramadhan@finmind.app');
      expect(cubit.state.role, UserRole.mahasiswa);
      expect(cubit.state.isSubmitting, isFalse);
      expect(cubit.state.error, isNull);
      expect(repo.loginCalls, 1);
      expect(repo.lastEmail, ' arya@finmind.app ');
      expect(repo.lastPassword, 'rahasia');
    });

    test('memancarkan isSubmitting lalu state akhir saat berhasil', () async {
      final cubit = AuthCubit(authRepository: FakeAuthRepository());
      final states = <AuthState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.login(email: 'budi@mail.com', password: 'x');
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(states.first.isSubmitting, isTrue);
      expect(states.last.status, AuthStatus.authenticated);
      expect(states.last.isSubmitting, isFalse);
    });

    test('gagal validasi menyimpan pesan dari backend', () async {
      final repo = FakeAuthRepository(loginError: kValidationError);
      final cubit = AuthCubit(authRepository: repo);

      await cubit.login(email: 'budi@mail.com', password: 'salah');

      expect(cubit.state.status, AuthStatus.unauthenticated);
      expect(cubit.state.user, isNull);
      expect(cubit.state.error?.message, 'Nominal harus lebih dari nol.');
      expect(cubit.state.isSubmitting, isFalse);
    });

    test('401 saat login menandai sessionExpired', () async {
      final repo = FakeAuthRepository(loginError: kUnauthorizedError);
      final cubit = AuthCubit(authRepository: repo);

      await cubit.login(email: 'budi@mail.com', password: 'salah');

      expect(cubit.state.error?.sessionExpired, isTrue);
    });

    test('panggilan login kedua diabaikan selama masih submitting', () async {
      final repo = FakeAuthRepository();
      final cubit = AuthCubit(authRepository: repo);

      final first = cubit.login(email: 'budi@mail.com', password: 'x');
      final second = cubit.login(email: 'budi@mail.com', password: 'x');
      await Future.wait([first, second]);

      expect(repo.loginCalls, 1);
    });
  });

  group('AuthCubit.logout', () {
    test('berhasil mengosongkan user dan menjadi unauthenticated', () async {
      final repo = FakeAuthRepository();
      final cubit = AuthCubit(authRepository: repo);
      await cubit.login(email: 'budi@mail.com', password: 'x');
      expect(cubit.state.isAuthenticated, isTrue);

      await cubit.logout();

      expect(cubit.state.status, AuthStatus.unauthenticated);
      expect(cubit.state.user, isNull);
      expect(cubit.state.error, isNull);
      expect(repo.logoutCalls, 1);
    });

    test('kegagalan server tetap membuat pengguna keluar', () async {
      final repo = FakeAuthRepository(
        logoutError: const ApiException(
          'Kesalahan server.',
          type: ApiErrorType.server,
          statusCode: 500,
        ),
      );
      final cubit = AuthCubit(authRepository: repo);
      await cubit.login(email: 'budi@mail.com', password: 'x');

      await cubit.logout();

      expect(cubit.state.status, AuthStatus.unauthenticated);
      expect(cubit.state.user, isNull);
      expect(cubit.state.error?.type, ApiErrorType.server);
    });
  });

  group('AuthCubit.refreshProfile', () {
    test('tidak memanggil me() bila belum login', () async {
      final repo = FakeAuthRepository();
      final cubit = AuthCubit(authRepository: repo);

      await cubit.refreshProfile();

      expect(repo.meCalls, 0);
      expect(cubit.state.status, AuthStatus.unknown);
    });

    test('memperbarui user tanpa mengubah status', () async {
      final repo = FakeAuthRepository();
      final cubit = AuthCubit(authRepository: repo);
      await cubit.login(email: 'budi@mail.com', password: 'x');

      repo.user = FakeModels.user(nama: 'Nama Baru');
      await cubit.refreshProfile();

      expect(cubit.state.status, AuthStatus.authenticated);
      expect(cubit.state.user?.nama, 'Nama Baru');
      expect(repo.meCalls, 1);
    });

    test('401 saat refresh mengeluarkan pengguna', () async {
      final repo = FakeAuthRepository();
      final cubit = AuthCubit(authRepository: repo);
      await cubit.login(email: 'budi@mail.com', password: 'x');

      repo.meError = kUnauthorizedError;
      await cubit.refreshProfile();

      expect(cubit.state.status, AuthStatus.unauthenticated);
      expect(cubit.state.error?.sessionExpired, isTrue);
    });
  });

  group('AuthCubit.handleSessionExpired', () {
    test('menandai sesi berakhir bila sebelumnya login', () async {
      final cubit = AuthCubit(authRepository: FakeAuthRepository());
      await cubit.login(email: 'budi@mail.com', password: 'x');

      cubit.handleSessionExpired();

      expect(cubit.state.status, AuthStatus.unauthenticated);
      expect(cubit.state.error?.sessionExpired, isTrue);
      expect(cubit.state.error?.statusCode, 401);
    });

    test('tidak memancarkan state baru bila memang belum login', () async {
      final cubit = AuthCubit(authRepository: FakeAuthRepository());
      final states = <AuthState>[];
      final sub = cubit.stream.listen(states.add);

      cubit.handleSessionExpired();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(states, isEmpty);
      expect(cubit.state.status, AuthStatus.unknown);
    });
  });
}
