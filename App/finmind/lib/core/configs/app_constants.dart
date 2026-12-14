import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';

/// Jenis transaksi keuangan mahasiswa pada FinMind.
enum TransactionType { income, expense }

/// Representasi data kategori terpusat untuk Transaksi, Anggaran, dan Wawasan.
class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.backgroundColor,
    required this.type,
    this.subtitle = '',
    this.aliases = const [],
  });

  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final Color backgroundColor;
  final TransactionType type;
  final String subtitle;
  final List<String> aliases;

  /// Mengecek apakah [query] cocok dengan nama kategori, id, atau daftar aliasnya.
  bool matches(String query) {
    final normalized = _normalize(query);
    if (_normalize(name) == normalized || _normalize(id) == normalized) {
      return true;
    }
    return aliases.any((alias) => _normalize(alias) == normalized);
  }

  static String _normalize(String value) => value
      .replaceAll('\n', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .toLowerCase();
}

/// Konstanta terpusat aplikasi FinMind (kategori, metrik UI, dan label navigasi).
class AppConstants {
  AppConstants._();

  static const String appName = 'FinMind';
  static const String defaultSemesterBadge = 'Smtr Genap';
  static const String currentMonthPeriodLabel = 'Okt 2024';
  static const double horizontalPadding = 20.0;
  static const double bottomScrollPadding = 32.0;
  static const double maxContentWidth = 600.0;
  static const double cardRadius = 20.0;
  static const double buttonRadius = 14.0;
  static const double pillRadius = 30.0;

  /// Menghitung padding horizontal responsif untuk mobile (`360px–412px`) hingga layar lebar.
  static double responsiveHorizontalPadding(double screenWidth) {
    if (screenWidth <= maxContentWidth) {
      return horizontalPadding;
    }
    return math.max(horizontalPadding, (screenWidth - maxContentWidth) / 2);
  }

  /// Label menu utama pada Bottom Navigation Bar.
  static const List<String> bottomNavLabels = [
    'Beranda',
    'Transaksi',
    'Anggaran',
    'Wawasan',
  ];

  // ── Kategori Pemasukan Kanonis ──
  static const CategoryItem catUangSaku = CategoryItem(
    id: 'uang_saku',
    name: 'Uang Saku',
    subtitle: 'Orang Tua',
    icon: Icons.people_outline,
    color: AppColors.primary,
    backgroundColor: AppColors.lightBlueBackground,
    type: TransactionType.income,
    aliases: ['Kiriman Ortu', 'Kiriman Uang Saku', 'Uang Saku / Kiriman'],
  );

  static const CategoryItem catBeasiswa = CategoryItem(
    id: 'beasiswa',
    name: 'Beasiswa',
    subtitle: 'Kampus / Lembaga',
    icon: Icons.school_outlined,
    color: AppColors.stepIndicator,
    backgroundColor: AppColors.primarySoft,
    type: TransactionType.income,
  );

  static const CategoryItem catGajiMagang = CategoryItem(
    id: 'gaji_magang',
    name: 'Gaji Magang',
    subtitle: 'Freelance / Kerja',
    icon: Icons.work_outline,
    color: AppColors.successDark,
    backgroundColor: AppColors.successLight,
    type: TransactionType.income,
    aliases: ['Magang', 'Freelance', 'Honor Magang', 'Freelance / Part-time'],
  );

  static const CategoryItem catJualBekas = CategoryItem(
    id: 'jual_bekas',
    name: 'Jual Bekas',
    subtitle: 'Preloved Buku / Alat',
    icon: Icons.menu_book_outlined,
    color: AppColors.accentBlue,
    backgroundColor: AppColors.lightBlueBackground,
    type: TransactionType.income,
    aliases: ['Preloved'],
  );

  static const CategoryItem catHadiahLomba = CategoryItem(
    id: 'hadiah_lomba',
    name: 'Hadiah Lomba',
    subtitle: 'Prestasi & Bonus',
    icon: Icons.emoji_events_outlined,
    color: AppColors.warningDark,
    backgroundColor: AppColors.warningLight,
    type: TransactionType.income,
    aliases: ['Prestasi', 'Bonus'],
  );

  static const CategoryItem catPemasukanLainnya = CategoryItem(
    id: 'pemasukan_lainnya',
    name: 'Lainnya',
    subtitle: 'Pemasukan lain',
    icon: Icons.more_horiz,
    color: AppColors.textSecondary,
    backgroundColor: AppColors.surfaceSecondary,
    type: TransactionType.income,
    aliases: ['Pemasukan Lainnya'],
  );

  /// Daftar kategori Pemasukan standar FinMind.
  static const List<CategoryItem> incomeCategories = [
    catUangSaku,
    catBeasiswa,
    catGajiMagang,
    catJualBekas,
    catHadiahLomba,
    catPemasukanLainnya,
  ];

