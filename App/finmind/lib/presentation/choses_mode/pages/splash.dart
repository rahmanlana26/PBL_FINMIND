import 'package:flutter/material.dart';
import 'package:finmind/core/configs/assets/app_images.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';

/// Layar pembuka FinMind.
///
/// Tampil selama `RootGate` memeriksa sesi tersimpan (`GET /api/auth/me`) dan
/// memberi jeda singkat agar merek terbaca sebelum halaman berikutnya muncul.
///
/// **Tidak ada tombol maupun indikator titik tiga.** Pengguna tidak perlu
/// menekan apa pun: setelah [minimumDisplayDuration] dan pemeriksaan sesi
/// selesai, `RootGate` otomatis memindahkan layar ke dashboard (bila token
/// masih valid) atau ke halaman login.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  /// Lama splash ditahan agar animasi logo selesai dan tidak terasa berkedip.
  ///
  /// Nilai ini adalah **batas bawah**; bila pemeriksaan sesi lebih lama,
  /// `RootGate` tetap menahan splash sampai state auth selesai ditentukan.
  static const Duration minimumDisplayDuration = Duration(milliseconds: 1600);

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  /// Animasi masuk: logo membesar pelan lalu mengendap.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.7, curve: Curves.easeOut),
  );

  late final Animation<double> _scale = Tween<double>(
    begin: 0.86,
    end: 1,
  ).animate(
    CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
  );

  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, 0.12),
    end: Offset.zero,
  ).animate(
    CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.35, 1, curve: Curves.easeOutCubic),
    ),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) => Opacity(
              opacity: _fade.value,
              child: Transform.scale(scale: _scale.value, child: child),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Logo resmi aplikasi (aset yang sama dengan AppBar).
                Image.asset(
                  AppImages.logo,
                  width: 148,
                  height: 148,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 12),
                SlideTransition(
                  position: _slide,
                  child: FadeTransition(
                    opacity: _fade,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'FinMind',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.3,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Kelola keuangan kuliahmu',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary.withValues(
                              alpha: 0.9,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

