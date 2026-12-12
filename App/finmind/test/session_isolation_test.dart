import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finmind/core/di/app_dependencies.dart';
import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/presentation/bloc/auth/auth_cubit.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:finmind/presentation/bloc/spending_pattern/spending_pattern_cubit.dart';

import 'support/fake_api.dart';

class DelayedAdapter implements HttpClientAdapter {
  final started = Completer<void>();
  final response = Completer<ResponseBody>();
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) {
    started.complete();
    return response.future;
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('an old 401 response cannot clear a newer account token', () async {
    final adapter = DelayedAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    final storage = FakeTokenStorage(token: 'old-token');
    var expired = 0;
    final api = ApiClient(
      dio: dio,
      tokenStorage: storage,
      onUnauthorized: () => expired++,
    );
    final pending = api.get('/private');
    await adapter.started.future;
    api.invalidateSession();
    await storage.saveToken(accessToken: 'new-token');
    adapter.response.complete(
      ResponseBody.fromString(
        jsonEncode({'detail': 'old session'}),
        401,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );
    await expectLater(pending, throwsA(isA<ApiException>()));
    expect(storage.token, 'new-token');
    expect(expired, 0);
  });

  test(
    'a failed unauthenticated login does not clear an existing token',
    () async {
      final storage = FakeTokenStorage(token: 'existing-token');
      var expired = 0;
      final api = buildTestApiClient(
        adapter: FakeResponseAdapter.error(401, 'Login ditolak'),
        tokenStorage: storage,
        onUnauthorized: () => expired++,
      );
      await expectLater(
        api.post('/api/auth/login', authenticated: false),
        throwsA(isA<ApiException>()),
      );
      expect(storage.token, 'existing-token');
      expect(expired, 0);
    },
  );

  testWidgets('account changes dispose financial state and old navigation', (
    tester,
  ) async {
    final api = buildTestApiClient(
      adapter: FakeResponseAdapter.ok({
        'access_token': 'account-token',
        'token_type': 'bearer',
        'redirect_url': '/mahasiswa/dashboard',
        'user': {
          'id': 7,
          'email': 'user@finmind.test',
          'nama': 'User',
          'role': 'mahasiswa',
        },
      }),
    );
    await tester.pumpWidget(
      AppDependencies(
        apiClient: api,
        child: const MaterialApp(home: Scaffold(body: Text('session-probe'))),
      ),
    );
    var context = tester.element(find.text('session-probe'));
    final auth = context.read<AuthCubit>();
    final oldDashboard = context.read<DashboardCubit>();
    final oldSpending = context.read<SpendingPatternCubit>();
    await tester.runAsync(
      () => auth.login(email: 'user@finmind.test', password: 'test-only'),
    );
    expect(
      auth.state.isAuthenticated,
      isTrue,
      reason: auth.state.error?.message,
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
    expect(oldDashboard.isClosed, isTrue);
    expect(oldSpending.isClosed, isTrue);
    context = tester.element(find.text('session-probe'));
    final accountDashboard = context.read<DashboardCubit>();
    expect(accountDashboard, isNot(same(oldDashboard)));
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('old-account-route')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('old-account-route'), findsOneWidget);
    auth.handleSessionExpired();
    await tester.pumpAndSettle();
    expect(find.text('old-account-route'), findsNothing);
    expect(find.text('session-probe'), findsOneWidget);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    expect(accountDashboard.isClosed, isTrue);
  });
}
