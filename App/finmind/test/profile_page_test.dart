import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/theme/app_theme.dart';
import 'package:finmind/common/widgets/button/basic_app_button.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/user.dart';
import 'package:finmind/presentation/bloc/auth/auth_cubit.dart';
import 'package:finmind/presentation/bloc/auth/auth_state.dart';
import 'package:finmind/presentation/choses_mode/pages/login_page.dart';
import 'package:finmind/presentation/choses_mode/pages/profile_page.dart';

import 'support/fake_repositories.dart';

/// Tes widget [ProfilePage] dengan [AuthCubit] asli di atas
/// [FakeAuthRepository].
///
/// Yang diuji adalah **perilaku halaman**, bukan cubit (cubit sudah punya tes
/// sendiri di `auth_cubit_test.dart`). Karena itu setiap tes membangun cubit
/// nyata agar `isSubmitting`, `error`, dan `refreshProfile()` berjalan persis
/// seperti produksi.
void main() {
  /// Membangun halaman profil dengan sesi yang sudah terautentikasi.
  ///
  /// [user] menentukan isi kartu identitas; [repo] dapat diubah untuk mengatur
  /// kegagalan `me()`/`logout()`. State awal sengaja langsung
  /// [AuthStatus.authenticated] supaya halaman tidak melewati splash.
  Future<AuthCubit> pumpProfile(
    WidgetTester tester, {
    FakeAuthRepository? repo,
    User? user,
    bool settle = true,
    bool pushable = false,
  }) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repository =
        repo ??
        FakeAuthRepository(hasToken: true, user: user ?? FakeModels.user());
    final cubit = AuthCubit(authRepository: repository);
    addTearDown(cubit.close);

    // Profil dianggap sudah dimuat agar `refreshProfile()` tidak mengubah state
    // sebelum tes sempat memeriksa tampilan awal.
    cubit.emit(
      AuthState(
        status: AuthStatus.authenticated,
        user: user ?? repository.user ?? FakeModels.user(),
      ),
    );

    await tester.pumpWidget(
      BlocProvider<AuthCubit>.value(
        value: cubit,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: const MediaQueryData(size: Size(390, 900)),
            child: child ?? const SizedBox.shrink(),
          ),
          home: pushable ? const _PushableHost() : const ProfilePage(),
        ),
      ),
    );

    if (pushable) {
      // Membuka profil di atas halaman lain, meniru tombol profil pada app bar.
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buka Profil'));
      await tester.pumpAndSettle();
    } else if (settle) {
      await tester.pumpAndSettle();
    }
    return cubit;
  }

  group('ProfilePage data pengguna', () {
    testWidgets('menampilkan nama asli dari AuthState.user', (tester) async {
      await pumpProfile(
        tester,
        user: const User(
          id: 7,
          email: 'arya.ramadhan@finmind.app',
          nim: '244107020195',
          nama: 'Meita Sari Wulandari',
          role: UserRole.mahasiswa,
        ),
      );

      expect(find.text('Meita Sari Wulandari'), findsOneWidget);
    });

    testWidgets('menampilkan NIM asli, bukan angka contoh', (tester) async {
      await pumpProfile(
        tester,
        user: const User(
          id: 7,
          email: 'arya.ramadhan@finmind.app',
          nim: '244107020199',
          nama: 'Arya Ramadhan',
          role: UserRole.mahasiswa,
        ),
      );

      expect(find.text('NIM 244107020199'), findsOneWidget);
    });

    testWidgets('menampilkan email login pada kartu identitas', (tester) async {
      await pumpProfile(
        tester,
        user: const User(
          id: 7,
          email: 'arya.ramadhan@finmind.app',
          nim: '244107020199',
          nama: 'Arya Ramadhan',
          role: UserRole.mahasiswa,
        ),
      );

      // Email adalah kredensial login, jadi ia wajib terlihat di profil.
      expect(find.text('arya.ramadhan@finmind.app'), findsOneWidget);
    });

    testWidgets('akun tanpa NIM tidak menampilkan baris NIM', (tester) async {
      await pumpProfile(
        tester,
        user: const User(
          id: 9,
          email: 'admin@finmind.app',
          nama: 'Administrator FinMind',
          role: UserRole.admin,
        ),
      );

      expect(find.text('admin@finmind.app'), findsOneWidget);
      expect(find.textContaining('NIM '), findsNothing);
    });

    testWidgets('menampilkan inisial avatar dari nama', (tester) async {
      await pumpProfile(
        tester,
        user: const User(
          id: 7,
          email: 'arya.ramadhan@finmind.app',
          nim: '244107020195',
          nama: 'Arya Ramadhan',
          role: UserRole.mahasiswa,
        ),
      );

      expect(find.text('AR'), findsOneWidget);
    });

    testWidgets('menampilkan label peran mahasiswa', (tester) async {
      await pumpProfile(
        tester,
        user: const User(
          id: 7,
          email: 'arya.ramadhan@finmind.app',
          nim: '244107020195',
          nama: 'Arya Ramadhan',
          role: UserRole.mahasiswa,
        ),
      );

      expect(find.text('Mahasiswa FinMind'), findsOneWidget);
      // Kartu ringkasan memakai label enum yang sama.
      expect(find.text('Mahasiswa'), findsOneWidget);
    });

    testWidgets('menampilkan label peran admin', (tester) async {
      await pumpProfile(
        tester,
        user: const User(
          id: 1,
          email: 'admin@finmind.app',
          nim: 'admin',
          nama: 'Budi Santoso',
          role: UserRole.admin,
        ),
      );

      expect(find.text('Budi Santoso'), findsOneWidget);
      expect(find.text('Administrator FinMind'), findsOneWidget);
      expect(find.text('Administrator'), findsOneWidget);
    });

    testWidgets('created_at valid tampil sebagai tanggal Indonesia', (
      tester,
    ) async {
      await pumpProfile(
        tester,
        user: User(
          id: 7,
          email: 'arya.ramadhan@finmind.app',
          nim: '244107020195',
          nama: 'Arya Ramadhan',
          role: UserRole.mahasiswa,
          createdAt: DateTime(2024, 10, 1),
        ),
      );

      expect(find.text('Bergabung sejak 1 Oktober 2024'), findsOneWidget);
    });

    testWidgets('created_at null menyembunyikan baris tanggal', (tester) async {
      await pumpProfile(tester);

      expect(find.textContaining('Bergabung sejak'), findsNothing);
      // Kartu ringkasan tetap tampil dengan placeholder.
      expect(find.text('Terdaftar Sejak'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
    });

    testWidgets('tidak ada data dummy "Meita" atau semester', (tester) async {
      await pumpProfile(
        tester,
        user: const User(
          id: 7,
          email: 'arya.ramadhan@finmind.app',
          nim: '244107020195',
          nama: 'Arya Ramadhan',
          role: UserRole.mahasiswa,
        ),
      );

      expect(find.text('Meita'), findsNothing);
      expect(find.textContaining('Semester'), findsNothing);
      expect(find.textContaining('Politeknik'), findsNothing);
      expect(find.text('Aktif / Pro'), findsNothing);
      expect(find.textContaining('Target Menabung'), findsNothing);
    });

    testWidgets('menu tanpa endpoint tidak lagi ditampilkan', (tester) async {
      await pumpProfile(tester);

      expect(find.text('Edit Profil & Identitas'), findsNothing);
      expect(find.textContaining('Sumber Dana'), findsNothing);
      expect(find.textContaining('Notifikasi'), findsNothing);
      expect(find.text('Keamanan & Kata Sandi'), findsNothing);
      expect(find.textContaining('Bantuan'), findsNothing);
      // Pratinjau komponen UI adalah alat bantu pengembangan dan sudah
      // dihapus dari aplikasi, jadi tidak boleh muncul lagi di profil.
      expect(find.text('Preview Komponen UI Kit'), findsNothing);
      // Bagian preferensi tidak lagi ditampilkan karena isinya kosong.
      expect(find.text('Pengaturan & Preferensi'), findsNothing);
      // Logout tetap ada sebagai satu-satunya aksi nyata di halaman ini.
      expect(find.byKey(ProfilePage.logoutButtonKey), findsOneWidget);
    });

    testWidgets('nama panjang dipotong, bukan overflow', (tester) async {
      await pumpProfile(
        tester,
        user: const User(
          id: 7,
          email: 'arya.ramadhan@finmind.app',
          nim: '244107020195',
          nama: 'Nama Mahasiswa Yang Sangat Panjang Sekali Sampai Tidak Muat',
          role: UserRole.mahasiswa,
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('ProfilePage tanpa profil', () {
    testWidgets('user null menampilkan placeholder aman', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // `me()` gagal, jadi state authenticated tanpa user tidak mungkin
      // terjadi lewat cubit; di sini state disuntikkan langsung untuk
      // memastikan halaman tidak melempar saat `user == null`.
      final repo = FakeAuthRepository(hasToken: true, user: FakeModels.user());
      final cubit = AuthCubit(authRepository: repo);
      addTearDown(cubit.close);
      cubit.emit(const AuthState(status: AuthStatus.unauthenticated));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: const MediaQueryData(size: Size(390, 900)),
            child: child ?? const SizedBox.shrink(),
          ),
          home: _ProfileHost(cubit: cubit),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Profil belum tersedia'), findsWidgets);
      // Tanpa profil, email pun placeholder; NIM tidak ditampilkan sama sekali
      // karena NIM hanya muncul bila akun benar-benar memilikinya.
      expect(find.text('—'), findsWidgets);
      expect(find.textContaining('NIM '), findsNothing);
      expect(find.text('Keluar Akun (Logout)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('ProfilePage refreshProfile', () {
    testWidgets('memuat profil sekali saat halaman dibuka', (tester) async {
      final repo = FakeAuthRepository(hasToken: true, user: FakeModels.user());
      await pumpProfile(tester, repo: repo);

      expect(repo.meCalls, 1);
    });

    testWidgets('rebuild tidak memicu refresh berulang', (tester) async {
      final repo = FakeAuthRepository(hasToken: true, user: FakeModels.user());
      final cubit = await pumpProfile(tester, repo: repo);

      expect(repo.meCalls, 1);

      // Perubahan state memicu rebuild halaman.
      cubit.emit(
        AuthState(
          status: AuthStatus.authenticated,
          user: FakeModels.user(nama: 'Nama Baru'),
        ),
      );
      await tester.pumpAndSettle();

      expect(repo.meCalls, 1);
      expect(find.text('Nama Baru'), findsOneWidget);
    });

    testWidgets('profil terbaru dari refreshProfile tampil di layar', (
      tester,
    ) async {
      final repo = FakeAuthRepository(
        hasToken: true,
        user: FakeModels.user(nama: 'Arya Ramadhan'),
      );
      final cubit = await pumpProfile(tester, repo: repo);

      expect(find.text('Arya Ramadhan'), findsOneWidget);

      // Simulasikan perubahan nama di server lalu minta profil ulang.
      repo.user = FakeModels.user(nama: 'Meita Sari');
      await cubit.refreshProfile();
      await tester.pumpAndSettle();

      expect(find.text('Meita Sari'), findsOneWidget);
      expect(find.text('Arya Ramadhan'), findsNothing);
    });

    testWidgets('kegagalan jaringan menampilkan tombol coba lagi', (
      tester,
    ) async {
      final repo = FakeAuthRepository(
        hasToken: true,
        user: FakeModels.user(),
        meError: kNetworkError,
      );
      final cubit = await pumpProfile(tester, repo: repo);

      await cubit.refreshProfile();
      await tester.pumpAndSettle();

      // Profil lama tetap tampil, dan pengguna ditawari mencoba lagi.
      expect(find.text('Arya Ramadhan'), findsOneWidget);
      expect(find.byKey(ProfilePage.retryButtonKey), findsOneWidget);
    });

    testWidgets('tombol coba lagi memanggil me() kembali', (tester) async {
      final repo = FakeAuthRepository(
        hasToken: true,
        user: FakeModels.user(),
        meError: kNetworkError,
      );
      final cubit = await pumpProfile(tester, repo: repo);
      await cubit.refreshProfile();
      await tester.pumpAndSettle();

      final callsSebelum = repo.meCalls;
      repo.meError = null;

      await tester.tap(find.byKey(ProfilePage.retryButtonKey));
      await tester.pumpAndSettle();

      expect(repo.meCalls, greaterThan(callsSebelum));
      expect(find.byKey(ProfilePage.retryButtonKey), findsNothing);
    });
  });

  group('ProfilePage logout', () {
    testWidgets('menekan tombol keluar menampilkan dialog konfirmasi', (
      tester,
    ) async {
      final repo = FakeAuthRepository(hasToken: true, user: FakeModels.user());
      await pumpProfile(tester, repo: repo);

      await tester.tap(find.byKey(ProfilePage.logoutButtonKey));
      await tester.pumpAndSettle();

      expect(find.text('Keluar Akun?'), findsOneWidget);
      expect(find.byKey(ProfilePage.confirmLogoutKey), findsOneWidget);
      expect(find.byKey(ProfilePage.cancelLogoutKey), findsOneWidget);
      // Dialog saja tidak memanggil endpoint.
      expect(repo.logoutCalls, 0);
    });

    testWidgets('batal tidak memanggil logout sama sekali', (tester) async {
      final repo = FakeAuthRepository(hasToken: true, user: FakeModels.user());
      final cubit = await pumpProfile(tester, repo: repo);

      await tester.tap(find.byKey(ProfilePage.logoutButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ProfilePage.cancelLogoutKey));
      await tester.pumpAndSettle();

      expect(repo.logoutCalls, 0);
      expect(cubit.state.isAuthenticated, isTrue);
      expect(find.text('Keluar Akun?'), findsNothing);
    });

    testWidgets('konfirmasi memanggil logout dan mengosongkan sesi', (
      tester,
    ) async {
      final repo = FakeAuthRepository(hasToken: true, user: FakeModels.user());
      final cubit = await pumpProfile(tester, repo: repo);

      await tester.tap(find.byKey(ProfilePage.logoutButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ProfilePage.confirmLogoutKey));
      await tester.pumpAndSettle();

      expect(repo.logoutCalls, 1);
      expect(cubit.state.isUnauthenticated, isTrue);
      expect(cubit.state.user, isNull);
      // Token lokal ikut terhapus oleh repository.
      expect(repo.hasToken, isFalse);
    });

    testWidgets('logout tidak memakai Navigator.pushReplacement sendiri', (
      tester,
    ) async {
      final repo = FakeAuthRepository(hasToken: true, user: FakeModels.user());
      await pumpProfile(tester, repo: repo);

      // `ProfilePage` adalah `home` MaterialApp pada tes ini, sehingga tidak ada
      // route di bawahnya (`canPop()` bernilai `false`). Halaman harus tetap
      // ada: bila ia memaksa `pushReplacement` ke `LoginPage`, halaman ini akan
      // hilang dari tree. Navigasi tujuan tetap tugas `RootGate`.
      await tester.tap(find.byKey(ProfilePage.logoutButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ProfilePage.confirmLogoutKey));
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('halaman menutup diri bila sesi berakhir saat terbuka', (
      tester,
    ) async {
      final repo = FakeAuthRepository(hasToken: true, user: FakeModels.user());
      final cubit = await pumpProfile(tester, repo: repo, pushable: true);

      // Profil dibuka di atas halaman lain, seperti dari tombol app bar.
      expect(find.byType(ProfilePage), findsOneWidget);

      await tester.tap(find.byKey(ProfilePage.logoutButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ProfilePage.confirmLogoutKey));
      await tester.pumpAndSettle();

      // Route profil ditutup supaya `RootGate` di bawahnya terlihat.
      expect(cubit.state.isUnauthenticated, isTrue);
      expect(find.byType(ProfilePage), findsNothing);
      expect(find.text('Halaman di bawah profil'), findsOneWidget);
    });

    testWidgets('tombol nonaktif dan progres tampil selama logout', (
      tester,
    ) async {
      final repo = FakeAuthRepository(hasToken: true, user: FakeModels.user());
      // Menahan `logout()` agar state `isSubmitting` dapat diamati.
      final gate = Completer<void>();
      repo.logoutGate = gate.future;
      addTearDown(() {
        if (!gate.isCompleted) gate.complete();
      });

      await pumpProfile(tester, repo: repo);

      await tester.tap(find.byKey(ProfilePage.logoutButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ProfilePage.confirmLogoutKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Selama `logout()` tertahan: indikator tampil dan tombol nonaktif.
      expect(find.byKey(ProfilePage.logoutProgressKey), findsOneWidget);
      final tombol = tester.widget<BasicAppButton>(
        find.byKey(ProfilePage.logoutButtonKey),
      );
      expect(tombol.onPressed, isNull);

      // Tekanan kedua tidak menambah request.
      expect(repo.logoutCalls, 1);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(ProfilePage.logoutProgressKey), findsNothing);
    });

    testWidgets('logout gagal jaringan tetap mengeluarkan pengguna', (
      tester,
    ) async {
      final repo = FakeAuthRepository(
        hasToken: true,
        user: FakeModels.user(),
        logoutError: kNetworkError,
      );
      final cubit = await pumpProfile(tester, repo: repo);

      await tester.tap(find.byKey(ProfilePage.logoutButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ProfilePage.confirmLogoutKey));
      await tester.pumpAndSettle();

      // `AuthRepository` menghapus token di `finally`, jadi pengguna keluar
      // meskipun server tidak dapat dihubungi.
      expect(repo.logoutCalls, 1);
      expect(cubit.state.isUnauthenticated, isTrue);
      expect(cubit.state.error, isNotNull);
    });

    testWidgets('sesi kedaluwarsa mengosongkan pengguna', (tester) async {
      final repo = FakeAuthRepository(hasToken: true, user: FakeModels.user());
      final cubit = await pumpProfile(tester, repo: repo);

      // Dipicu `ApiClient.onUnauthorized` pada request mana pun.
      cubit.handleSessionExpired();
      await tester.pumpAndSettle();

      expect(cubit.state.isUnauthenticated, isTrue);
      expect(cubit.state.user, isNull);
      expect(cubit.state.error?.sessionExpired, isTrue);
      expect(tester.takeException(), isNull);
    });
  });
}

/// Pembungkus yang menaruh [ProfilePage] **di atas** halaman lain.
///
/// Meniru kondisi produksi: tombol profil pada app bar memakai
/// `Navigator.push`, sehingga `ProfilePage` bukan route pertama. Ini penting
/// untuk menguji bahwa halaman menutup diri ketika sesi berakhir
/// (`Navigator.canPop()` bernilai `true`).
class _PushableHost extends StatelessWidget {
  const _PushableHost();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Halaman di bawah profil'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => const ProfilePage(),
                  ),
                );
              },
              child: const Text('Buka Profil'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pembungkus yang menyediakan [AuthCubit] untuk [ProfilePage].
///
/// `ProfilePage` membaca cubit lewat `AppDependencies.authOf(context)` yang
/// hanya melakukan `context.read<AuthCubit>()`, sehingga `BlocProvider` biasa
/// sudah cukup tanpa membangun seluruh `AppDependencies`.
class _ProfileHost extends StatelessWidget {
  const _ProfileHost({required this.cubit});

  final AuthCubit cubit;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthCubit>.value(
      value: cubit,
      child: const ProfilePage(),
    );
  }
}
