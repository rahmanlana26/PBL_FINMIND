import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/utils/date_period.dart';

void main() {
  group('DatePeriod — format tanggal API (YYYY-MM-DD)', () {
    test('toApiDate memakai dua digit bulan dan hari', () {
      expect(DatePeriod.toApiDate(DateTime(2024, 10, 29)), '2024-10-29');
      expect(DatePeriod.toApiDate(DateTime(2024, 1, 5)), '2024-01-05');
      expect(DatePeriod.toApiDate(DateTime(2024, 12, 31)), '2024-12-31');
    });

    test('toApiDate membuang komponen jam', () {
      final withTime = DateTime(2024, 10, 29, 13, 45, 30);
      expect(DatePeriod.toApiDate(withTime), '2024-10-29');
    });

    test('parseApiDate mengembalikan tengah malam lokal', () {
      final parsed = DatePeriod.parseApiDate('2024-10-29');
      expect(parsed.year, 2024);
      expect(parsed.month, 10);
      expect(parsed.day, 29);
      expect(parsed.hour, 0);
      expect(parsed.minute, 0);
      expect(parsed.second, 0);
    });

    test('parseApiDate melempar FormatException untuk nilai rusak', () {
      expect(
        () => DatePeriod.parseApiDate('29-10-2024'),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => DatePeriod.parseApiDate('bukan tanggal'),
        throwsA(isA<FormatException>()),
      );
    });

    test('tryParseApiDate mengembalikan null alih-alih melempar', () {
      expect(DatePeriod.tryParseApiDate(null), isNull);
      expect(DatePeriod.tryParseApiDate(''), isNull);
      expect(DatePeriod.tryParseApiDate('   '), isNull);
      expect(DatePeriod.tryParseApiDate('rusak'), isNull);
      expect(DatePeriod.tryParseApiDate('2024-10-29')?.day, 29);
    });
  });

  group('DatePeriod — format periode bulan API (YYYY-MM)', () {
    test('toApiMonth memakai dua digit bulan', () {
      expect(DatePeriod.toApiMonth(DateTime(2024, 10, 29)), '2024-10');
      expect(DatePeriod.toApiMonth(DateTime(2024, 1, 1)), '2024-01');
      expect(DatePeriod.toApiMonth(DateTime(2024, 12, 31)), '2024-12');
    });

    test('monthOf sama dengan toApiMonth', () {
      final date = DateTime(2025, 3, 17);
      expect(DatePeriod.monthOf(date), DatePeriod.toApiMonth(date));
    });

    test('isValidMonth menolak bulan 00 dan 13', () {
      // Pola backend: ^\d{4}-(0[1-9]|1[0-2])$
      expect(DatePeriod.isValidMonth('2024-10'), isTrue);
      expect(DatePeriod.isValidMonth('2024-01'), isTrue);
      expect(DatePeriod.isValidMonth('2024-12'), isTrue);
      expect(DatePeriod.isValidMonth('2024-00'), isFalse);
      expect(DatePeriod.isValidMonth('2024-13'), isFalse);
      expect(DatePeriod.isValidMonth('2024-1'), isFalse);
      expect(DatePeriod.isValidMonth('2024-10-01'), isFalse);
      expect(DatePeriod.isValidMonth('Okt 2024'), isFalse);
      expect(DatePeriod.isValidMonth(''), isFalse);
    });

    test('todayApiDate dan currentApiMonth konsisten dengan hari ini', () {
      final now = DateTime.now();
      expect(DatePeriod.todayApiDate(), DatePeriod.toApiDate(now));
      expect(DatePeriod.currentApiMonth(), DatePeriod.toApiMonth(now));
    });
  });

  group('DatePeriod — label tampilan', () {
    test('monthLabel pendek dan panjang', () {
      expect(DatePeriod.monthLabel('2024-10'), 'Okt 2024');
      expect(DatePeriod.monthLabel('2024-01'), 'Jan 2024');
      expect(DatePeriod.monthLabel('2024-12'), 'Des 2024');
      expect(DatePeriod.monthLabel('2024-10', long: true), 'Oktober 2024');
      expect(DatePeriod.monthLabel('2024-08', long: true), 'Agustus 2024');
    });

    test('monthLabel mengembalikan nilai asli bila periode tidak sah', () {
      expect(DatePeriod.monthLabel('Okt 2024'), 'Okt 2024');
      expect(DatePeriod.monthLabel('2024-13'), '2024-13');
      expect(DatePeriod.monthLabel(''), '');
    });

    test('dateLabel memberi label Indonesia', () {
      expect(DatePeriod.dateLabel(DateTime(2024, 10, 29)), '29 Okt 2024');
      expect(
        DatePeriod.dateLabel(DateTime(2024, 10, 29), withYear: false),
        '29 Okt',
      );
    });

    test('label UI tidak pernah lolos menjadi format API', () {
      final label = DatePeriod.monthLabel('2024-10');
      expect(label, isNot('2024-10'));
      expect(DatePeriod.isValidMonth(label), isFalse);
    });
  });
}
