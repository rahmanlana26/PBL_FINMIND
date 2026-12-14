import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finmind/data/repositories/auth_repository.dart';
import 'package:finmind/presentation/choses_mode/pages/register_page.dart';

import 'support/fake_api.dart';

void main() {
  Future<void> open(WidgetTester tester, FakeResponseAdapter adapter) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      RepositoryProvider(
        create: (_) =>
            AuthRepository(apiClient: buildTestApiClient(adapter: adapter)),
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  final email = await Navigator.push<String>(
                    context,
                    MaterialPageRoute(builder: (_) => const RegisterPage()),
                  );
                  if (context.mounted && email != null) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(email)));
                  }
                },
                child: const Text('Buka daftar'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka daftar'));
    await tester.pumpAndSettle();
  }

  Future<void> fill(
    WidgetTester tester, {
    String confirmation = 'SandiBudi123',
  }) async {
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Budi Santoso');
    await tester.enterText(fields.at(2), 'Budi@example.com');
    await tester.enterText(fields.at(3), 'SandiBudi123');
    await tester.enterText(fields.at(4), confirmation);
    await tester.ensureVisible(find.byKey(RegisterPage.submitButtonKey));
    await tester.tap(find.byKey(RegisterPage.submitButtonKey));
    await tester.pumpAndSettle();
  }

  testWidgets('konfirmasi tidak cocok menahan pengiriman akun', (tester) async {
    final adapter = FakeResponseAdapter.ok({});
    await open(tester, adapter);
    await fill(tester, confirmation: 'berbeda');
    expect(find.text('Konfirmasi kata sandi tidak sama.'), findsOneWidget);
    expect(adapter.callCount, 0);
  });

  testWidgets('akun berhasil disimpan kembali ke login dengan email', (
    tester,
  ) async {
    final adapter = FakeResponseAdapter(201, {
      'id': 2,
      'email': 'budi@example.com',
      'nama': 'Budi Santoso',
      'role': 'mahasiswa',
    });
    await open(tester, adapter);
    await fill(tester);
    expect(adapter.callCount, 1);
    expect(find.byType(RegisterPage), findsNothing);
    expect(find.text('budi@example.com'), findsOneWidget);
  });

  testWidgets('duplikat tetap di formulir dan menampilkan pesan server', (
    tester,
  ) async {
    final adapter = FakeResponseAdapter.error(409, 'Email sudah terdaftar.');
    await open(tester, adapter);
    await fill(tester);
    expect(find.text('Email sudah terdaftar.'), findsOneWidget);
    expect(find.byType(RegisterPage), findsOneWidget);
  });
}