  // ── Kategori Pengeluaran & Anggaran Kanonis ──
  static const CategoryItem catMakanan = CategoryItem(
    id: 'makanan_minuman',
    name: 'Makanan & Minuman',
    subtitle: 'Konsumsi Harian',
    icon: Icons.restaurant_outlined,
    color: AppColors.accentBlue,
    backgroundColor: AppColors.lightBlueBackground,
    type: TransactionType.expense,
    aliases: ['Makanan & Minum', 'Makan & Minum', 'Makanan', 'Makan'],
  );

  static const CategoryItem catTransportasi = CategoryItem(
    id: 'transportasi',
    name: 'Transportasi',
    subtitle: 'Perjalanan & BBM',
    icon: Icons.directions_bus_outlined,
    color: AppColors.stepIndicator,
    backgroundColor: AppColors.primarySoft,
    type: TransactionType.expense,
    aliases: ['Transportasi Harian', 'Transportasi Kampus'],
  );

  static const CategoryItem catKuliah = CategoryItem(
    id: 'kuliah_buku',
    name: 'Kuliah & Buku',
    subtitle: 'Kebutuhan Akademik',
    icon: Icons.menu_book_outlined,
    color: AppColors.primaryDark,
    backgroundColor: AppColors.surfaceSecondary,
    type: TransactionType.expense,
    aliases: [
      'Kebutuhan Kuliah & Buku',
      'Kebutuhan Kuliah',
      'Kuliah & Edukasi',
      'Kuliah',
      'Akademik & Buku',
    ],
  );

  static const CategoryItem catKosTagihan = CategoryItem(
    id: 'kos_tagihan',
    name: 'Kos & Tagihan',
    subtitle: 'Sewa, Listrik & Data',
    icon: Icons.home_outlined,
    color: AppColors.primary,
    backgroundColor: AppColors.lightBlueBackground,
    type: TransactionType.expense,
    aliases: [
      'Kos & Tagihan Pokok',
      'Biaya Kos & Listrik',
      'Paket Data & Tagihan',
      'Tagihan',
      'Kos & Utilitas',
    ],
  );

  static const CategoryItem catHiburan = CategoryItem(
    id: 'hiburan',
    name: 'Hiburan',
    subtitle: 'Kafe, Nonton & Sosial',
    icon: Icons.local_cafe_outlined,
    color: AppColors.danger,
    backgroundColor: AppColors.dangerLight,
    type: TransactionType.expense,
    aliases: [
      'Hiburan & Hangout',
      'Hiburan & Sosial',
      'Hiburan & Nongkrong',
      'Hiburan & Santai',
      'Hiburan & Gaya Hidup',
    ],
  );

  static const CategoryItem catKesehatan = CategoryItem(
    id: 'kesehatan',
    name: 'Kesehatan',
    subtitle: 'Obat & Perawatan',
    icon: Icons.medical_services_outlined,
    color: AppColors.successDark,
    backgroundColor: AppColors.successLight,
    type: TransactionType.expense,
    aliases: ['Medis & Obat'],
  );

  static const CategoryItem catDanaCadangan = CategoryItem(
    id: 'dana_cadangan',
    name: 'Dana Cadangan',
    subtitle: 'Darurat & Tak Terduga',
    icon: Icons.savings_outlined,
    color: AppColors.warningDark,
    backgroundColor: AppColors.warningLight,
    type: TransactionType.expense,
    aliases: [
      'Dana Cadangan & Tak Terduga',
      'Dana Darurat',
      'Tak Terduga',
      'Kategori Lain',
    ],
  );

  /// Daftar kategori Pengeluaran & Anggaran standar FinMind.
  static const List<CategoryItem> expenseCategories = [
    catMakanan,
    catTransportasi,
    catKuliah,
    catKosTagihan,
    catHiburan,
    catKesehatan,
    catDanaCadangan,
  ];

  /// Gabungan seluruh kategori pemasukan dan pengeluaran.
  static List<CategoryItem> get allCategories => [
    ...incomeCategories,
    ...expenseCategories,
  ];

  /// Mencari konfigurasi kategori berdasarkan [id] atau nama/aliasnya.
  static CategoryItem resolveCategory(
    String nameOrId, {
    TransactionType? type,
  }) {
    final pool = switch (type) {
      TransactionType.income => incomeCategories,
      TransactionType.expense => expenseCategories,
      null => allCategories,
    };

    for (final category in pool) {
      if (category.matches(nameOrId)) {
        return category;
      }
    }

    return type == TransactionType.income
        ? catPemasukanLainnya
        : catDanaCadangan;
  }
}
