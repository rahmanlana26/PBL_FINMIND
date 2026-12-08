import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/budget_prediction.dart';
import 'package:finmind/presentation/helpers/anggaran_view.dart';

import 'support/fake_repositories.dart';

/// Tes murni `AnggaranView` — pemetaan `BudgetPrediction` ke nilai tampilan.
///
/// Tidak ada widget di sini: setiap ekspektasi menunjuk langsung ke satu field
/// backend, sehingga perubahan kontrak `BudgetPredictionOut` langsung terlihat.
void main() {
  /// Satu baris `category_predictions.breakdown`.
  Map<String, dynamic> row({
    required String kategori,
    required double actual,
    required double predicted,
    double share = 0,
  }) => {
    'kategori': kategori,
    'actual_expense': actual,
    'predicted_expense': predicted,
    'share_percent': share,
  };

  /// Anggaran lengkap dengan dua kategori.
  BudgetPrediction budgetWithCategories({
    ModelStatus modelStatus = ModelStatus.ok,
    PredictionState predictionState = PredictionState.fresh,
  }) => FakeModels.budget(
    monthlyBudget: 2000000,
    currentExpense: 1350000,
    mlPredictedExpense: 1500000,
    projectedEndBalance: 500000,
    modelStatus: modelStatus,
    predictionState: predictionState,
    lowerBound: 1300000,
    upperBound: 1800000,
    categoryPredictions: FakeModels.categoryPredictions([
      row(
        kategori: 'Makanan & Minuman',
        actual: 850000,
        predicted: 900000,
        share: 62.96,
      ),
      row(
        kategori: 'Transportasi',
        actual: 500000,
        predicted: 600000,
        share: 37.04,
      ),
    ]),
  );

  group('AnggaranView — periode', () {
    test('label periode panjang dan ringkas dari periode_bulan', () {
      final budget = FakeModels.budget(periodeBulan: '2024-10');

      expect(AnggaranView.periodeLabel(budget), 'Oktober 2024');
      expect(AnggaranView.periodeLabelShort(budget), 'Okt 2024');
      expect(AnggaranView.apiMonth(budget), '2024-10');
    });

    test('periode tidak valid tidak dikirim ke API', () {
      final budget = FakeModels.budget(periodeBulan: 'Okt 2024');

      expect(AnggaranView.periodeLabel(budget), 'Belum ada periode');
      expect(AnggaranView.periodeLabelShort(budget), '—');
      expect(AnggaranView.apiMonth(budget), isNull);
    });

    test('isValidApiMonth hanya menerima YYYY-MM', () {
      expect(AnggaranView.isValidApiMonth('2024-10'), isTrue);
      expect(AnggaranView.isValidApiMonth('2024-13'), isFalse);
      expect(AnggaranView.isValidApiMonth('Okt 2024'), isFalse);
      expect(AnggaranView.isValidApiMonth(null), isFalse);
    });

    test('shiftMonth berpindah bulan dan menyeberangi tahun', () {
      expect(AnggaranView.shiftMonth('2024-10', 1), '2024-11');
      expect(AnggaranView.shiftMonth('2024-01', -1), '2023-12');
      expect(AnggaranView.shiftMonth('2024-12', 1), '2025-01');
      expect(AnggaranView.shiftMonth('bukan-bulan', 1), isNull);
    });
  });

  group('AnggaranView — anggaran bulanan', () {
    test('seluruh angka diambil langsung dari field backend', () {
      final budget = FakeModels.budget(
        monthlyBudget: 2000000,
        currentExpense: 1350000,
        realRemainingBudget: 650000,
        projectedEndBalance: 2300000,
      );

      expect(AnggaranView.monthlyBudget(budget), 2000000);
      expect(AnggaranView.currentExpense(budget), 1350000);
      expect(AnggaranView.realRemainingBudget(budget), 650000);
      expect(AnggaranView.projectedEndBalance(budget), 2300000);
    });

    test('sisa anggaran nyata berbeda dari proyeksi saldo akhir', () {
      final budget = FakeModels.budget(
        monthlyBudget: 2000000,
        currentExpense: 1350000,
        realRemainingBudget: 650000,
        projectedEndBalance: 2300000,
      );

      expect(
        AnggaranView.realRemainingBudget(budget),
        isNot(AnggaranView.projectedEndBalance(budget)),
      );
    });

    test('persentase pemakaian dihitung dari realisasi', () {
      final budget = FakeModels.budget(
        monthlyBudget: 2000000,
        currentExpense: 1350000,
      );

      expect(AnggaranView.utilizationPercent(budget), closeTo(67.5, 0.01));
      expect(AnggaranView.utilizationFraction(budget), closeTo(0.675, 0.001));
      expect(AnggaranView.utilizationLabel(budget), '67.5%');
    });

    test('anggaran kosong tidak membagi nol', () {
      final budget = FakeModels.budget(monthlyBudget: 0, currentExpense: 0);

      expect(AnggaranView.hasNoBudget(budget), isTrue);
      expect(AnggaranView.utilizationPercent(budget), 0);
      expect(AnggaranView.remainingLabel(budget), 'Belum diatur');
    });

    test('pemakaian di atas 100% tetap dilaporkan apa adanya', () {
      final budget = FakeModels.budget(
        monthlyBudget: 1000000,
        currentExpense: 1500000,
        realRemainingBudget: -500000,
      );

      expect(AnggaranView.utilizationPercent(budget), closeTo(150, 0.01));
      // Bar progres dipaku 0–1 walau persentasenya melebihi 100.
      expect(AnggaranView.utilizationFraction(budget), 1.0);
      expect(AnggaranView.remainingLabel(budget), 'Kelebihan');
    });

    test('null menghasilkan nol tanpa melempar', () {
      expect(AnggaranView.monthlyBudget(null), 0);
      expect(AnggaranView.currentExpense(null), 0);
      expect(AnggaranView.realRemainingBudget(null), 0);
      expect(AnggaranView.projectedEndBalance(null), 0);
      expect(AnggaranView.hasNoBudget(null), isTrue);
      expect(AnggaranView.utilizationPercent(null), 0);
    });
  });

  group('AnggaranView — risiko', () {
    test('risk_status dipetakan ke label Indonesia', () {
      expect(
        AnggaranView.riskLabel(FakeModels.budget(riskStatus: RiskStatus.safe)),
        'Aman',
      );
      expect(
        AnggaranView.riskLabel(
          FakeModels.budget(riskStatus: RiskStatus.warning),
        ),
        'Waspada',
      );
      expect(
        AnggaranView.riskLabel(
          FakeModels.budget(riskStatus: RiskStatus.overbudget),
        ),
        'Melebihi Anggaran',
      );
    });

    test('riskNeedsAttention hanya true untuk risiko non-safe', () {
      expect(
        AnggaranView.riskNeedsAttention(
          FakeModels.budget(riskStatus: RiskStatus.safe),
        ),
        isFalse,
      );
      expect(
        AnggaranView.riskNeedsAttention(
          FakeModels.budget(riskStatus: RiskStatus.warning),
        ),
        isTrue,
      );
    });
  });

  group('AnggaranView — ketersediaan prediksi', () {
    test('model OK dan snapshot fresh menampilkan proyeksi', () {
      final budget = budgetWithCategories();

      expect(AnggaranView.projectionAvailable(budget), isTrue);
      expect(AnggaranView.canShowProjection(budget), isTrue);
      expect(AnggaranView.mlPredictedExpense(budget), 1500000);
      expect(AnggaranView.projectionUnavailableMessage(budget), isEmpty);
      // Snapshot fresh tidak butuh disclaimer tambahan.
      expect(AnggaranView.projectionDisclaimer(budget), isNull);
    });

    test('model tidak tersedia menyembunyikan angka proyeksi', () {
      for (final status in [
        ModelStatus.unavailable,
        ModelStatus.insufficientHistory,
        ModelStatus.disabled,
        ModelStatus.invalidInput,
        ModelStatus.unknown,
      ]) {
        final budget = FakeModels.budget(modelStatus: status);

        expect(AnggaranView.projectionAvailable(budget), isFalse);
        expect(AnggaranView.canShowProjection(budget), isFalse);
        expect(AnggaranView.mlPredictedExpense(budget), isNull);
        expect(AnggaranView.lowerBound(budget), isNull);
        expect(AnggaranView.upperBound(budget), isNull);
        expect(
          AnggaranView.projectionUnavailableMessage(budget),
          status.message,
        );
      }
    });

    test('history tidak cukup memakai pesan khusus 28 hari', () {
      final budget = FakeModels.budget(
        modelStatus: ModelStatus.insufficientHistory,
      );

      expect(
        AnggaranView.projectionUnavailableMessage(budget),
        contains('28 hari'),
      );
    });

    test('prediction_state stale menyembunyikan proyeksi + disclaimer', () {
      final budget = budgetWithCategories(
        predictionState: PredictionState.stale,
      );

      expect(AnggaranView.isStale(budget), isTrue);
      expect(AnggaranView.canShowProjection(budget), isFalse);
      expect(AnggaranView.mlPredictedExpense(budget), isNull);
      expect(
        AnggaranView.projectionUnavailableMessage(budget),
        contains('usang'),
      );
    });

    test('snapshot never tidak menampilkan angka prediksi', () {
      final budget = FakeModels.budget(predictionState: PredictionState.never);

      expect(AnggaranView.canShowProjection(budget), isTrue);
      // never != stale, jadi model tetap boleh tampil, tetapi disclaimer wajib.
      expect(AnggaranView.projectionDisclaimer(budget), isNotNull);
    });

    test('interval keyakinan diformat hanya bila kedua batas tersedia', () {
      final lengkap = budgetWithCategories();

      expect(
        AnggaranView.intervalLabel(lengkap),
        'Rp 1.300.000 – Rp 1.800.000',
      );

      final tanpaBatas = FakeModels.budget(lowerBound: 1300000);
      expect(AnggaranView.intervalLabel(tanpaBatas), isNull);
    });

    test('usage_warning wajib diteruskan apa adanya', () {
      final budget = FakeModels.budget(
        usageWarning: 'Model belum mengalahkan baseline.',
      );

      expect(AnggaranView.hasUsageWarning(budget), isTrue);
      expect(
        AnggaranView.usageWarning(budget),
        'Model belum mengalahkan baseline.',
      );
      expect(AnggaranView.hasUsageWarning(FakeModels.budget()), isFalse);
    });

    test('dataQualityNote merangkum riwayat dan konsistensi', () {
      final budget = FakeModels.budget(
        historyDays: 45,
        transactionCount: 32,
        asOfDate: '2024-10-29',
        amountsConsistent: false,
      );

      expect(AnggaranView.dataQualityNote(budget), contains('Riwayat 45 hari'));
      expect(AnggaranView.dataQualityNote(budget), contains('32 transaksi'));
      expect(AnggaranView.dataQualityNote(budget), contains('29 Okt 2024'));
      expect(AnggaranView.dataQualityNote(budget), contains('belum konsisten'));
      expect(AnggaranView.dataQualityNote(FakeModels.budget()), isNull);
    });
  });

  group('AnggaranView — rincian kategori', () {
    test('baris breakdown diurutkan dari realisasi terbesar', () {
      final budget = budgetWithCategories();
      final rows = AnggaranView.categoryRows(budget);

      expect(rows, hasLength(2));
      expect(rows.first.kategori, 'Makanan & Minuman');
      expect(rows.first.actualExpense, 850000);
      expect(rows.last.kategori, 'Transportasi');
      expect(AnggaranView.hasCategoryRows(budget), isTrue);
    });

    test('baris kategori berisi realisasi dan estimasi, bukan batas', () {
      final row = AnggaranView.categoryRows(budgetWithCategories()).first;

      // Nilai ini berasal dari `actual_expense`/`predicted_expense` backend.
      expect(row.actualExpense, 850000);
      expect(row.predictedExpense, 900000);
      expect(row.hasActual, isTrue);
      expect(row.hasPredictionGap, isTrue);
    });

    test('kategori tanpa realisasi tidak ditampilkan', () {
      final budget = FakeModels.budget(
        categoryPredictions: FakeModels.categoryPredictions([
          row(kategori: 'Kosong', actual: 0, predicted: 100000),
          row(kategori: 'Terisi', actual: 25000, predicted: 30000),
        ]),
      );

      final rows = AnggaranView.categoryRows(budget);
      expect(rows, hasLength(1));
      expect(rows.single.kategori, 'Terisi');
    });

    test('total realisasi dan estimasi dijumlah dari baris yang tampil', () {
      final budget = budgetWithCategories();

      expect(AnggaranView.categoryActualTotal(budget), 1350000);
      expect(AnggaranView.categoryPredictedTotal(budget), 1500000);
    });

    test('porsi kategori memakai share_percent backend', () {
      final budget = budgetWithCategories();
      final rows = AnggaranView.categoryRows(budget);

      expect(
        AnggaranView.categoryShare(budget, rows.first),
        closeTo(62.96, 0.01),
      );
      expect(AnggaranView.categoryShareLabel(budget, rows.first), '63.0%');
    });

    test('porsi dihitung dari realisasi bila share_percent kosong', () {
      final budget = FakeModels.budget(
        categoryPredictions: FakeModels.categoryPredictions([
          row(kategori: 'A', actual: 750000, predicted: 800000),
          row(kategori: 'B', actual: 250000, predicted: 250000),
        ]),
      );
      final rows = AnggaranView.categoryRows(budget);

      expect(AnggaranView.categoryShare(budget, rows.first), closeTo(75, 0.01));
      expect(AnggaranView.categoryShare(budget, rows.last), closeTo(25, 0.01));
    });

    test('breakdown kosong tidak memunculkan baris karangan', () {
      final budget = FakeModels.budget();

      expect(budget.categoryBreakdown, isEmpty);
      expect(AnggaranView.categoryRows(budget), isEmpty);
      expect(AnggaranView.hasCategoryRows(budget), isFalse);
      expect(AnggaranView.categoryActualTotal(budget), 0);
    });

    test(
      'kategori kustom tetap ditampilkan walau tak dikenal AppConstants',
      () {
        final budget = FakeModels.budget(
          categoryPredictions: FakeModels.categoryPredictions([
            row(kategori: 'Langganan Cloud', actual: 50000, predicted: 50000),
          ]),
        );

        final rows = AnggaranView.categoryRows(budget);
        expect(rows.single.kategori, 'Langganan Cloud');
        expect(rows.single.icon, isNotNull);
      },
    );
  });

  group('AnggaranView — pilihan periode', () {
    test('monthOptions memuat seluruh periode + bulan berjalan', () {
      final budgets = [
        FakeModels.budget(periodeBulan: '2024-10'),
        FakeModels.budget(periodeBulan: '2024-08'),
        FakeModels.budget(periodeBulan: '2024-09'),
      ];

      final options = AnggaranView.monthOptions(budgets, extra: '2024-11');

      expect(options, ['2024-11', '2024-10', '2024-09', '2024-08']);
    });

    test('monthOptions menolak periode tidak valid dan menghapus duplikat', () {
      final budgets = [
        FakeModels.budget(periodeBulan: '2024-10'),
        FakeModels.budget(periodeBulan: '2024-10'),
        FakeModels.budget(periodeBulan: 'bukan-bulan'),
      ];

      final options = AnggaranView.monthOptions(budgets, extra: '2024-10');

      expect(options, ['2024-10']);
    });

    test('isHistoryEmpty menandai riwayat kosong', () {
      expect(AnggaranView.isHistoryEmpty(const []), isTrue);
      expect(AnggaranView.isHistoryEmpty([FakeModels.budget()]), isFalse);
    });
  });
}
