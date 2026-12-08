import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/di/app_dependencies.dart';
import 'package:finmind/core/di/auth_session_binder.dart';
import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/presentation/bloc/auth/auth_cubit.dart';
import 'package:finmind/presentation/bloc/auth/auth_state.dart';

import 'support/fake_api.dart';
import 'support/fake_repositories.dart';

void main() {
  group('AuthSessionBinder', () {
    test('notifikasi diabaikan bila belum ada cubit terdaftar', () {
      final binder = AuthSessionBinder();

      expect(binder.isBound, isFalse);
      // Tidak boleh melempar walau belum ada cubit.
      binder.notifySessionExpired();
    });

    test('bind membuat isBound bernilai true dan unbind mengembalikannya', () {
      final binder = AuthSessionBinder();
      final cubit = AuthCubit(authRepository: FakeAuthRepository());

      binder.bind(cubit);
      expect(binder.isBound, isTrue);

      binder.unbind();
      expect(binder.isBound, isFalse);

      cubit.close();
    });

    test('notifikasi diteruskan ke AuthCubit.handleSessionExpired', () async {
      final binder = AuthSessionBinder();
      final cubit = AuthCubit(
        authRepository: FakeAuthRepository(
          user: FakeModels.user(role: UserRole.mahasiswa),
        ),
      );
      await cubit.checkSession();
      expect(cubit.state.isAuthenticated, isTrue);

      binder.bind(cubit);
      binder.notifySessionExpired();

      expect(cubit.state.status, AuthStatus.unauthenticated);
      expect(cubit.state.error?.sessionExpired, isTrue);
      expect(cubit.state.error?.statusCode, 401);

      await cubit.close();
    });

    test('notifikasi tidak menyentuh cubit yang sudah ditutup', () async {
      final binder = AuthSessionBinder();
      final cubit = AuthCubit(
        authRepository: FakeAuthRepository(
          user: FakeModels.user(role: UserRole.mahasiswa),
        ),
      );
      await cubit.checkSession();
      binder.bind(cubit);
      await cubit.close();

      // Cubit sudah closed; memanggil emit akan melempar StateError bila
      // binder tidak memeriksa `isClosed`.
      expect(binder.notifySessionExpired, returnsNormally);
    });
  });

  group('AppDependencies dengan AuthSessionBinder', () {
    /// Membangun `AppDependencies` yang memakai [AuthSessionBinder] seperti
    /// konfigurasi `main.dart`.
    Widget buildApp({
      required AuthSessionBinder binder,
      required ApiClient apiClient,
    }) {
      return AppDependencies(
        apiClient: apiClient,
        authSessionBinder: binder,
        child: const MaterialApp(home: Scaffold(body: SizedBox.shrink())),
      );
    }

    testWidgets('AuthCubit terdaftar ke binder sejak awal', (tester) async {
      final binder = AuthSessionBinder();
      final apiClient = buildTestApiClient(adapter: FakeResponseAdapter.ok([]));

      await tester.pumpWidget(buildApp(binder: binder, apiClient: apiClient));

      expect(binder.isBound, isTrue);
      final context = tester.element(find.byType(Scaffold));
      expect(AppDependencies.authOf(context), isA<AuthCubit>());
    });

    testWidgets(
      'ApiClient tersedia lewat context dan sama dengan yang diberi',
      (tester) async {
        final binder = AuthSessionBinder();
        final apiClient = buildTestApiClient(
          adapter: FakeResponseAdapter.ok([]),
        );

        await tester.pumpWidget(buildApp(binder: binder, apiClient: apiClient));
        final context = tester.element(find.byType(Scaffold));

        expect(AppDependencies.apiClientOf(context), same(apiClient));
      },
    );

    testWidgets(
      '401 pada ApiClient membuat AuthCubit menjadi unauthenticated',
      (tester) async {
        // Klien yang selalu membalas 401 (mis. token kedaluwarsa).
        final binder = AuthSessionBinder();
        final apiClient = buildTestApiClient(
          adapter: FakeResponseAdapter.error(401, 'Token kedaluwarsa.'),
          onUnauthorized: () => binder.notifySessionExpired(),
        );

        await tester.pumpWidget(buildApp(binder: binder, apiClient: apiClient));
        final context = tester.element(find.byType(Scaffold));
        final auth = AppDependencies.authOf(context);

        // Sesi awal: pengguna dianggap sudah login.
        await tester.runAsync(() async {
          await auth.checkSession();
        });

        // `me()` membalas 401 → ApiClient memanggil onUnauthorized → binder →
        // AuthCubit.handleSessionExpired.
        expect(auth.state.isUnauthenticated, isTrue);
        expect(auth.state.error?.statusCode, 401);
      },
    );

    testWidgets('binder dilepas ketika AppDependencies dibongkar', (
      tester,
    ) async {
      final binder = AuthSessionBinder();
      final apiClient = buildTestApiClient(adapter: FakeResponseAdapter.ok([]));

      await tester.pumpWidget(buildApp(binder: binder, apiClient: apiClient));
      expect(binder.isBound, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      expect(binder.isBound, isFalse);
      // Notifikasi setelah bongkar tidak boleh melempar.
      expect(binder.notifySessionExpired, returnsNormally);
    });
  });
}
