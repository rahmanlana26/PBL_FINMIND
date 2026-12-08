import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/dashboard_summary.dart';
import 'package:finmind/data/models/ml_prediction.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/presentation/helpers/dashboard_view.dart';

/// Tes pemetaan `DashboardSummary` → nilai tampilan.
///
/// Helper ini adalah satu-satunya tempat kontrak backend diterjemahkan ke
/// label UI, sehingga setiap field penting diuji langsung di sini.
void main() {
  DashboardSummary build({
    String targetMonth = '2024-10',
    double totalIncome = 3800000,
    double currentExpense = 1350000,
    double netCashflow = 2450000,
    double monthlyBudget = 2000000,
    double realRemainingBudget = 650000,
    double projectedEndBalance = 2300000,
    IncomeSource incomeSource = IncomeSource.transaksi,
    RiskStatus riskStatus = RiskStatus.safe,
    ModelStatus modelStatus = ModelStatus.ok,
    PredictionState predictionState = PredictionState.fresh,
    String? usageWarning,
    double? projected7dExpense = 310000,
    List<CategoryPredictionItem> categoryBreakdown = const [],
    List<DailyTrendPoint> dailyTrend = const [],
    List<Transaction> recentTransactions = const [],
  }) => DashboardSummary(
    targetMonth: targetMonth,
    totalIncome: totalIncome,
    incomeSource: incomeSource,
    currentExpense: currentExpense,
    netCashflow: netCashflow,
    monthlyBudget: monthlyBudget,
    realRemainingBudget: realRemainingBudget,
    mlPredictedExpense: 1500000,
    projected7dExpense: projected7dExpense,
    projectedEndBalance: projectedEndBalance,
    actualUtilizationPct: monthlyBudget <= 0
        ? 0
        : (currentExpense / monthlyBudget) * 100,
    projectedUtilizationPct: 75,
    riskStatus: riskStatus,
    mlMode: 'model',
    predictionState: predictionState,
    realRiskStatus: riskStatus,
    modelStatus: modelStatus,
    usageWarning: usageWarning,
    categoryBreakdown: categoryBreakdown,
    dailyTrend: dailyTrend,
    recentTransactions: recentTransactions,
  );

  group('Periode', () {
    test('label periode memakai target_month', () {
      expect(DashboardView.periodeLabel(build()), 'Oktober 2024');
      expect(
        DashboardView.periodeLabel(build(targetMonth: '2024-01')),
        'Januari 2024',
      );
    });

    test('periode tidak valid jatuh ke label netral', () {
      expect(
        DashboardView.periodeLabel(build(targetMonth: '')),
        'Periode berjalan',
      );
      expect(DashboardView.periodeLabel(null), 'Periode berjalan');
    });
  });

  group('Ringkasan keuangan', () {
    test('setiap angka dibaca dari field yang tepat', () {
      final summary = build();
      expect(DashboardView.totalIncome(summary), 3800000);
      expect(DashboardView.currentExpense(summary), 1350000);
      expect(DashboardView.netCashflow(summary), 2450000);
      expect(DashboardView.monthlyBudget(summary), 2000000);
      expect(DashboardView.realRemainingBudget(summary), 650000);
      expect(DashboardView.projectedEndBalance(summary), 2300000);
    });

    test('sisa anggaran nyata berbeda dari proyeksi saldo akhir', () {
      final summary = build(
        realRemainingBudget: 650000,
        projectedEndBalance: 2300000,
      );
      expect(
        DashboardView.realRemainingBudget(summary),
        isNot(DashboardView.projectedEndBalance(summary)),
      );
    });

    test('ringkasan null menghasilkan nol tanpa melempar', () {
      expect(DashboardView.totalIncome(null), 0);
      expect(DashboardView.currentExpense(null), 0);
      expect(DashboardView.netCashflow(null), 0);
      expect(DashboardView.hasNoBudget(null), isTrue);
    });

    test('pemakaian anggaran dibatasi 0–100', () {
      expect(DashboardView.utilizationPercent(build()), 67.5);
      expect(
        DashboardView.utilizationPercent(
          build(monthlyBudget: 1000, currentExpense: 5000),
        ),
        100,
      );
    });

    test('sumber pemasukan estimasi ditandai', () {
      expect(DashboardView.incomeIsEstimated(build()), isFalse);
      expect(
        DashboardView.incomeIsEstimated(
          build(incomeSource: IncomeSource.anggaran),
        ),
        isTrue,
      );
      expect(
        DashboardView.incomeSourceLabel(
          build(incomeSource: IncomeSource.anggaran),
        ),
        'Estimasi dari anggaran',
      );
    });
  });

  group('Status risiko', () {
    test('mengutamakan real_risk_status yang segar', () {
      final summary = DashboardSummary(
        targetMonth: '2024-10',
        totalIncome: 1000,
        currentExpense: 900,
        netCashflow: 100,
        monthlyBudget: 1000,
        realRemainingBudget: 100,
        mlPredictedExpense: 0,
        projectedEndBalance: 100,
        actualUtilizationPct: 90,
        projectedUtilizationPct: 90,
        riskStatus: RiskStatus.safe,
        realRiskStatus: RiskStatus.overbudget,
        mlMode: 'm',
      );

      expect(DashboardView.riskStatus(summary), RiskStatus.overbudget);
      expect(DashboardView.riskLabel(summary), 'Melebihi Anggaran');
      expect(DashboardView.riskNeedsAttention(summary), isTrue);
    });

    test('jatuh ke risk_status bila real_risk_status null', () {
      final summary = DashboardSummary(
        targetMonth: '2024-10',
        totalIncome: 1000,
        currentExpense: 900,
        netCashflow: 100,
        monthlyBudget: 1000,
        realRemainingBudget: 100,
        mlPredictedExpense: 0,
        projectedEndBalance: 100,
        actualUtilizationPct: 90,
        projectedUtilizationPct: 90,
        riskStatus: RiskStatus.warning,
        mlMode: 'm',
      );

      expect(DashboardView.riskStatus(summary), RiskStatus.warning);
    });

    test('deskripsi risiko menyebut anggaran belum ada', () {
      final summary = build(monthlyBudget: 0, realRemainingBudget: 0);
      expect(
        DashboardView.riskDescription(summary),
        contains('Belum ada anggaran'),
      );
    });
  });

  group('Ketersediaan prediksi', () {
    test('proyeksi hanya sah bila model OK', () {
      expect(DashboardView.projectionAvailable(build()), isTrue);
      expect(
        DashboardView.projectionAvailable(
          build(modelStatus: ModelStatus.unavailable),
        ),
        isFalse,
      );
    });

    test('proyeksi 7 hari disembunyikan saat model tidak tersedia', () {
      expect(DashboardView.projected7dExpense(build()), 310000);
      expect(
        DashboardView.projected7dExpense(
          build(modelStatus: ModelStatus.insufficientHistory),
        ),
        isNull,
      );
    });

    test('proyeksi akhir bulan tidak sah saat snapshot stale', () {
      expect(
        DashboardView.canShowEndBalancePrediction(
          build(predictionState: PredictionState.stale),
        ),
        isFalse,
      );
      expect(
        DashboardView.canShowEndBalancePrediction(
          build(predictionState: PredictionState.fresh),
        ),
        isTrue,
      );
    });

    test('penanda stale dan peringatan model terbaca', () {
      expect(DashboardView.isStale(build()), isFalse);
      expect(
        DashboardView.isStale(build(predictionState: PredictionState.stale)),
        isTrue,
      );
      expect(
        DashboardView.hasUsageWarning(build(usageWarning: 'awas')),
        isTrue,
      );
      expect(DashboardView.usageWarning(build()), isNull);
    });

    test('pesan model kosong hanya saat model tersedia', () {
      expect(DashboardView.modelStatusMessage(build()), isEmpty);
      expect(
        DashboardView.modelStatusMessage(
          build(modelStatus: ModelStatus.disabled),
        ),
        isNotEmpty,
      );
    });
  });

  group('Grafik tren harian', () {
    List<DailyTrendPoint> trend(int days) => [
      for (var day = 1; day <= days; day++)
        DailyTrendPoint(
          day: day,
          date: '2024-10-${day.toString().padLeft(2, '0')}',
          dailyExpense: 50000,
          cumulativeActual: 50000.0 * day,
          cumulativeProjected: 55000.0 * day,
        ),
    ];

    test('memetakan daily_trend apa adanya', () {
      final points = DashboardView.trendPoints(build(dailyTrend: trend(3)));

      expect(points, hasLength(3));
      expect(points.first.label, '1');
      expect(points.first.actual, 50000);
      expect(points.first.projected, 55000);
      expect(points.last.day, 3);
    });

    test('deret kosong tidak dianggap punya tren', () {
      expect(DashboardView.hasTrend(build(dailyTrend: const [])), isFalse);
      expect(DashboardView.hasTrend(build(dailyTrend: trend(1))), isFalse);
      expect(DashboardView.hasTrend(build(dailyTrend: trend(2))), isTrue);
    });

    test('subjudul memakai hari terakhir dari backend', () {
      expect(
        DashboardView.trendSubtitle(build(dailyTrend: trend(5))),
        'Kumulatif harian 1–5 • Oktober 2024',
      );
    });
  });

  group('Rincian kategori', () {
    CategoryPredictionItem item(
      String nama,
      double actual, {
      double share = 0,
      double predicted = 0,
    }) => CategoryPredictionItem(
      kategori: nama,
      actualExpense: actual,
      predictedExpense: predicted,
      sharePercent: share,
    );

    test('hanya kategori dengan realisasi > 0 yang ditampilkan', () {
      final summary = build(
        categoryBreakdown: [
          item('Makanan', 750000, share: 60),
          item('Nol', 0),
          item('Transportasi', 250000, share: 20),
        ],
      );

      final items = DashboardView.categoryBreakdown(summary);
      expect(items.map((i) => i.kategori), ['Makanan', 'Transportasi']);
      expect(DashboardView.hasCategoryBreakdown(summary), isTrue);
    });

    test('total dan porsi kategori dihitung dari realisasi', () {
      final summary = build(
        categoryBreakdown: [
          item('Makanan', 750000),
          item('Transportasi', 250000),
        ],
      );
      final items = DashboardView.categoryBreakdown(summary);

      expect(DashboardView.categoryTotal(summary), 1000000);
      expect(DashboardView.categoryShare(summary, items.first), 75);
      expect(DashboardView.categoryShare(summary, items.last), 25);
    });

    test('share_percent dari backend dipakai bila tersedia', () {
      final summary = build(
        categoryBreakdown: [item('Makanan', 750000, share: 42)],
      );
      final items = DashboardView.categoryBreakdown(summary);

      expect(DashboardView.categoryShare(summary, items.first), 42);
    });

    test('daftar kosong tidak dianggap punya rincian', () {
      final summary = build(categoryBreakdown: const []);
      expect(DashboardView.hasCategoryBreakdown(summary), isFalse);
      expect(DashboardView.categoryTotal(summary), 0);
    });
  });

  group('Transaksi terbaru', () {
    Transaction trx(int id) => Transaction(
      id: id,
      userId: 1,
      kategori: 'Makanan',
      nominal: 10000,
      tanggal: DateTime(2024, 10, 29),
      jenis: TransactionType.expense,
    );

    test('mengembalikan recent_transactions apa adanya', () {
      final summary = build(recentTransactions: [trx(1), trx(2)]);
      expect(DashboardView.recentTransactions(summary), hasLength(2));
      expect(DashboardView.hasRecentTransactions(summary), isTrue);
    });

    test('daftar kosong tidak dianggap punya transaksi', () {
      expect(
        DashboardView.hasRecentTransactions(
          build(recentTransactions: const []),
        ),
        isFalse,
      );
    });
  });

  group('Keadaan kosong', () {
    test('periode tanpa angka dianggap kosong', () {
      final summary = build(
        totalIncome: 0,
        currentExpense: 0,
        netCashflow: 0,
        monthlyBudget: 0,
        realRemainingBudget: 0,
        projectedEndBalance: 0,
      );

      expect(DashboardView.isEmptyPeriod(summary), isTrue);
    });

    test('periode dengan transaksi tidak dianggap kosong', () {
      final summary = build(
        totalIncome: 0,
        currentExpense: 0,
        recentTransactions: [
          Transaction(
            id: 1,
            userId: 1,
            kategori: 'Makanan',
            nominal: 10000,
            tanggal: DateTime(2024, 10, 29),
            jenis: TransactionType.expense,
          ),
        ],
      );

      expect(DashboardView.isEmptyPeriod(summary), isFalse);
    });

    test('ringkasan null dianggap kosong', () {
      expect(DashboardView.isEmptyPeriod(null), isTrue);
    });
  });
}
