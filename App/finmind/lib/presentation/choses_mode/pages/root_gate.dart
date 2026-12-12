import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finmind/common/widgets/scaffold_with_navbar.dart';
import 'package:finmind/core/di/app_dependencies.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/presentation/bloc/auth/auth_cubit.dart';
import 'package:finmind/presentation/bloc/auth/auth_state.dart';
import 'package:finmind/presentation/choses_mode/pages/login_page.dart';
import 'package:finmind/presentation/choses_mode/pages/splash.dart';

/// Menentukan halaman awal aplikasi berdasarkan [AuthState].
///
/// Widget ini adalah satu-satunya tempat yang memutuskan "splash, login, atau
/// dashboard" sehingga halaman lain tidak perlu memeriksa sesi sendiri.
///
/// Tanggung jawab:
/// 1. Menjalankan [AuthCubit.checkSession] sekali saat aplikasi dibuka
///    (auto-login bila token tersimpan masih valid).
/// 2. Menampilkan [SplashPage] selama sesi masih diperiksa **dan** selama
///    [SplashPage.minimumDisplayDuration] belum terlampaui, sehingga splash
///    selalu terlihat beberapa saat tanpa tombol atau titik-titik.
/// 3. Mengarahkan ke [LoginPage] bila belum login, atau ke halaman sesuai
///    [AuthState.role] bila sudah login.
/// 4. Mengembalikan pengguna ke login ketika sesi berakhir di tengah jalan
///    (HTTP 401 dari request mana pun).
///
/// Navigasi memakai [UserRole], **bukan** `redirect_url` dari backend karena
/// nilai itu path halaman web (`/mahasiswa/dashboard`), bukan route Flutter.
///
/// **Catatan desain:** `RootGate` bersifat deklaratif — ia langsung
/// mengembalikan halaman tujuan dari `builder` alih-alih mendorong route baru.
/// Dengan begitu `RootGate` tetap ter-mount saat pengguna berada di dashboard,
/// sehingga perubahan sesi (mis. `handleSessionExpired`) selalu tertangkap.
/// Bila memakai `Navigator.push`, `RootGate` akan tertutup oleh route baru dan
/// tidak lagi menerima notifikasi.
class RootGate extends StatefulWidget {
  const RootGate({super.key, this.splashDuration});

  /// Menimpa [SplashPage.minimumDisplayDuration] untuk keperluan tes.
  ///
  /// Pada produksi nilainya `null` sehingga jeda splash mengikuti konstanta
  /// di [SplashPage]. Tes yang ingin menguji navigasi tanpa menunggu 1,6 detik
  /// cukup mengirim `Duration.zero`.
  final Duration? splashDuration;

  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> {
  /// `true` setelah splash ditampilkan cukup lama.
  ///
  /// Dipakai bersama [AuthState.isChecking]: splash baru dilepas ketika
  /// **keduanya** selesai, sehingga pengguna tidak melihat halaman login
  /// berkedip sesaat sebelum auto-login berhasil.
  ///
  /// Jeda dihitung dengan `Future.delayed` (bukan `AnimationController`)
  /// karena splash tidak perlu ikut di-*tick* setiap frame; timer ini tetap
  /// berjalan normal pada `pumpAndSettle` di tes.
  bool _splashElapsed = false;

  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    // Jeda splash dijalankan berdampingan dengan pemeriksaan sesi; keduanya
    // tidak saling menunggu sehingga total waktu tunggu bukan penjumlahannya.
    _splashElapsed = !AppDependencies.authOf(context).state.isChecking;
    _splashTimer = Timer(
      widget.splashDuration ?? SplashPage.minimumDisplayDuration,
      () {
        if (!mounted) return;
        setState(() => _splashElapsed = true);
      },
    );

    // Pemeriksaan sesi dijalankan setelah frame pertama supaya `emit` dari
    // cubit tidak terjadi saat widget tree masih dibangun.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = AppDependencies.authOf(context);
      if (auth.state.isChecking) auth.checkSession();
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  /// Halaman tujuan berdasarkan peran pengguna.
  ///
  /// Saat ini hanya ada satu tampilan utama untuk mahasiswa maupun admin,
  /// karena ringkasan admin belum tersedia di aplikasi. Peran tetap dibaca
  /// dari [AuthState.role] agar penambahan halaman admin nanti cukup diubah
  /// di sini.
  ///
  /// Yang dikembalikan adalah [MainShell] — satu `Scaffold` bersama untuk
  /// keempat tab — sehingga perpindahan tab tidak lagi mendorong route baru.
  Widget _pageForRole(UserRole? role) {
    switch (role) {
      case UserRole.admin:
      case UserRole.mahasiswa:
      case null:
        return const MainShell();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        // Sesi belum diperiksa atau jeda splash belum habis: tetap di splash
        // agar pengguna tidak melihat halaman login berkedip sebelum
        // auto-login selesai.
        if (state.isChecking || !_splashElapsed) {
          return const SplashPage();
        }

        if (state.isAuthenticated) return _pageForRole(state.role);

        // Belum login, gagal memulihkan sesi, atau sesi berakhir (HTTP 401).
        return const LoginPage();
      },
    );
  }
}
