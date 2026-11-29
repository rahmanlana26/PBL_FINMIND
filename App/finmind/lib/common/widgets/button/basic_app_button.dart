import 'package:flutter/material.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';

/// Tombol utama reusable FinMind dengan dukungan ikon, loading state,
/// disabled state, varian outlined, serta sudut membulat atau pill.
class BasicAppButton extends StatelessWidget {
  const BasicAppButton({
    super.key,
    required this.onPressed,
    required this.title,
    this.height = 52,
    this.width = double.infinity,
    this.icon,
    this.iconAfterText = false,
    this.iconSize = 20,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.borderRadius = 14,
    this.isPill = false,
    this.isLoading = false,
    this.isEnabled = true,
    this.isOutlined = false,
    this.padding,
    this.textStyle,
  });

  /// Aksi saat tombol ditekan. Jika `null`, tombol otomatis nonaktif.
  final VoidCallback? onPressed;

  /// Teks label tombol.
  final String title;

  /// Tinggi tombol. Default `52`.
  final double? height;

  /// Lebar tombol. Default selebar induk (`double.infinity`).
  final double? width;

  /// Ikon opsional di samping label tombol.
  final IconData? icon;

  /// Menempatkan [icon] di sebelah kanan teks jika `true`.
  final bool iconAfterText;

  /// Ukuran ikon tombol.
  final double iconSize;

  /// Warna latar tombol (filled) atau latar lembut (outlined).
  final Color? backgroundColor;

  /// Warna teks dan ikon tombol.
  final Color? foregroundColor;

  /// Warna garis tepi khusus untuk varian outlined atau bordered.
  final Color? borderColor;

  /// Radius sudut tombol saat [isPill] bernilai `false`.
  final double borderRadius;

  /// Mengubah bentuk tombol menjadi kapsul penuh (radius 30) jika `true`.
  final bool isPill;

  /// Menampilkan indikator loading dan menonaktifkan interaksi jika `true`.
  final bool isLoading;

  /// Mengatur status aktif/nonaktif tombol secara eksplisit.
  final bool isEnabled;

  /// Menggunakan gaya tombol bergaris tepi (outlined) jika `true`.
  final bool isOutlined;

  /// Padding internal konten tombol.
  final EdgeInsetsGeometry? padding;

  /// Gaya teks custom untuk label tombol.
  final TextStyle? textStyle;

  bool get _canPress => isEnabled && !isLoading && onPressed != null;

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = isPill ? 30.0 : borderRadius;
    final resolvedBg = isOutlined
        ? (backgroundColor ?? Colors.transparent)
        : (backgroundColor ?? AppColors.primary);
    final resolvedFg = isOutlined
        ? (foregroundColor ?? AppColors.primary)
        : (foregroundColor ?? AppColors.textOnPrimary);
    final resolvedBorder = borderColor ??
        (isOutlined ? AppColors.primary : Colors.transparent);

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(effectiveRadius),
      side: resolvedBorder == Colors.transparent
          ? BorderSide.none
          : BorderSide(
              color: _canPress ? resolvedBorder : AppColors.cardBorder,
              width: 1.2,
            ),
    );

    final child = _buildContent(resolvedFg);

    final button = isOutlined
        ? OutlinedButton(
            onPressed: _canPress ? onPressed : null,
            style: OutlinedButton.styleFrom(
              backgroundColor: _canPress
                  ? resolvedBg
                  : AppColors.surfaceSecondary,
              foregroundColor: resolvedFg,
              disabledForegroundColor: AppColors.textMuted,
              elevation: 0,
              padding: padding ?? const EdgeInsets.symmetric(horizontal: 18),
              shape: shape,
              side: BorderSide(
                color: _canPress ? resolvedBorder : AppColors.cardBorder,
                width: 1.2,
              ),
            ),
            child: child,
          )
        : ElevatedButton(
            onPressed: _canPress ? onPressed : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: resolvedBg,
              foregroundColor: resolvedFg,
              disabledBackgroundColor: AppColors.cardBorder,
              disabledForegroundColor: AppColors.textMuted,
              elevation: 0,
              shadowColor: Colors.transparent,
              padding: padding ?? const EdgeInsets.symmetric(horizontal: 18),
              shape: shape,
            ),
            child: child,
          );

    return SizedBox(
      width: width,
      height: height,
      child: button,
    );
  }

  Widget _buildContent(Color activeForeground) {
    final contentColor = _canPress ? activeForeground : AppColors.textMuted;

    if (isLoading) {
      return SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          valueColor: AlwaysStoppedAnimation<Color>(contentColor),
        ),
      );
    }

    final effectiveTextStyle = textStyle ??
        TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: contentColor,
        );

    final labelText = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: effectiveTextStyle,
    );

    if (icon == null) {
      return labelText;
    }

    final iconWidget = Icon(icon, size: iconSize, color: contentColor);
    const gap = SizedBox(width: 8);

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: iconAfterText
          ? [Flexible(child: labelText), gap, iconWidget]
          : [iconWidget, gap, Flexible(child: labelText)],
    );
  }
}
