import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finmind/common/widgets/cards/financial_recommendation_card.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/data/models/dashboard_summary.dart';
import 'package:finmind/presentation/helpers/dashboard_recommendation.dart';

void main() {
  DashboardSummary summary([Map<String, dynamic> overrides = const {}]) =>
      DashboardSummary.fromJson({
        'target_month': '2026-12',
        'total_income': 2000000,
        'income_source': 'transaksi',
        'current_expense': 868000,
        ...overrides,
      });

  test('narasi mengikuti realisasi, tidak memakai proyeksi atau saldo lintas bulan', () {
    final result = DashboardRecommendation.fromSummary(
      summary({
        'ml_predicted_expense': 9999999,
        'category_breakdown': [
          {'kategori': 'Kos & Utilitas', 'actual_expense': 500000},
        ],
      }),
    );
    expect(result.description, contains('Rp 1.132.000'));
    expect(result.description, contains('Rp 868.000'));
    expect(result.description, isNot(contains('9.999.999')));
    expect(result.advice, contains('Kos & Utilitas'));
    expect(result.description, isNot(contains('cukup sampai')));
  });

  test('pemasukan estimasi tidak disebut sebagai dana nyata', () {
    final result = DashboardRecommendation.fromSummary(
      summary({'income_source': 'anggaran'}),
    );
    expect(result.title, 'Lengkapi catatan pemasukanmu');
    expect(result.description, isNot(contains('Rp 1.132.000')));
  });

  test(
    'pengeluaran melewati anggaran dan pemasukan mendapat saran yang sesuai',
    () {
      final overBudget = DashboardRecommendation.fromSummary(
        summary({'monthly_budget': 500000}),
      );
      expect(overBudget.title, 'Pengeluaran melewati anggaran');
      expect(overBudget.description, contains('Rp 368.000'));
      final overIncome = DashboardRecommendation.fromSummary(
        summary({'total_income': 800000}),
      );
      expect(overIncome.description, contains('melebihi pemasukan'));
    },
  );

  test('periode kosong tidak mengarang pengeluaran', () {
    final result = DashboardRecommendation.fromSummary(
      summary({'current_expense': 0}),
    );
    expect(result.description, contains('Belum ada pengeluaran'));
  });

  Map<String, dynamic> forecast({String basis = '2026-12-12', int days = 7}) =>
      {
        'prediction_state': 'fresh',
        'model_status': 'OK',
        'prediction_as_of': basis,
        'prediction_horizon_days': days,
        'projected_7d_expense': 350000,
        'monthly_budget': 1600000,
        'real_remaining_budget': 732000,
      };

  test('rencana memakai tanggal acuan, total dan horizon prediksi server', () {
    final result = DashboardRecommendation.fromSummary(
      summary(forecast()),
      now: DateTime(2026, 12, 12),
    );
    expect(result.spendingPlan, contains('13 Des 2026 sampai 19 Des 2026'));
    expect(result.spendingPlan, contains('Rp 350.000'));
    expect(result.spendingPlan, contains('Rp 50.000 per hari'));
    expect(result.spendingPlan, contains('Rp 732.000'));
    expect(result.spendingPlan, contains('bukan batas belanja'));
  });

  test('peringatan saat perkiraan melampaui sisa anggaran', () {
    final result = DashboardRecommendation.fromSummary(
      summary({...forecast(), 'real_remaining_budget': 200000}),
      now: DateTime(2026, 12, 12),
    );
    expect(result.spendingPlan, contains('melebihi sisa anggaran Rp 200.000'));
    expect(result.spendingPlan, contains('sebesar Rp 150.000'));
  });

  test('rentang mengikuti horizon server dan pergantian tahun', () {
    final result = DashboardRecommendation.fromSummary(
      summary(forecast(basis: '2026-12-29', days: 5)),
      now: DateTime(2026, 12, 29),
    );
    expect(
      result.spendingPlan,
      contains('30 Des 2026 sampai 3 Jan 2027 (5 hari)'),
    );
    expect(result.spendingPlan, contains('Rp 70.000 per hari'));
    expect(result.spendingPlan, isNot(contains('Sisa anggaran bulan ini')));
  });

  test('tanggal dan nominal tidak dikarang saat data prediksi tidak siap', () {
    for (final overrides in <Map<String, dynamic>>[
      {'prediction_state': 'stale'},
      {'prediction_state': 'never'},
      {'model_status': 'ML_UNAVAILABLE'},
      {'amounts_consistent': false},
      {'prediction_as_of': null},
      {'prediction_as_of': '2026-02-30'},
      {'prediction_as_of': '2026-11-12'},
      {'prediction_horizon_days': 0},
      {'projected_7d_expense': null},
    ]) {
      final result = DashboardRecommendation.fromSummary(
        summary({...forecast(), ...overrides}),
        now: DateTime(2026, 12, 12),
      );
      expect(result.spendingPlan, isNot(contains('Rp')));
      expect(result.spendingPlan, isNot(contains('13 Des 2026')));
    }
  });

  test('prediksi yang rentang waktunya lewat meminta pembaruan', () {
    final result = DashboardRecommendation.fromSummary(
      summary(forecast()),
      now: DateTime(2026, 12, 20),
    );
    expect(result.spendingPlan, contains('sudah lewat'));
    expect(result.spendingPlan, isNot(contains('Rp')));
  });

  testWidgets(
    'kartu terbaca pada layar kecil dengan teks besar dan kedua akses dapat diklik',
    (tester) async {
      tester.view.physicalSize = const Size(320, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var taps = 0;
      final today = DateTime.now();
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: Scaffold(
              body: SingleChildScrollView(
                child: FinancialRecommendationCard(
                  summary: summary({
                    ...forecast(basis: DatePeriod.toApiDate(today)),
                    'target_month': DatePeriod.toApiMonth(today),
                  }),
                  onTap: () => taps++,
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(
        find.text(
          DatePeriod.monthLabel(DatePeriod.toApiMonth(today), long: true),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('recommendation-spending-plan')),
        findsOneWidget,
      );
      await tester.tap(find.text('Utamakan kebutuhan harianmu'));
      await tester.ensureVisible(find.text('Selengkapnya'));
      await tester.tap(find.text('Selengkapnya'));
      expect(taps, 2);
    },
  );
}
