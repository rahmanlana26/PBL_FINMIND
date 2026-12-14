import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/presentation/helpers/category_visual_mapper.dart';

void main() {
  test('ikon tag kategori server mengikuti nama kategori', () {
    expect(CategoryVisualMapper.iconFor('utensils'), Icons.restaurant_outlined);
    expect(CategoryVisualMapper.iconFor('car'), Icons.directions_car_outlined);
    expect(CategoryVisualMapper.iconFor('book'), Icons.menu_book_outlined);
    expect(CategoryVisualMapper.iconFor('briefcase'), Icons.work_outline);
    expect(
      CategoryVisualMapper.iconForCategory('Makanan & Minuman', ikon: 'tag'),
      Icons.restaurant_outlined,
    );
    expect(
      CategoryVisualMapper.iconForCategory('Hiburan & Gaya Hidup', ikon: 'tag'),
      Icons.local_cafe_outlined,
    );
    expect(
      CategoryVisualMapper.iconForCategory('Kos & Utilitas'),
      Icons.home_outlined,
    );
    expect(
      CategoryVisualMapper.iconForCategory(
        'Freelance / Part-time',
        ikon: 'tag',
      ),
      Icons.work_outline,
    );
    expect(
      CategoryVisualMapper.iconForCategory(
        'Makanan & Minuman',
        ikon: 'local_cafe',
      ),
      Icons.local_cafe_outlined,
    );
    expect(
      CategoryVisualMapper.iconForCategory('Kustom', ikon: 'tag'),
      Icons.category_outlined,
    );
  });

  group('CategoryVisualMapper.iconFor', () {
    test('memetakan nama ikon backend ke IconData Material', () {
      expect(CategoryVisualMapper.iconFor('restaurant'), isNotNull);
      expect(CategoryVisualMapper.iconFor('directions_bus'), isNotNull);
      expect(CategoryVisualMapper.iconFor('school'), isNotNull);
    });

    test('tidak peka huruf besar/kecil dan spasi tepi', () {
      expect(
        CategoryVisualMapper.iconFor('  Restaurant '),
        CategoryVisualMapper.iconFor('restaurant'),
      );
    });

    test('nilai kosong atau tak dikenal jatuh ke fallbackIcon', () {
      expect(
        CategoryVisualMapper.iconFor(null),
        CategoryVisualMapper.fallbackIcon,
      );
      expect(
        CategoryVisualMapper.iconFor(''),
        CategoryVisualMapper.fallbackIcon,
      );
      expect(
        CategoryVisualMapper.iconFor('ikon-tidak-ada'),
        CategoryVisualMapper.fallbackIcon,
      );
    });
  });

  group('CategoryVisualMapper.colorFor', () {
    test('mengurai hex 6 digit dengan prefiks #', () {
      expect(CategoryVisualMapper.colorFor('#3b82f6'), const Color(0xFF3B82F6));
    });

    test('mengurai hex 6 digit tanpa prefiks', () {
      expect(CategoryVisualMapper.colorFor('10b981'), const Color(0xFF10B981));
    });

    test('mengurai hex 8 digit (dengan alpha)', () {
      expect(
        CategoryVisualMapper.colorFor('#80ef4444'),
        const Color(0x80EF4444),
      );
    });

    test('warna tak valid jatuh ke fallbackColor tanpa melempar', () {
      expect(
        CategoryVisualMapper.colorFor(null),
        CategoryVisualMapper.fallbackColor,
      );
      expect(
        CategoryVisualMapper.colorFor(''),
        CategoryVisualMapper.fallbackColor,
      );
      expect(
        CategoryVisualMapper.colorFor('#xyz'),
        CategoryVisualMapper.fallbackColor,
      );
      expect(
        CategoryVisualMapper.colorFor('#12345'),
        CategoryVisualMapper.fallbackColor,
      );
    });

    test('tryParseColor mengembalikan null untuk nilai tak valid', () {
      expect(CategoryVisualMapper.tryParseColor('#3b82f6'), isNotNull);
      expect(CategoryVisualMapper.tryParseColor('bukan-warna'), isNull);
      expect(CategoryVisualMapper.tryParseColor(null), isNull);
    });
  });

  group('CategoryVisualMapper.backgroundFor', () {
    test('memakai warna kategori dengan opasitas rendah', () {
      final background = CategoryVisualMapper.backgroundFor('#3b82f6');
      expect(background.a, lessThan(1.0));
      expect(background.r, const Color(0xFF3B82F6).r);
    });

    test('fallback tetap menghasilkan latar transparan sebagian', () {
      final background = CategoryVisualMapper.backgroundFor(null);
      expect(background.a, lessThan(1.0));
      expect(background.r, AppColors.primary.r);
    });
  });
}
