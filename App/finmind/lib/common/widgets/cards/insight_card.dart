import 'package:flutter/material.dart';
import 'package:finmind/common/widgets/button/basic_app_button.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';

/// Kartu wawasan, rekomendasi, atau evaluasi keuangan reusable pada FinMind.
class InsightCard extends StatelessWidget {
  const InsightCard({
    super.key,
    required this.title,
    this.description = '',
    this.descriptionSpan,
    this.subtitle,
    this.badgeLabel,
    this.badgeVariant = PillTagVariant.info,
    this.category,
    this.highlightText,
    this.icon = Icons.lightbulb_outline,
    this.accentColor,
    this.iconBackgroundColor,
    this.actionLabel,
    this.actionIcon,
    this.onActionPressed,
    this.isPrimaryAction = true,
    this.isActionApplied = false,
    this.isHighlightedSurface = false,
    this.onTap,
  });

  /// Judul utama wawasan atau rekomendasi.
  final String title;

  /// Penjelasan ringkas atau saran tindakan untuk pengguna.
  final String description;

  /// Penjelasan berformat kaya (`TextSpan`) jika membutuhkan sorotan angka/teks.
  final InlineSpan? descriptionSpan;

  /// Subjudul opsional di bawah judul (misalnya `Evaluasi Mingguan Pos Konsumsi`).
  final String? subtitle;

  /// Label badge status/kategori di kartu (contoh: `Prioritas Tinggi`, `FORECASTING`).
  final String? badgeLabel;

  /// Variasi warna untuk [badgeLabel].
  final PillTagVariant badgeVariant;

  /// Kategori kanonis dari [AppConstants] jika wawasan terkait pos tertentu.
  final CategoryItem? category;

  /// Angka/nilai sorotan opsional di samping badge atau header.
  final String? highlightText;

  /// Ikon wawasan di sisi kiri.
  final IconData icon;

  /// Warna aksen ikon dan indikator.
  final Color? accentColor;

  /// Warna wadah ikon.
  final Color? iconBackgroundColor;

  /// Label tombol tindakan di bagian bawah kartu.
  final String? actionLabel;

  /// Ikon opsional untuk tombol tindakan.
  final IconData? actionIcon;

  /// Callback ketika tombol tindakan ditekan.
  final VoidCallback? onActionPressed;

  /// Menentukan apakah tombol tindakan memakai gaya filled utama atau soft outlined.
  final bool isPrimaryAction;

  /// Menandai tindakan telah diterapkan (`Telah Diterapkan`).
  final bool isActionApplied;

  /// Menggunakan latar biru muda lembut seperti banner *Wawasan FinMind*.
  final bool isHighlightedSurface;

  /// Callback ketika seluruh kartu diketuk.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final resolvedAccent = accentColor ?? _defaultAccent(badgeVariant);
    final resolvedIconBg = iconBackgroundColor ?? _defaultIconBg(badgeVariant);
    final cardBg =
        isHighlightedSurface ? AppColors.lightBlueBackground : AppColors.surface;
    final cardBorder = isActionApplied
        ? AppColors.primaryLight
        : (isHighlightedSurface ? AppColors.blueBorder : AppColors.cardBorder);

    final innerContent = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isHighlightedSurface
                      ? AppColors.primaryDark
                      : resolvedIconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: isHighlightedSurface
                      ? AppColors.textOnPrimary
                      : resolvedAccent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (badgeLabel != null ||
                        category != null ||
                        highlightText != null) ...[
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (badgeLabel != null)
                            PillTag(
                              label: badgeLabel!,
                              variant: badgeVariant,
                              fontSize: 10,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                            ),
                          if (category != null)
                            PillTag.fromCategory(
                              category!,
                              fontSize: 10,
                            ),
                          if (highlightText != null)
                            Text(
                              highlightText!,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: resolvedAccent,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (onTap != null && actionLabel == null)
                const Padding(
                  padding: EdgeInsets.only(left: 6, top: 2),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                ),
            ],
          ),
          if (descriptionSpan != null || description.isNotEmpty) ...[
            const SizedBox(height: 10),
            if (descriptionSpan != null)
              RichText(
                text: TextSpan(
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                  children: [descriptionSpan!],
                ),
              )
            else
              Text(
                description,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
          ],
          if (actionLabel != null && actionLabel!.isNotEmpty) ...[
            const SizedBox(height: 14),
            BasicAppButton(
              onPressed: onActionPressed,
              title: isActionApplied ? 'Telah Diterapkan' : actionLabel!,
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              icon: isActionApplied ? Icons.check_circle_outline : actionIcon,
              iconSize: 17,
              backgroundColor: isActionApplied
                  ? AppColors.stepIndicator
                  : (isPrimaryAction
                      ? AppColors.primaryNavy
                      : AppColors.lightBlueBackground),
              foregroundColor: (isPrimaryAction || isActionApplied)
                  ? AppColors.textOnPrimary
                  : AppColors.stepIndicator,
              borderColor: (isPrimaryAction || isActionApplied)
                  ? Colors.transparent
                  : AppColors.primarySoft,
              textStyle: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: (isPrimaryAction || isActionApplied)
                    ? AppColors.textOnPrimary
                    : AppColors.stepIndicator,
              ),
            ),
          ],
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(20),
                child: innerContent,
              )
            : innerContent,
      ),
    );
  }

  Color _defaultAccent(PillTagVariant variant) {
    return switch (variant) {
      PillTagVariant.primary => AppColors.primary,
      PillTagVariant.info => AppColors.stepIndicator,
      PillTagVariant.success => AppColors.successDark,
      PillTagVariant.warning => AppColors.warningDark,
      PillTagVariant.danger => AppColors.danger,
      PillTagVariant.neutral => AppColors.textSecondary,
    };
  }

  Color _defaultIconBg(PillTagVariant variant) {
    return switch (variant) {
      PillTagVariant.primary => AppColors.primarySoft,
      PillTagVariant.info => AppColors.lightBlueBackground,
      PillTagVariant.success => AppColors.successLight,
      PillTagVariant.warning => AppColors.warningLight,
      PillTagVariant.danger => AppColors.dangerLight,
      PillTagVariant.neutral => AppColors.surfaceSecondary,
    };
  }
}
