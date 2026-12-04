import 'package:flutter/material.dart';
import 'package:finmind/common/widgets/button/basic_app_button.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';

/// Jenis tampilan status yang didukung oleh [StateView].
enum StateViewType { loading, empty, error, info }

/// Komponen reusable untuk menampilkan status `loading`, `empty`, `error`, dan `info`.
class StateView extends StatelessWidget {
  const StateView({
    super.key,
    required this.type,
    this.title,
    this.message,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  /// Tampilan status sedang memuat data.
  const StateView.loading({
    super.key,
    this.title,
    this.message = 'Memuat data...',
    this.compact = false,
  })  : type = StateViewType.loading,
        icon = null,
        actionLabel = null,
        onAction = null;

  /// Tampilan status ketika daftar atau data kosong.
  const StateView.empty({
    super.key,
    this.title = 'Belum Ada Data',
    this.message = 'Data akan tampil di sini setelah Anda menambahkan catatan.',
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  }) : type = StateViewType.empty;

  /// Tampilan status gagal memuat dengan tombol coba lagi opsional.
  const StateView.error({
    super.key,
    this.title = 'Terjadi Kendala',
    this.message = 'Tidak dapat menampilkan data saat ini. Silakan coba lagi.',
    this.icon = Icons.error_outline_rounded,
    this.actionLabel = 'Coba Lagi',
    VoidCallback? onRetry,
    this.compact = false,
  })  : type = StateViewType.error,
        onAction = onRetry;

  /// Tampilan status informatif ketika data belum tersedia untuk periode/filter aktif.
  const StateView.info({
    super.key,
    this.title = 'Informasi',
    this.message = 'Data belum tersedia untuk pilihan ini.',
    this.icon = Icons.info_outline_rounded,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  }) : type = StateViewType.info;

  final StateViewType type;
  final String? title;
  final String? message;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (accentColor, bgColor, defaultIcon) = switch (type) {
      StateViewType.loading => (
          AppColors.primary,
          AppColors.lightBlueBackground,
          Icons.hourglass_empty_rounded,
        ),
      StateViewType.empty => (
          AppColors.textSecondary,
          AppColors.surfaceSecondary,
          Icons.inbox_outlined,
        ),
      StateViewType.error => (
          AppColors.danger,
          AppColors.dangerLight,
          Icons.error_outline_rounded,
        ),
      StateViewType.info => (
          AppColors.info,
          AppColors.lightBlueBackground,
          Icons.info_outline_rounded,
        ),
    };

    final padding = compact
        ? const EdgeInsets.symmetric(horizontal: 16, vertical: 20)
        : const EdgeInsets.symmetric(horizontal: 24, vertical: 36);

    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(compact ? 16 : 20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (type == StateViewType.loading)
            SizedBox(
              width: compact ? 28 : 36,
              height: compact ? 28 : 36,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(accentColor),
              ),
            )
          else
            Container(
              padding: EdgeInsets.all(compact ? 10 : 14),
              decoration: BoxDecoration(
                color: bgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon ?? defaultIcon,
                color: accentColor,
                size: compact ? 24 : 30,
              ),
            ),
          if (title != null && title!.isNotEmpty) ...[
            SizedBox(height: compact ? 10 : 14),
            Text(
              title!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: compact ? 14 : 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
          if (message != null && message!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: compact ? 12 : 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          if (onAction != null && actionLabel != null && actionLabel!.isNotEmpty) ...[
            SizedBox(height: compact ? 12 : 16),
            BasicAppButton(
              onPressed: onAction,
              title: actionLabel!,
              width: compact ? 140 : 180,
              height: compact ? 40 : 44,
              isOutlined: type != StateViewType.error,
              backgroundColor:
                  type == StateViewType.error ? AppColors.primary : null,
              textStyle: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: type == StateViewType.error
                    ? AppColors.textOnPrimary
                    : AppColors.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
