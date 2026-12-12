import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/spending_pattern.dart';
import 'package:finmind/data/repositories/spending_pattern_repository.dart';
import 'package:finmind/presentation/bloc/spending_pattern/spending_pattern_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';
import 'package:finmind/presentation/choses_mode/pages/pola_konsumsi_page.dart';

Map<String, dynamic> fixture(String month, {bool empty = false}) => {
  'target_month': month,
  'method': 'rule_based_descriptive_statistics',
  'summary': {
    'total_expense': empty ? 0 : 100000,
    'transaction_count': empty ? 0 : 4,
    'avg_per_transaction': empty ? 0 : 25000,
  },
  'sample_size_sufficient': false,
  'has_any_transaction': !empty,
  'top_category': empty ? null : {'kategori': 'Makanan & Minuman'},
  'amount_buckets': [
    for (final key in ['mikro', 'menengah', 'besar'])
      {
        'key': key,
        'label': 'Kelompok $key',
        'min_nominal': key == 'mikro' ? 0 : 25000,
        'max_nominal': key == 'besar' ? null : 100000,
        'count': empty ? 0 : 1,
        'total': empty ? 0 : 25000,
        'share_percent': empty ? 0 : 25,
        'total_share_percent': empty ? 0 : 40,
        'avg_nominal': empty ? 0 : 25000,
        'frequency_per_week': empty ? 0 : 1.5,
        'sample_kategori': ['Makanan & Minuman'],
      },
  ],
  'per_weekday': [
    for (final day in ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'])
      {'label': day, 'total': empty ? 0 : 10000, 'count': empty ? 0 : 1},
  ],
  'momentum': {
    'previous_month': '2026-10',
    'previous_total': 80000,
    'change_percent': empty ? null : 25,
    'comparison_label': 'Tanggal yang setara',
  },
  'indicators': empty
      ? []
      : [
          {
            'code': 'TOP_CATEGORY',
            'severity': 'info',
            'title': 'Kategori terbesar',
            'description': 'Data dari transaksi aktual.',
          },
        ],
  'outliers': [],
  'outliers_note': 'Data belum cukup untuk IQR.',
};

class FakeSpendingRepository extends SpendingPatternRepository {
  FakeSpendingRepository() : super(apiClient: ApiClient());
  final calls = <String>[];
  Future<SpendingPattern> Function(String)? respond;
  @override
  Future<SpendingPattern> fetch(String month) {
    calls.add(month);
    return respond?.call(month) ??
        Future.value(SpendingPattern.fromJson(fixture(month)));
  }
}

void main() {
  test('counts and monetary shares retain distinct units', () {
    final data = SpendingPattern.fromJson(fixture('2026-11'));
    expect(data.total, 100000);
    expect(data.buckets.first.countShare, 25);
    expect(data.buckets.first.amountShare, 40);
    expect(
      () => SpendingPattern.fromJson({...fixture('2026-11'), 'summary': {}}),
      throwsA(isA<TypeError>()),
    );
  });

  test('same month coalesces; latest month wins and closed requests cannot publish', () async {
    final repo = FakeSpendingRepository();
    final first = Completer<SpendingPattern>();
    repo.respond = (month) => month == '2026-10'
        ? first.future
        : Future.value(SpendingPattern.fromJson(fixture(month)));
    final cubit = SpendingPatternCubit(repository: repo);
    final old = cubit.load('2026-10');
    await cubit.load('2026-10');
    await cubit.load('2026-11');
    first.complete(SpendingPattern.fromJson(fixture('2026-10')));
    await old;
    expect(repo.calls, ['2026-10', '2026-11']);
    expect(cubit.state.data!.month, '2026-11');
    final delayed = Completer<SpendingPattern>();
    repo.respond = (_) => delayed.future;
    final pending = cubit.load('2026-12');
    await cubit.close();
    delayed.complete(SpendingPattern.fromJson(fixture('2026-12')));
    await pending;
  });

  test('transaction changes invalidate current analytics', () async {
    final repo = FakeSpendingRepository();
    final changes = TransactionChangeNotifier();
    final cubit = SpendingPatternCubit(repository: repo, changes: changes);
    await cubit.load('2026-11');
    changes.notify(
      const TransactionChange(kind: TransactionChangeKind.updated),
    );
    await Future<void>.delayed(Duration.zero);
    expect(repo.calls, ['2026-11', '2026-11']);
    await cubit.close();
    await changes.dispose();
  });

  testWidgets(
    'actual statistics fit a narrow screen and period selection works',
    (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = FakeSpendingRepository();
      final cubit = SpendingPatternCubit(repository: repo);
      addTearDown(cubit.close);
      await tester.pumpWidget(
        BlocProvider.value(
          value: cubit,
          child: const MaterialApp(home: PolaKonsumsiPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Total pengeluaran'), findsOneWidget);
      expect(find.text('Data masih terbatas'), findsOneWidget);
      expect(find.textContaining('K-Means'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('spending-month-picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jan'));
      await tester.pumpAndSettle();
      expect(repo.calls.last, '${DateTime.now().year}-01');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('empty, error, retry and loading states are honest', (
    tester,
  ) async {
    final repo = FakeSpendingRepository();
    final pending = Completer<SpendingPattern>();
    repo.respond = (_) => pending.future;
    final cubit = SpendingPatternCubit(repository: repo);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: const MaterialApp(home: PolaKonsumsiPage()),
      ),
    );
    await tester.pump();
    expect(find.text('Memuat pola pengeluaran'), findsOneWidget);
    pending.completeError(const ApiException('Jaringan terputus'));
    await tester.pumpAndSettle();
    expect(find.text('Coba Lagi'), findsOneWidget);
    repo.respond = (month) async =>
        SpendingPattern.fromJson(fixture(month, empty: true));
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Catat pengeluaran'), findsOneWidget);
    expect(find.textContaining('Belum ada pengeluaran'), findsOneWidget);
    expect(repo.calls.last, DatePeriod.currentApiMonth());
  });
}
