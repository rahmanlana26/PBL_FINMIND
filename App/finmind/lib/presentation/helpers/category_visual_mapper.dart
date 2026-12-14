import 'package:flutter/material.dart';

import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/data/models/category.dart';

/// Menerjemahkan `ikon` dan `warna` dari [Category] menjadi tipe Flutter.
///
/// Lapisan data sengaja menyimpan keduanya sebagai teks (`restaurant`,
/// `#3b82f6`) agar tidak bergantung pada Flutter Material. Mapper inilah
/// satu-satunya tempat konversi tersebut dilakukan, sehingga:
///
/// - Nama ikon tak dikenal **tidak** membuat aplikasi gagal; nilainya jatuh ke
///   [fallbackIcon] (`Icons.tag`).
/// - Warna tak valid jatuh ke [fallbackColor], bukan melempar `FormatException`.
///
/// Daftar ikon diambil dari nama ikon Material yang dipakai backend pada
/// seed kategori (`app/models/category.py`).
abstract final class CategoryVisualMapper {
  /// Ikon pengganti bila `ikon` kosong atau tidak dikenali.
  static const IconData fallbackIcon = Icons.tag;

  /// Warna pengganti bila `warna` kosong atau bukan hex valid.
  static const Color fallbackColor = AppColors.primary;

  /// Peta nama ikon backend → [IconData].
  ///
  /// Kunci ditulis tanpa prefiks `Icons.` dan dalam huruf kecil, sama seperti
  /// yang dikirim backend. Tambahkan entri baru di sini bila seed kategori
  /// menambah ikon.
  static const Map<String, IconData> _iconMap = <String, IconData>{
    // Nama ikon yang dipakai seeder backend.
    'utensils': Icons.restaurant_outlined,
    'car': Icons.directions_car_outlined,
    'book': Icons.menu_book_outlined,
    'sparkles': Icons.local_cafe_outlined,
    'heart': Icons.medical_services_outlined,
    'wallet': Icons.account_balance_wallet_outlined,
    'award': Icons.school_outlined,
    'briefcase': Icons.work_outline,
    'plus-circle': Icons.add_circle_outline,
    // Umum / default
    'tag': Icons.tag,
    'label': Icons.label_outline,
    'category': Icons.category_outlined,
    'more_horiz': Icons.more_horiz,
    'receipt': Icons.receipt_outlined,
    'receipt_long': Icons.receipt_long_outlined,
    'payments': Icons.payments_outlined,
    'account_balance_wallet': Icons.account_balance_wallet_outlined,
    'attach_money': Icons.attach_money,
    'savings': Icons.savings_outlined,

    // Pemasukan
    'people': Icons.people_outline,
    'school': Icons.school_outlined,
    'work': Icons.work_outline,
    'menu_book': Icons.menu_book_outlined,
    'emoji_events': Icons.emoji_events_outlined,
    'card_giftcard': Icons.card_giftcard_outlined,
    'trending_up': Icons.trending_up,

    // Pengeluaran
    'restaurant': Icons.restaurant_outlined,
    'fastfood': Icons.fastfood_outlined,
    'local_cafe': Icons.local_cafe_outlined,
    'directions_bus': Icons.directions_bus_outlined,
    'directions_car': Icons.directions_car_outlined,
    'local_gas_station': Icons.local_gas_station_outlined,
    'home': Icons.home_outlined,
    'bolt': Icons.bolt_outlined,
    'wifi': Icons.wifi,
    'phone_android': Icons.phone_android_outlined,
    'medical_services': Icons.medical_services_outlined,
    'local_hospital': Icons.local_hospital_outlined,
    'fitness_center': Icons.fitness_center_outlined,
    'sports_esports': Icons.sports_esports_outlined,
    'movie': Icons.movie_outlined,
    'shopping_bag': Icons.shopping_bag_outlined,
    'shopping_cart': Icons.shopping_cart_outlined,
    'checkroom': Icons.checkroom_outlined,
    'content_cut': Icons.content_cut_outlined,
    'print': Icons.print_outlined,
    'devices': Icons.devices_outlined,
    'volunteer_activism': Icons.volunteer_activism_outlined,
  };

  /// Mengubah nama ikon dari backend menjadi [IconData].
  ///
  /// Pencocokan tidak peka huruf besar/kecil dan mengabaikan spasi tepi.
  /// Nilai `null`, kosong, atau tak dikenal menghasilkan [fallbackIcon]
  /// sehingga tidak pernah melempar galat.
  static IconData iconFor(String? ikon) {
    final key = ikon?.trim().toLowerCase() ?? '';
    if (key.isEmpty) return fallbackIcon;
    return _iconMap[key] ?? fallbackIcon;
  }

  /// Gunakan ikon khusus server; kategori dengan ikon tag mengikuti namanya.
  static IconData iconForCategory(String nama, {String? ikon}) {
    final key = ikon?.trim().toLowerCase() ?? '';
    if (key != 'tag' && _iconMap.containsKey(key)) return _iconMap[key]!;
    final category = AppConstants.resolveCategory(nama);
    return category.matches(nama) ? category.icon : Icons.category_outlined;
  }

  /// Mengubah hex string dari backend (`#RRGGBB` / `#AARRGGBB`) menjadi [Color].
  ///
  /// Menerima bentuk dengan atau tanpa `#`, 6 digit (`#3b82f6`) maupun 8 digit
  /// (`#ff3b82f6`). Warna tak valid menghasilkan [fallbackColor].
  static Color colorFor(String? warna) {
    final parsed = tryParseColor(warna);
    return parsed ?? fallbackColor;
  }

  /// Varian [colorFor] yang mengembalikan `null` untuk nilai tak valid.
  ///
  /// Dipakai bila pemanggil ingin membedakan "warna tidak ada" dari warna
  /// pengganti.
  static Color? tryParseColor(String? warna) {
    if (warna == null) return null;
    var hex = warna.trim();
    if (hex.isEmpty) return null;
    if (hex.startsWith('#')) hex = hex.substring(1);
    if (hex.length == 6) hex = 'ff$hex';
    if (hex.length != 8) return null;
    final value = int.tryParse(hex, radix: 16);
    if (value == null) return null;
    return Color(value);
  }

  /// Warna latar lembut untuk ikon kategori.
  ///
  /// Warna kategori dipertahankan sebagai aksen ikon, sedangkan latarnya diberi
  /// opasitas rendah agar tetap terbaca di atas permukaan putih.
  static Color backgroundFor(String? warna) {
    final color = colorFor(warna);
    return color.withValues(alpha: 0.12);
  }

  /// Ikon untuk [Category]; `null` dianggap kategori tak dikenal.
  static IconData iconOf(Category? category) =>
      iconForCategory(category?.nama ?? '', ikon: category?.ikon);

  /// Warna aksen untuk [Category]; `null` dianggap kategori tak dikenal.
  static Color colorOf(Category? category) => colorFor(category?.warna);

  /// Warna latar untuk [Category]; `null` dianggap kategori tak dikenal.
  static Color backgroundOf(Category? category) =>
      backgroundFor(category?.warna);
}
