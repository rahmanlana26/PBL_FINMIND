import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/theme/app_theme.dart';
import 'package:finmind/core/di/app_dependencies.dart';
import 'package:finmind/core/di/auth_session_binder.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/presentation/choses_mode/pages/dashboard_page.dart';
import 'package:finmind/presentation/choses_mode/pages/login_page.dart';
import 'package:finmind/presentation/choses_mode/pages/root_gate.dart';
import 'package:finmind/presentation/choses_mode/pages/splash.dart';

import 'support/fake_api.dart';

void main() {
  /// Menyiapkan aplikasi uji yang meniru `main.dart` sesempurna mungkin.
  ///
  /// `AppDependencies` sengaja disediakan lengkap (repository + cubit nyata di
  /// atas adapter HTTP palsu) agar `RootGate` berjalan di lingkungan yang sama
  /// dengan produksi. Karena `AppDependencies` membuat repository sendiri dari
  /// [apiClient], perilaku "ada/tidak ada token" diatur lewat [tokenStorage].
  Future<void> pumpApp(
    WidgetTester tester, {
    AuthSessionBinder? binder,
    FakeTokenStorage? tokenStorage,
    void Function()? onUnauthorized,
    Duration? splashDuration = Duration.zero,
  }) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      AppDependencies(
        apiClient: buildTestApiClient(
          // Backend palsu: membalas `{ "detail": ... }` dengan status 401
          // sehingga alur "token kedaluwarsa" dapat diuji.
          adapter: FakeResponseAdapter.error(401, 'Token tidak valid.'),
          tokenStorage: tokenStorage ?? FakeTokenStorage(),
          onUnauthorized: onUnauthorized,
        ),
        authSessionBinder: binder ?? AuthSessionBinder(),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          // `builder` membungkus seluruh isi navigator sehingga ukuran layar
          // eksplisit benar-benar dipakai oleh setiap halaman (menaruh
          // `MediaQuery` di dalam `home` tidak berpengaruh pada route).
          builder: (context, child) => MediaQuery(
            data: const MediaQueryData(size: Size(390, 844)),
            child: child ?? const SizedBox.shrink(),
          ),
          home: RootGate(splashDuration: splashDuration),
        ),
      ),
    );
  }

  group('RootGate', () {
    testWidgets('layar splash tampil selama pemeriksaan sesi berlangsung', (
      tester,
    ) async {
      await pumpApp(
        tester,
        tokenStorage: FakeTokenStorage(token: 'token-lama'),
      );

      // Frame pertama sebelum `checkSession()` selesai: state masih `unknown`
      // sehingga splash yang tampil, bukan login.
      await tester.pump();
      expect(find.byType(SplashPage), findsOneWidget);
      // Splash tidak lagi memuat tombol maupun indikator titik tiga: pengguna
      // dibiarkan menunggu jeda singkat sebelum diarahkan otomatis.
      expect(find.text('Mulai Sekarang'), findsNothing);
      expect(find.text('FinMind'), findsOneWidget);

      await tester.pumpAndSettle();
    });

    testWidgets('splash ditahan minimal SplashPage.minimumDisplayDuration', (
      tester,
    ) async {
      // Memakai jeda produksi (bukan `Duration.zero`) untuk membuktikan splash
      // benar-benar ditahan sebelum berpindah ke halaman login.
      await pumpApp(tester, splashDuration: SplashPage.minimumDisplayDuration);

      // Meski pemeriksaan sesi langsung selesai, splash tetap tampil sampai
      // jeda minimum habis agar tidak terasa berkedip.
      await tester.pump();
      expect(find.byType(SplashPage), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SplashPage), findsOneWidget);

      await tester.pump(SplashPage.minimumDisplayDuration);
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('tanpa token pengguna diarahkan ke halaman login', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();

      // TokenStorage palsu kosong â†’ tidak ada request `me()`.
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byKey(LoginPage.emailFieldKey), findsOneWidget);
      expect(find.byType(DashboardPage), findsNothing);
    });

    testWidgets('token kedaluwarsa (401 pada me()) berakhir di halaman login', (
      tester,
    ) async {
      await pumpApp(
        tester,
        tokenStorage: FakeTokenStorage(token: 'token-lama'),
      );
      await tester.pumpAndSettle();

      // `me()` membalas 401 â†’ AuthCubit menjadi unauthenticated.
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(DashboardPage), findsNothing);
    });

    testWidgets('auto-login: token valid langsung membuka dashboard', (
      tester,
    ) async {
      // `GET /api/auth/me` membalas profil yang sah sehingga sesi dipulihkan
      // tanpa pengguna mengetik apa pun.
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        AppDependencies(
          apiClient: buildTestApiClient(
            adapter: FakeResponseAdapter.ok({
              'id': 7,
              'nim': '244107020195',
              'nama': 'Arya Ramadhan',
              'role': UserRole.mahasiswa.apiValue,
              'created_at': '2024-10-01T08:30:00',
            }),
            tokenStorage: FakeTokenStorage(token: 'token-valid'),
          ),
          authSessionBinder: AuthSessionBinder(),
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: const MediaQueryData(size: Size(390, 844)),
              child: child ?? const SizedBox.shrink(),
            ),
            home: const RootGate(splashDuration: Duration.zero),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Splash dan login dilewati; peran mahasiswa diarahkan ke dashboard.
      expect(find.byType(DashboardPage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('login dari LoginPage memindahkan pengguna ke dashboard', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        AppDependencies(
          apiClient: buildTestApiClient(
            // `POST /api/auth/login` membalas LoginResponse lengkap.
            adapter: FakeResponseAdapter.ok({
              'access_token': 'token-baru',
              'token_type': 'bearer',
              'redirect_url': '/mahasiswa/dashboard',
              'user': {
                'id': 7,
                'nim': '244107020195',
                'nama': 'Arya Ramadhan',
                'role': UserRole.mahasiswa.apiValue,
              },
            }),
            tokenStorage: FakeTokenStorage(),
          ),
          authSessionBinder: AuthSessionBinder(),
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: const MediaQueryData(size: Size(390, 844)),
              child: child ?? const SizedBox.shrink(),
            ),
            home: const RootGate(splashDuration: Duration.zero),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Mulai dari halaman login (tidak ada token tersimpan).
      expect(find.byType(LoginPage), findsOneWidget);

      await tester.enterText(
        find.byKey(LoginPage.emailFieldKey),
        'arya.ramadhan@finmind.app',
      );
      await tester.enterText(find.byKey(LoginPage.passwordFieldKey), 'rahasia');
      await tester.tap(find.byKey(LoginPage.submitButtonKey));
      await tester.pumpAndSettle();

      expect(find.byType(DashboardPage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('sesi berakhir di tengah jalan mengembalikan ke login', (
      tester,
    ) async {
      // Adapter yang bisa diganti responsnya: awalnya sukses (auto-login),
      // lalu 401 (token kedaluwarsa saat memakai aplikasi).
      final adapter = FakeResponseAdapter.ok({
        'id': 7,
        'nim': '244107020195',
        'nama': 'Arya Ramadhan',
        'role': UserRole.mahasiswa.apiValue,
      });
      final binder = AuthSessionBinder();

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        AppDependencies(
          apiClient: buildTestApiClient(
            adapter: adapter,
            tokenStorage: FakeTokenStorage(token: 'token-valid'),
            onUnauthorized: binder.notifySessionExpired,
          ),
          authSessionBinder: binder,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: const MediaQueryData(size: Size(390, 844)),
              child: child ?? const SizedBox.shrink(),
            ),
            home: const RootGate(splashDuration: Duration.zero),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DashboardPage), findsOneWidget);

      // Simulasikan HTTP 401 pada request berikutnya.
      binder.notifySessionExpired();
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(DashboardPage), findsNothing);
    });
  });
}

