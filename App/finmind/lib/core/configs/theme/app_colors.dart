import 'package:flutter/material.dart';

/// Palet warna resmi FinMind untuk seluruh antarmuka aplikasi.
class AppColors {
  AppColors._();

  // Warna Utama & Varian Biru
  static const Color primary = Color(0xFF2C5A95);
  static const Color primaryDark = Color(0xFF1D3557);
  static const Color primaryNavy = Color(0xFF2C4A6F);
  static const Color primaryLight = Color(0xFF3B82F6);
  static const Color primarySoft = Color(0xFFDBEAFE);

  // Alias kompatibilitas untuk halaman eksisting
  static const Color darkNavy = primaryDark;
  static const Color accentBlue = primaryLight;
  static const Color stepIndicator = Color(0xFF2563EB);
  static const Color lightBlueBackground = Color(0xFFEFF6FF);

  // Latar Belakang & Permukaan Kartu/Panel
  static const Color background = Color(0xFFF8FAFC);
  static const Color scaffoldAlt = Color(0xFFF0F3FA);
  static const Color surface = Colors.white;
  static const Color surfaceSecondary = Color(0xFFF1F5F9);
  static const Color surfaceBlue = lightBlueBackground;
  static const Color cardBorder = Color(0xFFE2E8F0);
  static const Color blueBorder = Color(0xFFBFDBFE);
  static const Color divider = Color(0xFFF1F5F9);

  // Teks
  static const Color textPrimary = Color(0xFF1D3557);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textOnPrimary = Colors.white;

  // Warna Status
  static const Color success = Color(0xFF16A34A);
  static const Color successLight = Color(0xFFDCFCE7);
  static const Color successDark = Color(0xFF15803D);

  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color warningDark = Color(0xFFB45309);

  static const Color danger = Color(0xFFEF4444);
  static const Color dangerLight = Color(0xFFFEE2E2);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color dangerDark = Color(0xFFB91C1C);

  static const Color info = Color(0xFF2563EB);
  static const Color infoLight = Color(0xFFDBEAFE);
}
