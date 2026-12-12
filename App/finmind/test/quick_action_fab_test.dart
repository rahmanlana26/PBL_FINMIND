import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/common/widgets/quick_action_fab.dart';
import 'package:finmind/core/configs/theme/app_theme.dart';

/// Tes [QuickActionFab] — tombol bulat `+` bergaya WhatsApp pada Beranda.
///
/// Fokus pengujian:
/// 1. Pop-up pilihan awalnya tertutup (tidak ada tombol yang bisa ditekan).
/// 2. Mengetuk tombol utama memunculkan pilihan Pemasukan & Pengeluaran.
/// 3. Memilih salah satu menutup pop-up lalu meneruskan nilai ke `onSelect`.
/// 4. Mengetuk tombol utama lagi menutup pop-up tanpa memanggil `onSelect`.
void main() {
  /// Membangun tombol dengan [onSelect] yang mencatat pilihan terakhir.
  Future<List<bool>> pumpFab(WidgetTester tester) async {
    final selections = <bool>[];

    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomRight,
            child: QuickActionFab(onSelect: selections.add),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    return selections;
  }

  testWidgets('pop-up tertutup saat pertama kali dibangun', (tester) async {
    await pumpFab(tester);

    expect(find.byKey(QuickActionFab.buttonKey), findsOneWidget);
    expect(find.text('Pemasukan'), findsNothing);
    expect(find.text('Pengeluaran'), findsNothing);
  });

  testWidgets('mengetuk tombol utama memunculkan kedua pilihan', (
    tester,
  ) async {
    await pumpFab(tester);

    await tester.tap(find.byKey(QuickActionFab.buttonKey));
    await tester.pumpAndSettle();

    expect(find.text('Pemasukan'), findsOneWidget);
    expect(find.text('Pengeluaran'), findsOneWidget);
    expect(find.byKey(QuickActionFab.incomeOptionKey), findsOneWidget);
    expect(find.byKey(QuickActionFab.expenseOptionKey), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('memilih Pemasukan meneruskan true dan menutup pop-up', (
    tester,
  ) async {
    final selections = await pumpFab(tester);

    await tester.tap(find.byKey(QuickActionFab.buttonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(QuickActionFab.incomeOptionKey));
    await tester.pumpAndSettle();

    expect(selections, [true]);
    expect(find.text('Pemasukan'), findsNothing);
  });

  testWidgets('memilih Pengeluaran meneruskan false dan menutup pop-up', (
    tester,
  ) async {
    final selections = await pumpFab(tester);

    await tester.tap(find.byKey(QuickActionFab.buttonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(QuickActionFab.expenseOptionKey));
    await tester.pumpAndSettle();

    expect(selections, [false]);
    expect(find.text('Pengeluaran'), findsNothing);
  });

  testWidgets('mengetuk tombol utama dua kali hanya membuka lalu menutup', (
    tester,
  ) async {
    final selections = await pumpFab(tester);

    await tester.tap(find.byKey(QuickActionFab.buttonKey));
    await tester.pumpAndSettle();
    expect(find.text('Pemasukan'), findsOneWidget);

    await tester.tap(find.byKey(QuickActionFab.buttonKey));
    await tester.pumpAndSettle();

    // Menutup pop-up tidak dihitung sebagai pemilihan transaksi.
    expect(selections, isEmpty);
    expect(find.text('Pemasukan'), findsNothing);
  });
}
