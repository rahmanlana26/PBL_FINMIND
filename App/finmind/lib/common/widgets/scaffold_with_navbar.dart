import 'package:flutter/material.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/presentation/choses_mode/pages/anggaran_page.dart';
import 'package:finmind/presentation/choses_mode/pages/dashboard_page.dart';
import 'package:finmind/presentation/choses_mode/pages/rekomendasi_keuangan_page.dart';
import 'package:finmind/presentation/choses_mode/pages/transaksi_page.dart';

/// Definisi item menu pada Bottom Navigation Bar FinMind.
class FinMindNavItem {
  const FinMindNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;

  static final List<FinMindNavItem> defaults = [
    FinMindNavItem(
      label: AppConstants.bottomNavLabels[0],
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    FinMindNavItem(
      label: AppConstants.bottomNavLabels[1],
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
    ),
    FinMindNavItem(
      label: AppConstants.bottomNavLabels[2],
      icon: Icons.pie_chart_outline,
      activeIcon: Icons.pie_chart_rounded,
    ),
    FinMindNavItem(
      label: AppConstants.bottomNavLabels[3],
      icon: Icons.insights_outlined,
      activeIcon: Icons.insights_rounded,
    ),
  ];
}

/// Bottom Navigation Bar reusable bergaya pill modern FinMind dengan 4 tab utama.
class FinMindBottomNavBar extends StatelessWidget {
  FinMindBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    List<FinMindNavItem>? items,
    this.backgroundColor,
  }) : items = items ?? FinMindNavItem.defaults;

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<FinMindNavItem> items;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? AppColors.background;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        border: Border(
          top: BorderSide(
            color: AppColors.cardBorder.withValues(alpha: 0.45),
            width: 0.8,
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: AppColors.cardBorder.withValues(alpha: 0.8),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  final isSelected = index == currentIndex;

                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(index),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.lightBlueBackground
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              isSelected ? item.activeIcon : item.icon,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                              size: 21,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Wrapper `Scaffold` reusable yang menyertakan [FinMindBottomNavBar]
/// serta logika navigasi terstruktur antar 4 halaman utama FinMind.
class ScaffoldWithNavBar extends StatelessWidget {
  const ScaffoldWithNavBar({
    super.key,
    required this.currentIndex,
    required this.body,
    this.appBar,
    this.onTabSelected,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.backgroundColor,
    this.useSafeArea = true,
  });

  /// Indeks tab aktif (`0`: Beranda, `1`: Transaksi, `2`: Anggaran, `3`: Wawasan).
  /// Nilai negatif seperti `-1` menandakan halaman sekunder (misalnya Profil).
  final int currentIndex;

  /// Konten utama halaman.
  final Widget body;

  /// AppBar halaman (disarankan menggunakan [FinMindAppBar]).
  final PreferredSizeWidget? appBar;

  /// Handler custom perpindahan tab. Jika `null`, otomatis menavigasi
  /// ke halaman utama yang sesuai.
  final ValueChanged<int>? onTabSelected;

  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final Color? backgroundColor;
  final bool useSafeArea;

  void _handleDefaultNavigation(BuildContext context, int index) {
    if (index == currentIndex) return;

    final Widget? destination = switch (index) {
      0 => const DashboardPage(),
      1 => const TransaksiPage(),
      2 => const AnggaranPage(),
      3 => const RekomendasiKeuanganPage(),
      _ => null,
    };

    if (destination != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => destination),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? AppColors.background;
    return Scaffold(
      backgroundColor: bg,
      appBar: appBar,
      body: useSafeArea ? SafeArea(bottom: false, child: body) : body,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
      bottomNavigationBar: FinMindBottomNavBar(
        currentIndex: currentIndex,
        backgroundColor: bg,
        onTap: (index) {
          if (onTabSelected != null) {
            onTabSelected!(index);
          } else {
            _handleDefaultNavigation(context, index);
          }
        },
      ),
    );
  }
}
