import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/theme/app_theme.dart';
import 'package:finmind/core/di/app_dependencies.dart';
import 'package:finmind/core/di/auth_session_binder.dart';
import 'package:finmind/presentation/choses_mode/pages/login_page.dart';
import 'package:finmind/presentation/choses_mode/pages/profile_page.dart';
import 'package:finmind/presentation/choses_mode/pages/root_gate.dart';

import 'support/fake_api.dart';

/// Membuktikan bahwa logout dari halaman profil benar-benar kembali ke
/// [LoginPage] — **tanpa** [ProfilePage] melakukan navigasi sendiri.
///
/// Alur yang diuji adalah alur produksi: `ProfilePage` (di dalam `RootGate`)
/// memanggil `AuthCubit.logout()` → `AuthRepository` menghapus token →
/// `AuthState` menjadi `unauthenticated` → `RootGate` menampilkan login.
void main() {
  /// Profil contoh yang dibalas `GET /api/auth/me`.
  const profil = {
    'id': 7,
    'nim': '244107020195',
    'nama': 'Arya Ramadhan',
    'role': 'mahasiswa',
    'created_at': '2024-10-01T08:30:00',
  };

  Future<RoutingResponseAdapter> pumpApp(
    WidgetTester tester, {
    FakeTokenStorage? tokenStorage,
  }) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final adapter = RoutingResponseAdapter(
      responses: {
        '/api/auth/me': profil,
        '/api/auth/logout': {'message': 'Logout berhasil.'},
      },
    );

    await tester.pumpWidget(
      AppDependencies(
        apiClient: buildTestApiClient(
          adapter: adapter,
          tokenStorage: tokenStorage ?? FakeTokenStorage(token: 'token-valid'),
        ),
        authSessionBinder: AuthSessionBinder(),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: const MediaQueryData(size: Size(390, 900)),
            child: child ?? const SizedBox.shrink(),
          ),
          home: const RootGate(splashDuration: Duration.zero),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return adapter;
  }

  testWidgets('logout dari profil mengembalikan pengguna ke halaman login', (
    tester,
  ) async {
    final adapter = await pumpApp(tester);

    // Sesi dipulihkan dari token tersimpan: bukan halaman login.
    expect(find.byType(LoginPage), findsNothing);
    expect(adapter.requestPaths, contains('/api/auth/me'));

    // Buka halaman profil dari tooltip profil pada app bar.
    await tester.tap(find.byTooltip('Profil Saya').first);
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.text('Arya Ramadhan'), findsWidgets);

    // Logout: tombol → dialog → konfirmasi.
    await tester.tap(find.byKey(ProfilePage.logoutButtonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ProfilePage.confirmLogoutKey));
    await tester.pumpAndSettle();

    // `RootGate` menampilkan login karena `AuthState` menjadi unauthenticated.
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(ProfilePage), findsNothing);
    expect(find.byKey(LoginPage.emailFieldKey), findsOneWidget);

    // `POST /api/auth/logout` benar-benar dipanggil ke backend.
    expect(adapter.requestPaths, contains('/api/auth/logout'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('token lokal terhapus sehingga sesi tidak dipulihkan lagi', (
    tester,
  ) async {
    final tokenStorage = FakeTokenStorage(token: 'token-valid');
    await pumpApp(tester, tokenStorage: tokenStorage);

    await tester.tap(find.byTooltip('Profil Saya').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ProfilePage.logoutButtonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ProfilePage.confirmLogoutKey));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    // Token benar-benar dibersihkan, bukan sekadar state yang diubah.
    expect(tokenStorage.token, isNull);
  });
}
