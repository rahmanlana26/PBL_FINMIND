import 'package:flutter/material.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';

/// Variasi warna semantik untuk [PillTag].
enum PillTagVariant {
  primary,
  info,
  success,
  warning,
  danger,
  neutral,
}

/// Komponen label kapsul reusable untuk status, risiko, kategori, atau tren angka.
class PillTag extends StatelessWidget {
  const PillTag({
    super.key,
    required this.label,
    this.variant = PillTagVariant.info,
    this.icon,
    this.showDot = false,
    this.backgroundColor,
    this.textColor,
    this.borderColor,
    this.fontSize = 10.5,
    this.iconSize = 13,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  });

  /// Membuat [PillTag] dari konfigurasi [CategoryItem] terpusat.
  factory PillTag.fromCategory(
    CategoryItem category, {
    Key? key,
    bool showIcon = false,
    double fontSize = 10.5,
  }) {
    return PillTag(
      key: key,
      label: category.name,
      icon: showIcon ? category.icon : null,
      textColor: category.color,
      backgroundColor: category.backgroundColor,
      fontSize: fontSize,
    );
  }

  /// Teks yang ditampilkan di dalam label kapsul.
  final String label;

  /// Variasi warna bawaan untuk status atau tingkat kepentingan.
  final PillTagVariant variant;

  /// Ikon opsional di sebelah kiri teks.
  final IconData? icon;

  /// Menampilkan indikator titik warna di kiri teks jika `true`.
  final bool showDot;

  /// Warna latar khusus jika ingin menimpa warna dari [variant].
  final Color? backgroundColor;

  /// Warna teks/ikon khusus jika ingin menimpa warna dari [variant].
  final Color? textColor;

  /// Warna border tipis opsional.
  final Color? borderColor;

  /// Ukuran font teks label.
  final double fontSize;

  /// Ukuran ikon saat [icon] disediakan.
  final double iconSize;

  /// Ruang dalam kapsul.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = _resolvePalette(variant);
    final resolvedBg = backgroundColor ?? palette.$1;
    final resolvedFg = textColor ?? palette.$2;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: resolvedBg,
        borderRadius: BorderRadius.circular(20),
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: resolvedFg,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          if (icon != null) ...[
            Icon(icon, size: iconSize, color: resolvedFg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.bold,
                color: resolvedFg,
              ),
            ),
          ),
        ],
      ),
    );
  }

  (Color, Color) _resolvePalette(PillTagVariant value) {
    return switch (value) {
      PillTagVariant.primary => (AppColors.primarySoft, AppColors.primaryDark),
      PillTagVariant.info => (AppColors.lightBlueBackground, AppColors.info),
      PillTagVariant.success => (AppColors.successLight, AppColors.successDark),
      PillTagVariant.warning => (AppColors.warningLight, AppColors.warningDark),
      PillTagVariant.danger => (AppColors.dangerLight, AppColors.dangerDark),
      PillTagVariant.neutral => (
          AppColors.surfaceSecondary,
          AppColors.textSecondary,
        ),
    };
  }
}
