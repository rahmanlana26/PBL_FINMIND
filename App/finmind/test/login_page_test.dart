import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/theme/app_theme.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/presentation/bloc/auth/auth_cubit.dart';
import 'package:finmind/presentation/choses_mode/pages/login_page.dart';

import 'support/fake_repositories.dart';

void main() {
  /// Membungkus [LoginPage] dengan provider minimal yang dibutuhkan halaman.
  ///
  /// Hanya `AuthCubit` yang disediakan karena `LoginPage` tidak memakai cubit
  /// lain; memasang seluruh `AppDependencies` akan membuat tes lambat.
  Widget wrapLogin(AuthCubit authCubit, {required Widget child}) {
    return BlocProvider<AuthCubit>.value(
      value: authCubit,
      // Ukuran eksplisit agar layout tidak dihitung untuk 800x600 default.
      child: MediaQuery(
        data: const MediaQueryData(size: Size(390, 844)),
        child: MaterialApp(theme: AppTheme.lightTheme, home: child),
      ),
    );
  }

  Future<void> setSurface(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  group('LoginPage', () {
    testWidgets('menampilkan kolom email dan kata sandi', (tester) async {
      await setSurface(tester);
      final cubit = AuthCubit(authRepository: FakeAuthRepository());
      addTearDown(cubit.close);

      await tester.pumpWidget(wrapLogin(cubit, child: const LoginPage()));
      await tester.pumpAndSettle();

      expect(find.text('Login ke Dompetmu'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Kata Sandi'), findsOneWidget);
      expect(find.byKey(LoginPage.emailFieldKey), findsOneWidget);
      expect(find.byKey(LoginPage.passwordFieldKey), findsOneWidget);
      expect(find.text('Masuk'), findsOneWidget);
      // NIM bukan lagi kredensial login, jadi kolomnya tidak boleh ada.
      expect(find.text('NIM'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('login berhasil mengirim email dan password ke AuthCubit', (
      tester,
    ) async {
      await setSurface(tester);
      final repo = FakeAuthRepository(
        loginResponse: FakeModels.loginResponse(),
      );
      final cubit = AuthCubit(authRepository: repo);
      addTearDown(cubit.close);

      await tester.pumpWidget(wrapLogin(cubit, child: const LoginPage()));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(LoginPage.emailFieldKey),
        '  Arya.Ramadhan@FinMind.App  ',
      );
      await tester.enterText(
        find.byKey(LoginPage.passwordFieldKey),
        'rahasia123',
      );
      await tester.tap(find.byKey(LoginPage.submitButtonKey));
      await tester.pumpAndSettle();

      expect(repo.loginCalls, 1);
      // Spasi tepi dipangkas sebelum dikirim (backend juga menormalkannya).
      expect(repo.lastEmail, 'Arya.Ramadhan@FinMind.App');
      expect(repo.lastPassword, 'rahasia123');
      expect(cubit.state.isAuthenticated, isTrue);
    });

    testWidgets('validasi lokal menahan request bila kolom kosong', (
      tester,
    ) async {
      await setSurface(tester);
      final repo = FakeAuthRepository();
      final cubit = AuthCubit(authRepository: repo);
      addTearDown(cubit.close);

      await tester.pumpWidget(wrapLogin(cubit, child: const LoginPage()));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(LoginPage.submitButtonKey));
      await tester.pumpAndSettle();

      expect(find.text('Email wajib diisi.'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);
      expect(repo.loginCalls, 0);
    });

    testWidgets('email tanpa domain ditolak sebelum request dikirim', (
      tester,
    ) async {
      await setSurface(tester);
      final repo = FakeAuthRepository();
      final cubit = AuthCubit(authRepository: repo);
      addTearDown(cubit.close);

      await tester.pumpWidget(wrapLogin(cubit, child: const LoginPage()));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(LoginPage.emailFieldKey), 'budi@mail');
      await tester.enterText(find.byKey(LoginPage.passwordFieldKey), 'rahasia');
      await tester.tap(find.byKey(LoginPage.submitButtonKey));
      await tester.pumpAndSettle();

      expect(find.text('Format email tidak valid.'), findsOneWidget);
      expect(repo.loginCalls, 0);
    });

    testWidgets('menampilkan loading saat submit dan pulih setelah selesai', (
      tester,
    ) async {
      await setSurface(tester);
      final repo = FakeAuthRepository();
      // Menahan respons agar state `isSubmitting` dapat diamati.
      final gate = Completer<void>();
      repo.loginGate = gate.future;
      final cubit = AuthCubit(authRepository: repo);
      addTearDown(cubit.close);

      await tester.pumpWidget(wrapLogin(cubit, child: const LoginPage()));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(LoginPage.emailFieldKey), 'budi@mail.com');
      await tester.enterText(find.byKey(LoginPage.passwordFieldKey), 'rahasia');
      await tester.tap(find.byKey(LoginPage.submitButtonKey));
      await tester.pump();

      // Indikator loading tampil dan label teks tombol diganti spinner.
      expect(cubit.state.isSubmitting, isTrue);
      expect(find.text('Masuk'), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();

      expect(cubit.state.isSubmitting, isFalse);
      expect(cubit.state.isAuthenticated, isTrue);
    });

    testWidgets('menampilkan pesan error dari backend saat login gagal', (
      tester,
    ) async {
      await setSurface(tester);
      final repo = FakeAuthRepository(
        loginError: const ApiException(
          'Email atau password tidak valid.',
          type: ApiErrorType.validation,
          statusCode: 422,
          path: '/api/auth/login',
        ),
      );
      final cubit = AuthCubit(authRepository: repo);
      addTearDown(cubit.close);

      await tester.pumpWidget(wrapLogin(cubit, child: const LoginPage()));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(LoginPage.emailFieldKey), 'budi@mail.com');
      await tester.enterText(find.byKey(LoginPage.passwordFieldKey), 'salah');
      await tester.tap(find.byKey(LoginPage.submitButtonKey));
      await tester.pumpAndSettle();

      expect(find.text('Email atau password tidak valid.'), findsOneWidget);
      expect(cubit.state.isAuthenticated, isFalse);
      // Tombol kembali aktif sehingga pengguna bisa mencoba lagi.
      expect(find.text('Masuk'), findsOneWidget);
    });
  });
}
