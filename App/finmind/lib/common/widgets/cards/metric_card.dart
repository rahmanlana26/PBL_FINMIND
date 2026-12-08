import 'package:flutter/material.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';

/// Kartu metrik reusable untuk menampilkan angka utama, label, ikon, serta perubahan/sub-info.
class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.iconColor,
    this.iconBackgroundColor,
    this.subtitle,
    this.deltaLabel,
    this.deltaVariant = PillTagVariant.info,
    this.deltaIcon,
    this.trailing,
    this.footer,
    this.onTap,
    this.compact = false,
    this.backgroundColor,
    this.borderColor,
    this.padding,
  });

  /// Label metrik (contoh: `Total Saldo Tersedia`, `Potensi Hemat`).
  final String label;

  /// Nilai utama yang ditonjolkan (contoh: `Rp 2.450.000`, `82/100`).
  final String value;

  /// Ikon pendukung metrik.
  final IconData? icon;

  /// Warna ikon metrik.
  final Color? iconColor;

  /// Warna latar belakang wadah ikon.
  final Color? iconBackgroundColor;

  /// Keterangan tambahan di bawah nilai utama.
  final String? subtitle;

  /// Label perubahan atau persentase dalam bentuk kapsul (contoh: `Turun -13%`).
  final String? deltaLabel;

  /// Variasi warna semantik untuk [deltaLabel].
  final PillTagVariant deltaVariant;

  /// Ikon opsional di dalam kapsul [deltaLabel].
  final IconData? deltaIcon;

  /// Widget opsional di pojok kanan atas kartu.
  final Widget? trailing;

  /// Konten tambahan di bagian bawah kartu (misalnya progress bar).
  final Widget? footer;

  /// Callback ketika kartu ditekan.
  final VoidCallback? onTap;

  /// Menggunakan ukuran ringkas untuk layout grid 2 kolom.
  final bool compact;

  /// Warna latar kartu.
  final Color? backgroundColor;

  /// Warna garis tepi kartu.
  final Color? borderColor;

  /// Padding internal kartu.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final radius = compact ? 16.0 : 20.0;
    final resolvedPadding = padding ?? EdgeInsets.all(compact ? 13 : 18);

    final content = Padding(
      padding: resolvedPadding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxBadgeWidth = constraints.maxWidth * 0.45;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Container(
                      padding: EdgeInsets.all(compact ? 6.5 : 9),
                      decoration: BoxDecoration(
                        color:
                            iconBackgroundColor ??
                            AppColors.lightBlueBackground,
                        borderRadius: BorderRadius.circular(compact ? 10 : 12),
                      ),
                      child: Icon(
                        icon,
                        color: iconColor ?? AppColors.primary,
                        size: compact ? 15 : 20,
                      ),
                    ),
                    SizedBox(width: compact ? 8 : 10),
                  ],
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 11 : 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxBadgeWidth),
                      child: trailing!,
                    ),
                  ] else if (deltaLabel != null && !compact) ...[
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxBadgeWidth),
                      child: PillTag(
                        label: deltaLabel!,
                        variant: deltaVariant,
                        icon: deltaIcon,
                      ),
                    ),
                  ],
                ],
              ),
              SizedBox(height: compact ? 9 : 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: compact ? 16.5 : 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (deltaLabel != null && compact) ...[
                const SizedBox(height: 8),
                PillTag(
                  label: deltaLabel!,
                  variant: deltaVariant,
                  icon: deltaIcon,
                  fontSize: 10,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                ),
              ],
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 10.5 : 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              if (footer != null) ...[const SizedBox(height: 12), footer!],
            ],
          );
        },
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(radius),
                child: content,
              )
            : content,
      ),
    );
  }
}
