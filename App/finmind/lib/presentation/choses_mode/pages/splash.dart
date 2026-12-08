import 'package:flutter/material.dart';
import 'package:finmind/common/widgets/button/basic_app_button.dart';
import 'package:finmind/core/configs/assets/app_images.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';

import 'login_page.dart';

/// Layar pembuka FinMind.
///
/// Tampil selama `RootGate` memeriksa sesi tersimpan (`GET /api/auth/me`).
/// Bila token masih valid, pengguna langsung masuk ke dashboard sehingga
/// layar ini tidak sempat terlihat. Tombol "Mulai Sekarang" dipertahankan
/// sebagai jalan pintas manual menuju [LoginPage], mis. ketika pemeriksaan
/// sesi gagal karena jaringan.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
          child: Column(
            children: [
              const Spacer(flex: 4),
              // Logo FinMind
              Image.asset(AppImages.logo, width: 135, height: 135),
              const SizedBox(height: 2),
              // Judul Aplikasi
              const Text(
                'FinMind',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 10),
              // Indikator Titik Tiga (...)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.accentBlue,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.accentBlue.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.accentBlue.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
              const Spacer(flex: 4),
              // Tombol "Mulai"
              BasicAppButton(
                title: 'Mulai Sekarang',
                height: 50,
                isPill: true,
                backgroundColor: AppColors.primaryNavy,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginPage()),
                  );
                },
              ),
              const SizedBox(height: 60),
            ],
          ),
        ),
      ),
    );
  }
}
