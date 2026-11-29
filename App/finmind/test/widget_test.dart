// Smoke test untuk memastikan DashboardPage dapat di-render tanpa crash.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finmind/presentation/choses_mode/pages/dashboard_page.dart';

void main() {
  testWidgets('DashboardPage smoke test - renders without crash',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: DashboardPage()));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
