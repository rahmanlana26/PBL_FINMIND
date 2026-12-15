import 'package:flutter/material.dart';
import 'package:finmind/common/widgets/feature_tutorial.dart';

import 'package:finmind/core/configs/theme/app_colors.dart';

/// Tombol bulat "tambah transaksi" bergaya WhatsApp, disesuaikan dengan bahasa
/// visual FinMind.
///
/// Alur interaksi:
/// 1. Pengguna mengetuk tombol bulat `+`.
/// 2. Pilihan **Pemasukan** dan **Pengeluaran** muncul sebagai pop-up kecil di
///    pojok kanan bawah, tepat di atas tombol (bukan bottom sheet penuh).
/// 3. Memilih salah satu menutup pop-up lalu membuka halaman formulir terkait
///    lewat [onSelect].
///
/// Animasi memakai satu [AnimationController] dengan kurva `easeOutCubic`
/// sehingga pop-up tumbuh dari tombol (skala + geser naik + memudar) tanpa
/// hentakan. Ikon `+` berputar 45° menjadi `×` agar pengguna tahu pop-up sedang
/// terbuka dan bisa ditutup dengan tombol yang sama.
class QuickActionFab extends StatefulWidget {
  const QuickActionFab({
    super.key,
    required this.onSelect,
    this.heroTag,
    this.tutorialTarget = false,
  });

  final bool tutorialTarget;

  /// Dipanggil setelah pop-up ditutup. `true` berarti pengguna memilih
  /// pemasukan, `false` berarti pengeluaran.
  final ValueChanged<bool> onSelect;

  /// Tag hero opsional bila tombol perlu dianimasikan antar halaman.
  final Object? heroTag;

  /// Kunci tombol utama, dipakai tes untuk membuka pop-up.
  static const Key buttonKey = Key('quick_action_fab_button');

  /// Kunci pilihan pemasukan pada pop-up.
  static const Key incomeOptionKey = Key('quick_action_fab_income');

  /// Kunci pilihan pengeluaran pada pop-up.
  static const Key expenseOptionKey = Key('quick_action_fab_expense');

  /// Durasi animasi buka/tutup pop-up.
  static const Duration animationDuration = Duration(milliseconds: 220);

  @override
  State<QuickActionFab> createState() => _QuickActionFabState();
}

class _QuickActionFabState extends State<QuickActionFab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: QuickActionFab.animationDuration,
  );

  /// Kurva utama: cepat di awal, lembut di akhir agar terasa "melayang".
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Membuka pop-up bila tertutup, menutupnya bila sedang terbuka.
  void _toggle() {
    if (_controller.status == AnimationStatus.forward ||
        _controller.status == AnimationStatus.completed) {
      _controller.reverse();
      return;
    }
    _controller.forward();
  }

  /// Menutup pop-up lebih dulu, baru berpindah halaman.
  ///
  /// Urutan ini penting: membuka route baru saat pop-up masih terbuka membuat
  /// animasi tutup terpotong dan pop-up "tertinggal" sesaat di layar.
  Future<void> _select(bool isIncome) async {
    await _controller.reverse();
    if (!mounted) return;
    widget.onSelect(isIncome);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      // Ruang untuk pop-up (dua tombol bertumpuk) + jarak + tombol utama.
      // Ukuran ini harus cukup tinggi agar pop-up tetap berada di dalam area
      // hit-test; bila pop-up keluar dari batas `SizedBox`, ketukan pada
      // pilihan teratas tidak terdeteksi.
      width: 156,
      height: 156,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomRight,
        children: [
          Positioned(
            right: 0,
            bottom: 0,
            child: SizedBox(
              key: widget.tutorialTarget
                  ? TutorialTargets.maybeOf(context)?.addTransaction
                  : null,
              child: _buildMainButton(),
            ),
          ),
          Positioned(right: 2, bottom: 62, child: _buildOptions()),
        ],
      ),
    );
  }

  /// Tombol bulat utama dengan ikon yang berputar menjadi silang saat terbuka.
  Widget _buildMainButton() {
    return Material(
      key: QuickActionFab.buttonKey,
      color: AppColors.primary,
      shape: const CircleBorder(),
      elevation: 6,
      shadowColor: AppColors.primary.withValues(alpha: 0.45),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: _toggle,
        child: SizedBox(
          width: 58,
          height: 58,
          child: AnimatedBuilder(
            animation: _curve,
            builder: (context, child) => Transform.rotate(
              // 45° → ikon `+` berubah menjadi `×`.
              angle: _curve.value * 0.785398,
              child: child,
            ),
            child: const Icon(
              Icons.add_rounded,
              color: AppColors.textOnPrimary,
              size: 28,
            ),
          ),
        ),
      ),
    );
  }

  /// Dua pilihan (Pemasukan & Pengeluaran) yang muncul dari balik tombol.
  Widget _buildOptions() {
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, _) {
        final t = _curve.value;
        // Pop-up dilepas sepenuhnya saat tertutup agar tidak menangkap tap.
        if (t == 0) return const SizedBox.shrink();

        return IgnorePointer(
          ignoring: t < 0.5,
          child: Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, 16 * (1 - t)),
              child: Transform.scale(
                scale: 0.86 + 0.14 * t,
                alignment: Alignment.bottomRight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildOption(
                      key: QuickActionFab.incomeOptionKey,
                      label: 'Pemasukan',
                      icon: Icons.arrow_downward_rounded,
                      accent: AppColors.successDark,
                      background: AppColors.successLight,
                      isIncome: true,
                    ),
                    const SizedBox(height: 8),
                    _buildOption(
                      key: QuickActionFab.expenseOptionKey,
                      label: 'Pengeluaran',
                      icon: Icons.arrow_upward_rounded,
                      accent: AppColors.dangerDark,
                      background: AppColors.dangerLight,
                      isIncome: false,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Satu baris pilihan pop-up: label di kiri, ikon bulat di kanan.
  ///
  /// Susunan ini meniru gelembung aksi WhatsApp — ikon berada tepat di atas
  /// tombol utama sehingga jarak jempol tetap pendek — tetapi warnanya memakai
  /// palet FinMind (hijau lembut untuk pemasukan, merah lembut untuk
  /// pengeluaran) agar konsisten dengan kartu ringkasan di Beranda.
  Widget _buildOption({
    required Key key,
    required String label,
    required IconData icon,
    required Color accent,
    required Color background,
    required bool isIncome,
  }) {
    return Material(
      key: key,
      color: Colors.white,
      elevation: 4,
      shadowColor: Colors.black.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => _select(isIncome),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkNavy,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: background,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 18, color: accent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
