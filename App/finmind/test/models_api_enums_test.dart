import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/models/api_enums.dart';

void main() {
  group('TransactionType', () {
    test('fromApi menerjemahkan nilai backend', () {
      expect(TransactionType.fromApi('pemasukan'), TransactionType.income);
      expect(TransactionType.fromApi('pengeluaran'), TransactionType.expense);
    });

    test('fromApi tidak peka huruf besar/kecil dan spasi tepi', () {
      expect(TransactionType.fromApi('  PEMASUKAN '), TransactionType.income);
      expect(TransactionType.fromApi('Pengeluaran'), TransactionType.expense);
    });

    test('fromApi melempar ArgumentError untuk nilai tak dikenal', () {
      expect(
        () => TransactionType.fromApi('transfer'),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('tryFromApi mengembalikan null alih-alih melempar', () {
      expect(TransactionType.tryFromApi('transfer'), isNull);
      expect(TransactionType.tryFromApi(null), isNull);
      expect(TransactionType.tryFromApi('pemasukan'), TransactionType.income);
    });

    test('apiValue memakai bahasa Indonesia, bukan nama enum', () {
      expect(TransactionType.income.apiValue, 'pemasukan');
      expect(TransactionType.expense.apiValue, 'pengeluaran');
    });
  });

  group('RiskStatus', () {
    test('tryParse menerjemahkan ketiga tingkat risiko', () {
      expect(RiskStatus.tryParse('safe'), RiskStatus.safe);
      expect(RiskStatus.tryParse('warning'), RiskStatus.warning);
      expect(RiskStatus.tryParse('overbudget'), RiskStatus.overbudget);
    });

    test('tryParse mengembalikan null untuk kosong atau tak dikenal', () {
      expect(RiskStatus.tryParse(null), isNull);
      expect(RiskStatus.tryParse(''), isNull);
      expect(RiskStatus.tryParse('kritis'), isNull);
    });

    test('needsAttention hanya false untuk safe', () {
      expect(RiskStatus.safe.needsAttention, isFalse);
      expect(RiskStatus.warning.needsAttention, isTrue);
      expect(RiskStatus.overbudget.needsAttention, isTrue);
    });
  });

  group('PredictionState', () {
    test('parse mengenali never, fresh, dan stale', () {
      expect(PredictionState.parse('never'), PredictionState.never);
      expect(PredictionState.parse('fresh'), PredictionState.fresh);
      expect(PredictionState.parse('stale'), PredictionState.stale);
    });

    test('nilai kosong atau tak dikenal jatuh ke never', () {
      expect(PredictionState.parse(null), PredictionState.never);
      expect(PredictionState.parse('weird'), PredictionState.never);
    });

    test('isTrustworthy dan recommendsRefresh hanya untuk state terkait', () {
      expect(PredictionState.fresh.isTrustworthy, isTrue);
      expect(PredictionState.stale.isTrustworthy, isFalse);
      expect(PredictionState.never.isTrustworthy, isFalse);

      expect(PredictionState.stale.recommendsRefresh, isTrue);
      expect(PredictionState.fresh.recommendsRefresh, isFalse);
      expect(PredictionState.never.recommendsRefresh, isFalse);
    });
  });

  group('ModelStatus', () {
    test('parse mengenali semua status backend (peka huruf besar)', () {
      expect(ModelStatus.parse('OK'), ModelStatus.ok);
      expect(ModelStatus.parse('ok'), ModelStatus.ok);
      expect(
        ModelStatus.parse('INSUFFICIENT_HISTORY'),
        ModelStatus.insufficientHistory,
      );
      expect(ModelStatus.parse('ML_UNAVAILABLE'), ModelStatus.unavailable);
      expect(ModelStatus.parse('ML_DISABLED'), ModelStatus.disabled);
      expect(ModelStatus.parse('ML_INVALID_INPUT'), ModelStatus.invalidInput);
    });

    test('nilai kosong atau tak dikenal menjadi unknown', () {
      expect(ModelStatus.parse(null), ModelStatus.unknown);
      expect(ModelStatus.parse('SOMETHING_ELSE'), ModelStatus.unknown);
    });

    test('hanya ok yang dianggap tersedia', () {
      expect(ModelStatus.ok.isAvailable, isTrue);
      for (final status in ModelStatus.values) {
        if (status == ModelStatus.ok) continue;
        expect(status.isAvailable, isFalse);
        expect(status.shouldExplainToUser, isTrue);
      }
    });

    test('setiap status non-ok punya label dan pesan penjelasan', () {
      for (final status in ModelStatus.values) {
        expect(status.label, isNotEmpty);
        expect(status.message, isNotEmpty);
      }
      expect(ModelStatus.insufficientHistory.message, contains('28 hari'));
    });
  });

  group('IncomeSource', () {
    test('parse mengenali transaksi, anggaran, dan kosong', () {
      expect(IncomeSource.parse('transaksi'), IncomeSource.transaksi);
      expect(IncomeSource.parse('anggaran'), IncomeSource.anggaran);
      expect(IncomeSource.parse('kosong'), IncomeSource.kosong);
    });

    test('nilai kosong atau tak dikenal jatuh ke transaksi', () {
      expect(IncomeSource.parse(null), IncomeSource.transaksi);
      expect(IncomeSource.parse('lainnya'), IncomeSource.transaksi);
    });

    test('isEstimated benar untuk semua selain transaksi', () {
      expect(IncomeSource.transaksi.isEstimated, isFalse);
      expect(IncomeSource.anggaran.isEstimated, isTrue);
      expect(IncomeSource.kosong.isEstimated, isTrue);
    });
  });

  group('UserRole', () {
    test('parse mengenali mahasiswa dan admin', () {
      expect(UserRole.parse('mahasiswa'), UserRole.mahasiswa);
      expect(UserRole.parse('admin'), UserRole.admin);
    });

    test('nilai kosong atau tak dikenal jatuh ke mahasiswa', () {
      expect(UserRole.parse(null), UserRole.mahasiswa);
      expect(UserRole.parse('dosen'), UserRole.mahasiswa);
    });

    test('isAdmin hanya benar untuk admin', () {
      expect(UserRole.admin.isAdmin, isTrue);
      expect(UserRole.mahasiswa.isAdmin, isFalse);
    });
  });
}
