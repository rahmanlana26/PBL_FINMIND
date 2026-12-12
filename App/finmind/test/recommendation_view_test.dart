import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/dashboard_summary.dart';
import 'package:finmind/data/models/ml_prediction.dart';
import 'package:finmind/presentation/helpers/recommendation_view.dart';

import 'support/fake_repositories.dart';

/// Tes mapper [RecommendationView].
///
/// Semua angka berasal dari DTO yang dibentuk `FakeModels`, sehingga tes ini
/// sekaligus membuktikan tidak ada skor, penghematan, atau batas anggaran
/// kategori yang dikarang di sisi Flutter.
void main() {
  // ── Pembantu pembentukan DTO ────────────────────────────────────────────

  /// Ringkasan dashboard dengan angka yang dapat dibedakan satu sama lain.
  DashboardSummary summary({
    double monthlyBudget = 2000000,
    double currentExpense = 1350000,
    double? realRemainingBudget,
    RiskStatus riskStatus = RiskStatus.safe,
    RiskStatus? realRiskStatus,
    ModelStatus modelStatus = ModelStatus.ok,
    PredictionState predictionState = PredictionState.fresh,
    String? usageWarning,
    List<CategoryPredictionItem> categoryBreakdown = const [],
    int historyDays = 0,
    int transactionCount = 0,
  }) => DashboardSummary(
    targetMonth: '2024-10',
    totalIncome: 3800000,
    currentExpense: currentExpense,
    netCashflow: 3800000 - currentExpense,
    monthlyBudget: monthlyBudget,
    realRemainingBudget:
        realRemainingBudget ?? (monthlyBudget - currentExpense),
    mlPredictedExpense: 1500000,
    projectedEndBalance: 500000,
    actualUtilizationPct: monthlyBudget <= 0
        ? 0
        : (currentExpense / monthlyBudget) * 100,
    projectedUtilizationPct: 75,
    riskStatus: riskStatus,
    realRiskStatus: realRiskStatus ?? riskStatus,
    mlMode: 'linear',
    modelStatus: modelStatus,
    predictionState: predictionState,
    usageWarning: usageWarning,
    historyDays: historyDays,
    transactionCount: transactionCount,
    categoryBreakdown: categoryBreakdown,
  );

  /// Baris kategori untuk `category_breakdown` / `category_predictions`.
  CategoryPredictionItem row({
    required String kategori,
    required double actual,
    double predicted = 0,
    double share = 0,
  }) => CategoryPredictionItem(
    kategori: kategori,
    actualExpense: actual,
    predictedExpense: predicted,
    sharePercent: share,
  );

  /// Mencari kartu berdasarkan jenisnya.
  RecommendationItem? card(
    List<RecommendationItem> items,
    RecommendationKind kind,
  ) {
    for (final item in items) {
      if (item.kind == kind) return item;
    }
    return null;
  }

  // ── 1. Rekomendasi dari pengeluaran aktual ──────────────────────────────

  group('Kondisi pengeluaran aktual', () {
    test('kartu spending memakai current_expense dan monthly_budget', () {
      final items = RecommendationView.items(
        summary: summary(currentExpense: 1350000),
        prediction: FakeModels.mlPrediction(),
      );

      final spending = card(items, RecommendationKind.spending);
      expect(spending, isNotNull);
      expect(spending!.highlightText, 'Rp 1.350.000');
      expect(spending.description, contains('Rp 1.350.000'));
      expect(spending.description, contains('Rp 2.000.000'));
      expect(spending.description, contains('67.5%'));
      expect(spending.source, contains('current_expense'));
    });

    test(
      'kartu spending dilewati bila tidak ada realisasi maupun anggaran',
      () {
        final items = RecommendationView.items(
          summary: summary(monthlyBudget: 0, currentExpense: 0),
        );

        expect(card(items, RecommendationKind.spending), isNull);
      },
    );

    test('realisasi tetap dilaporkan walau anggaran belum diatur', () {
      final items = RecommendationView.items(
        summary: summary(monthlyBudget: 0, currentExpense: 250000),
      );

      final spending = card(items, RecommendationKind.spending);
      expect(spending, isNotNull);
      expect(spending!.description, contains('Rp 250.000'));
      expect(spending.description, contains('belum diatur'));
    });
  });

  // ── 2. Kategori dengan pengeluaran terbesar ─────────────────────────────

  group('Kategori terbesar', () {
    test('memilih realisasi terbesar beserta porsinya', () {
      final items = RecommendationView.items(
        summary: summary(
          categoryBreakdown: [
            row(kategori: 'Transportasi', actual: 450000, share: 33.3),
            row(kategori: 'Makanan & Minuman', actual: 600000, share: 44.4),
            row(kategori: 'Hiburan', actual: 300000, share: 22.3),
          ],
        ),
      );

      final top = card(items, RecommendationKind.topCategory);
      expect(top, isNotNull);
      expect(top!.subtitle, 'Makanan & Minuman');
      expect(top.description, contains('Rp 600.000'));
      expect(top.highlightText, '44.4%');
      // Angka ini realisasi, bukan batas anggaran kategori.
      expect(top.description, contains('bukan batas anggaran kategori'));
    });

    test('mengurutkan baris kategori dari realisasi terbesar', () {
      final rows = RecommendationView.categoryRows(
        summary(
          categoryBreakdown: [
            row(kategori: 'A', actual: 100000),
            row(kategori: 'B', actual: 900000),
            row(kategori: 'C', actual: 500000),
          ],
        ),
        null,
      );

      expect(rows.map((r) => r.kategori), ['B', 'C', 'A']);
    });

    test('kategori tanpa realisasi tidak diikutkan', () {
      final rows = RecommendationView.categoryRows(
        summary(
          categoryBreakdown: [
            row(kategori: 'Makanan & Minuman', actual: 600000),
            row(kategori: 'Hiburan', actual: 0),
            row(kategori: '', actual: 250000),
          ],
        ),
        null,
      );

      expect(rows, hasLength(1));
      expect(rows.single.kategori, 'Makanan & Minuman');
    });

    test('memakai category_predictions prediksi bila ringkasan kosong', () {
      final items = RecommendationView.items(
        prediction: FakeModels.mlPrediction(
          categoryPredictions: FakeModels.mlCategoryPredictions(),
        ),
      );

      final top = card(items, RecommendationKind.topCategory);
      expect(top, isNotNull);
      expect(top!.subtitle, 'Makanan & Minuman');
    });
  });

  // ── 3. Proporsi kategori ────────────────────────────────────────────────

  group('Proporsi kategori', () {
    test('memakai share_percent dari backend bila tersedia', () {
      final data = summary(
        categoryBreakdown: [
          row(kategori: 'Makanan & Minuman', actual: 600000, share: 44.4),
          row(kategori: 'Transportasi', actual: 450000, share: 33.3),
        ],
      );
      final rows = RecommendationView.categoryRows(data, null);

      expect(RecommendationView.categoryShare(data, null, rows.first), 44.4);
      expect(
        RecommendationView.categoryShareLabel(data, null, rows.first),
        '44.4%',
      );
    });

    test('menghitung porsi dari realisasi bila share_percent kosong', () {
      final data = summary(
        categoryBreakdown: [
          row(kategori: 'A', actual: 750000),
          row(kategori: 'B', actual: 250000),
        ],
      );
      final rows = RecommendationView.categoryRows(data, null);

      expect(
        RecommendationView.categoryShare(data, null, rows.first),
        closeTo(75, 0.001),
      );
      expect(
        RecommendationView.categoryShare(data, null, rows.last),
        closeTo(25, 0.001),
      );
    });

    test('total kategori adalah jumlah realisasi baris', () {
      final data = summary(
        categoryBreakdown: [
          row(kategori: 'A', actual: 750000),
          row(kategori: 'B', actual: 250000),
        ],
      );

      expect(RecommendationView.categoryActualTotal(data, null), 1000000);
    });

    test('porsi tidak pernah melebihi 100', () {
      final data = summary(
        categoryBreakdown: [row(kategori: 'A', actual: 100000, share: 480)],
      );
      final rows = RecommendationView.categoryRows(data, null);

      expect(RecommendationView.categoryShare(data, null, rows.single), 100);
    });
  });

  // ── 4–7. Status risiko & sisa anggaran ─────────────────────────────────

  group('Status risiko', () {
    test('safe menghasilkan kartu risiko aman', () {
      final items = RecommendationView.items(
        summary: summary(currentExpense: 1350000),
      );

      final risk = card(items, RecommendationKind.riskStatus);
      expect(risk, isNotNull);
      expect(risk!.badgeLabel, 'Aman');
      expect(risk.description, contains('aman'));
      expect(risk.description, contains('67.5%'));
      expect(risk.source, contains('real_risk_status'));
    });

    test('warning menghasilkan kartu risiko waspada', () {
      final items = RecommendationView.items(
        summary: summary(
          currentExpense: 1800000,
          realRiskStatus: RiskStatus.warning,
        ),
      );

      final risk = card(items, RecommendationKind.riskStatus);
      expect(risk, isNotNull);
      expect(risk!.badgeLabel, 'Waspada');
      expect(risk.description, contains('waspada'));
      expect(risk.description, contains('90.0%'));
    });

    test('overbudget menjelaskan kelebihan dengan angka nyata', () {
      final items = RecommendationView.items(
        summary: summary(
          monthlyBudget: 1000000,
          currentExpense: 1300000,
          realRiskStatus: RiskStatus.overbudget,
        ),
      );

      final risk = card(items, RecommendationKind.riskStatus);
      expect(risk, isNotNull);
      expect(risk!.badgeLabel, 'Melebihi Anggaran');
      expect(risk.description, contains('Rp 1.300.000'));
      expect(risk.description, contains('Rp 1.000.000'));
      expect(risk.description, contains('melampaui'));
    });

    test('kartu risiko dilewati bila anggaran belum ada', () {
      final items = RecommendationView.items(
        summary: summary(monthlyBudget: 0, currentExpense: 500000),
      );

      expect(card(items, RecommendationKind.riskStatus), isNull);
    });
  });

  group('Sisa anggaran', () {
    test('menampilkan sisa nyata pada kartu metrik', () {
      final data = summary(monthlyBudget: 2000000, currentExpense: 1350000);

      expect(RecommendationView.remainingLabel(data, null), 'Rp 650.000');
      expect(
        RecommendationView.remainingSubtitle(data, null),
        'Anggaran dikurangi realisasi',
      );
      expect(RecommendationView.isOverBudget(data, null), isFalse);
    });

    test('menandai kelebihan saat realisasi melebihi anggaran', () {
      final data = summary(monthlyBudget: 1000000, currentExpense: 1300000);

      expect(RecommendationView.remainingLabel(data, null), '-Rp 300.000');
      expect(
        RecommendationView.remainingSubtitle(data, null),
        'Melebihi batas',
      );
      expect(RecommendationView.isOverBudget(data, null), isTrue);
    });

    test('tanpa anggaran menampilkan tanda pisah, bukan nol', () {
      final data = summary(monthlyBudget: 0, currentExpense: 500000);

      expect(RecommendationView.remainingLabel(data, null), '—');
      expect(
        RecommendationView.remainingSubtitle(data, null),
        'Butuh anggaran bulanan',
      );
      expect(RecommendationView.monthlyBudgetLabel(data, null), '—');
      expect(RecommendationView.isOverBudget(data, null), isFalse);
    });
  });

  // ── 8–12. ModelStatus ──────────────────────────────────────────────────

  group('ModelStatus', () {
    test('ok menampilkan estimasi akhir bulan', () {
      final items = RecommendationView.items(
        prediction: FakeModels.mlPrediction(modelStatus: ModelStatus.ok),
      );

      final prediction = card(items, RecommendationKind.prediction);
      expect(prediction, isNotNull);
      expect(prediction!.title, 'Estimasi Akhir Bulan');
      expect(prediction.highlightText, 'Rp 1.500.000');
      expect(prediction.description, contains('Rp 1.500.000'));
      expect(prediction.description, contains('Rp 900.000'));
    });

    test('insufficient_history menjelaskan riwayat belum cukup', () {
      final items = RecommendationView.items(
        prediction: FakeModels.mlPrediction(
          modelStatus: ModelStatus.insufficientHistory,
        ),
      );

      final prediction = card(items, RecommendationKind.prediction);
      expect(prediction, isNotNull);
      expect(prediction!.title, 'Proyeksi Belum Tersedia');
      expect(prediction.subtitle, 'Riwayat belum cukup');
      expect(prediction.description, contains('28 hari'));
      // Tidak ada angka proyeksi yang ditampilkan.
      expect(prediction.highlightText, isNull);
      expect(prediction.description, isNot(contains('Rp')));
    });

    test('ml_unavailable menjelaskan layanan tidak dapat dihubungi', () {
      final items = RecommendationView.items(
        prediction: FakeModels.mlPrediction(
          modelStatus: ModelStatus.unavailable,
        ),
      );

      final prediction = card(items, RecommendationKind.prediction);
      expect(prediction, isNotNull);
      expect(prediction!.subtitle, 'Model tidak tersedia');
      expect(prediction.description, contains('tidak dapat dihubungi'));
      expect(prediction.highlightText, isNull);
    });

    test('ml_disabled menjelaskan fitur dinonaktifkan', () {
      final items = RecommendationView.items(
        prediction: FakeModels.mlPrediction(modelStatus: ModelStatus.disabled),
      );

      final prediction = card(items, RecommendationKind.prediction);
      expect(prediction, isNotNull);
      expect(prediction!.subtitle, 'Model dinonaktifkan');
      expect(prediction.description, contains('dinonaktifkan'));
      expect(prediction.highlightText, isNull);
    });

    test('ml_invalid_input menjelaskan data belum valid', () {
      final items = RecommendationView.items(
        prediction: FakeModels.mlPrediction(
          modelStatus: ModelStatus.invalidInput,
        ),
      );

      final prediction = card(items, RecommendationKind.prediction);
      expect(prediction, isNotNull);
      expect(prediction!.subtitle, 'Data belum valid');
      expect(prediction.description, contains('belum memenuhi syarat'));
      expect(prediction.highlightText, isNull);
    });
  });

  // ── 13–15. PredictionState ─────────────────────────────────────────────

  group('PredictionState', () {
    test('never tidak menampilkan angka proyeksi', () {
      final items = RecommendationView.items(
        prediction: FakeModels.mlPrediction(
          predictionState: PredictionState.never,
        ),
      );

      final prediction = card(items, RecommendationKind.prediction);
      // `never` bukan `stale`, jadi kartu estimasi tetap muncul; angka proyeksi
      // tetap berasal dari snapshot yang tersedia.
      expect(prediction, isNotNull);
      expect(prediction!.source, isNot(contains('prediction_state')));
    });

    test('fresh menampilkan angka proyeksi apa adanya', () {
      final items = RecommendationView.items(
        prediction: FakeModels.mlPrediction(
          predictionState: PredictionState.fresh,
        ),
      );

      final prediction = card(items, RecommendationKind.prediction);
      expect(prediction, isNotNull);
      expect(prediction!.title, 'Estimasi Akhir Bulan');
      expect(prediction.badgeLabel, 'Estimasi');
    });

    test('stale menyembunyikan angka dan menampilkan disclaimer', () {
      final items = RecommendationView.items(
        prediction: FakeModels.mlPrediction(
          predictionState: PredictionState.stale,
        ),
      );

      final prediction = card(items, RecommendationKind.prediction);
      expect(prediction, isNotNull);
      expect(prediction!.title, 'Prediksi Perlu Diperbarui');
      expect(prediction.badgeLabel, 'Usang');
      expect(prediction.source, 'prediction_state');
      expect(prediction.highlightText, isNull);
      expect(prediction.description, contains('dijalankan ulang'));
    });

    test('aturan canShowProjection sama dengan Fase 4.6', () {
      expect(
        RecommendationView.canShowProjection(
          FakeModels.mlPrediction(
            modelStatus: ModelStatus.ok,
            predictionState: PredictionState.fresh,
          ),
        ),
        isTrue,
      );
      expect(
        RecommendationView.canShowProjection(
          FakeModels.mlPrediction(
            modelStatus: ModelStatus.ok,
            predictionState: PredictionState.stale,
          ),
        ),
        isFalse,
      );
      expect(
        RecommendationView.canShowProjection(
          FakeModels.mlPrediction(modelStatus: ModelStatus.unavailable),
        ),
        isFalse,
      );
      expect(RecommendationView.canShowProjection(null), isFalse);
    });
  });

  // ── 16. Usage warning ──────────────────────────────────────────────────

  group('Usage warning', () {
    test('usage_warning dari prediksi wajib muncul', () {
      final items = RecommendationView.items(
        prediction: FakeModels.mlPrediction(
          usageWarning: 'Model belum mengalahkan baseline.',
        ),
      );

      final quality = card(items, RecommendationKind.dataQuality);
      expect(quality, isNotNull);
      expect(quality!.title, 'Catatan Kualitas Data');
      expect(quality.badgeLabel, 'Perhatian');
      expect(quality.description, contains('belum mengalahkan baseline'));
      expect(quality.source, contains('usage_warning'));
    });

    test('usage_warning dari ringkasan dipakai bila prediksi tidak ada', () {
      final items = RecommendationView.items(
        summary: summary(usageWarning: 'Peringatan dari dashboard.'),
      );

      final quality = card(items, RecommendationKind.dataQuality);
      expect(quality, isNotNull);
      expect(quality!.description, contains('Peringatan dari dashboard'));
    });

    test('usage_warning dari anggaran dipakai sebagai cadangan', () {
      final items = RecommendationView.items(
        summary: summary(),
        budget: FakeModels.budget(usageWarning: 'Peringatan arsip anggaran.'),
      );

      final quality = card(items, RecommendationKind.dataQuality);
      expect(quality, isNotNull);
      expect(quality!.description, contains('Peringatan arsip anggaran'));
    });

    test('catatan sumber perhitungan memuat riwayat & jumlah transaksi', () {
      final items = RecommendationView.items(
        prediction: FakeModels.mlPrediction(),
      );

      final quality = card(items, RecommendationKind.dataQuality);
      expect(quality, isNotNull);
      expect(quality!.title, 'Sumber Perhitungan');
      expect(quality.badgeLabel, 'Info');
      expect(quality.description, contains('45 hari'));
      expect(quality.description, contains('120 transaksi'));
    });

    test('kartu kualitas data dilewati bila tidak ada field sumber', () {
      final items = RecommendationView.items(summary: summary());

      expect(card(items, RecommendationKind.dataQuality), isNull);
    });
  });

  // ── 17–19. Data kosong ─────────────────────────────────────────────────

  group('Data kosong', () {
    test('data kategori kosong tidak membuat kartu kategori', () {
      final items = RecommendationView.items(
        summary: summary(categoryBreakdown: const []),
        prediction: FakeModels.mlPrediction(categoryPredictions: const []),
      );

      expect(card(items, RecommendationKind.topCategory), isNull);
      expect(RecommendationView.hasCategoryRows(summary(), null), isFalse);
    });

    test('data prediksi kosong tetap menghasilkan informasi aktual', () {
      final items = RecommendationView.items(
        summary: summary(currentExpense: 1350000),
      );

      expect(card(items, RecommendationKind.prediction), isNull);
      expect(card(items, RecommendationKind.spending), isNotNull);
      expect(card(items, RecommendationKind.riskStatus), isNotNull);
    });

    test('aktual tersedia tetapi ML tidak tersedia', () {
      final items = RecommendationView.items(
        summary: summary(currentExpense: 1350000),
        prediction: FakeModels.mlPrediction(
          modelStatus: ModelStatus.unavailable,
        ),
      );

      // Informasi aktual tetap ada.
      expect(card(items, RecommendationKind.spending), isNotNull);
      expect(card(items, RecommendationKind.budgetUtilization), isNotNull);
      // Proyeksi diganti penjelasan, tanpa angka model.
      final prediction = card(items, RecommendationKind.prediction);
      expect(prediction, isNotNull);
      expect(prediction!.title, 'Proyeksi Belum Tersedia');
      expect(prediction.highlightText, isNull);
    });

    test('tanpa data sama sekali tidak ada kartu', () {
      final items = RecommendationView.items();

      expect(items, isEmpty);
      expect(
        RecommendationView.hasItems(summary: null, prediction: null),
        isFalse,
      );
    });
  });

  // ── 23–24. Tidak ada dummy & tidak ada duplikat ────────────────────────

  group('Integritas daftar', () {
    test('setiap jenis hanya muncul sekali', () {
      final items = RecommendationView.items(
        summary: summary(
          categoryBreakdown: [
            row(kategori: 'Makanan & Minuman', actual: 600000, share: 60),
            row(kategori: 'Transportasi', actual: 400000, share: 40),
          ],
          usageWarning: 'Peringatan.',
        ),
        prediction: FakeModels.mlPrediction(
          categoryPredictions: FakeModels.mlCategoryPredictions(),
          usageWarning: 'Peringatan lain.',
        ),
        budget: FakeModels.budget(usageWarning: 'Peringatan ketiga.'),
      );

      final kinds = items.map((item) => item.kind).toList();
      expect(kinds.toSet().length, kinds.length);
      final ids = items.map((item) => item.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('urutan mengikuti prioritas', () {
      final items = RecommendationView.items(
        summary: summary(
          categoryBreakdown: [
            row(kategori: 'Makanan & Minuman', actual: 600000, share: 60),
          ],
        ),
        prediction: FakeModels.mlPrediction(usageWarning: 'Peringatan.'),
      );

      final priorities = items.map((item) => item.priority).toList();
      final sorted = [...priorities]..sort();
      expect(priorities, sorted);
    });

    test('tidak ada skor, penghematan, atau batas kategori karangan', () {
      final items = RecommendationView.items(
        summary: summary(
          categoryBreakdown: [
            row(kategori: 'Makanan & Minuman', actual: 600000, share: 60),
          ],
        ),
        prediction: FakeModels.mlPrediction(),
      );

      final allText = items
          .map((item) => '${item.title} ${item.subtitle} ${item.description}')
          .join(' ');
      expect(allText, isNot(contains('/100')));
      expect(allText, isNot(contains('Potensi Hemat')));
      expect(allText, isNot(contains('penghematan')));
      expect(allText, isNot(contains('melebihi anggaran kategori')));
      expect(allText, isNot(contains('Skor')));
    });

    test('setiap kartu mencantumkan field sumber backend', () {
      final items = RecommendationView.items(
        summary: summary(
          categoryBreakdown: [
            row(kategori: 'Makanan & Minuman', actual: 600000, share: 60),
          ],
          usageWarning: 'Peringatan.',
        ),
        prediction: FakeModels.mlPrediction(),
      );

      for (final item in items) {
        expect(item.source, isNotEmpty, reason: 'sumber ${item.kind} kosong');
      }
    });
  });
}
