import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/data/models/dashboard_summary.dart';
import 'package:finmind/presentation/helpers/recommendation_view.dart';

/// Narasi dari realisasi periode aktif, tanpa menganggap prediksi sebagai fakta.
class DashboardRecommendation {
  const DashboardRecommendation(
    this.title,
    this.description,
    this.advice, {
    this.spendingPlan,
  });

  final String title;
  final String description;
  final String advice;
  final String? spendingPlan;

  factory DashboardRecommendation.fromSummary(
    DashboardSummary summary, {
    DateTime? now,
  }) {
    final actual = _fromActualSummary(summary);
    return DashboardRecommendation(
      actual.title,
      actual.description,
      actual.advice,
      spendingPlan: _spendingPlan(summary, now ?? DateTime.now()),
    );
  }

  /// Tanggal mengikuti basis dan horizon server, tanpa membagi prediksi per kategori.
  static String _spendingPlan(DashboardSummary summary, DateTime now) {
    if (summary.isStale || !summary.amountsConsistent) {
      return 'Perbarui prediksi agar rencana tanggal dan pengeluaran sesuai '
          'dengan transaksi serta anggaran terbaru.';
    }
    final total = summary.projected7dExpense;
    if (!summary.modelStatus.isAvailable ||
        !summary.predictionState.isTrustworthy ||
        total == null ||
        !total.isFinite ||
        total < 0) {
      return 'Rencana pengeluaran bertanggal belum tersedia. Jalankan prediksi '
          'setelah riwayat transaksi mencukupi.';
    }
    final rawDate = summary.predictionAsOf?.trim();
    final basis = DatePeriod.tryParseApiDate(rawDate);
    final days = summary.predictionHorizonDays;
    if (basis == null ||
        rawDate != DatePeriod.toApiDate(basis) ||
        DatePeriod.toApiMonth(basis) != summary.targetMonth ||
        days <= 0) {
      return 'Tanggal acuan prediksi belum tersedia atau belum sesuai periode. '
          'Perbarui prediksi untuk melihat rentang pengeluaran.';
    }
    final start = DateTime(basis.year, basis.month, basis.day + 1);
    final end = DateTime(basis.year, basis.month, basis.day + days);
    final range =
        '${DatePeriod.dateLabel(start)} sampai ${DatePeriod.dateLabel(end)}';
    final today = DateTime(now.year, now.month, now.day);
    if (end.isBefore(today)) {
      return 'Periode prediksi $range sudah lewat. Perbarui prediksi untuk '
          'merencanakan pengeluaran berikutnya.';
    }
    final notes = <String>[
      'Rencana $range ($days hari).',
      'Perkiraan total pengeluaran ${formatRupiah(total)}, berdasarkan data '
          'per ${DatePeriod.dateLabel(basis)}.',
      'Gunakan rata-rata sekitar ${formatRupiah(total / days)} per hari '
          'sebagai acuan merencanakan kebutuhan. Ini bukan batas belanja '
          'atau prediksi untuk setiap hari.',
    ];
    // Bandingkan dengan anggaran hanya jika seluruh horizon ada di bulan yang sama.
    if (summary.monthlyBudget > 0 &&
        DatePeriod.toApiMonth(end) == summary.targetMonth) {
      final remaining = summary.realRemainingBudget;
      if (remaining <= 0) {
        notes.add(
          'Anggaran bulan ini sudah habis. Utamakan kebutuhan wajib '
          'dan tunda belanja tambahan.',
        );
      } else if (total > remaining) {
        notes.add(
          'Perkiraan ini melebihi sisa anggaran ${formatRupiah(remaining)} '
          'sebesar ${formatRupiah(total - remaining)}. Kurangi belanja '
          'yang bisa ditunda.',
        );
      } else {
        notes.add(
          'Sisa anggaran bulan ini ${formatRupiah(remaining)}. '
          'Tetap sisihkan dana untuk kebutuhan setelah '
          '${DatePeriod.dateLabel(end)}.',
        );
      }
    }
    notes.add('Perkiraan dapat berubah saat transaksi diperbarui.');
    return notes.join('\n\n');
  }

  static DashboardRecommendation _fromActualSummary(DashboardSummary summary) {
    final expense = summary.currentExpense;
    final income = summary.totalIncome;
    final hasIncome = income > 0 && !summary.incomeIsEstimated;
    final budget = summary.monthlyBudget;
    final categories = RecommendationView.categoryRows(summary, null);
    final categoryNote = categories.isEmpty
        ? ''
        : ' Pengeluaran terbesar ada pada ${categories.first.kategori}.';

    if (expense <= 0) {
      return DashboardRecommendation(
        'Mulai dari catatan harianmu',
        'Belum ada pengeluaran tercatat pada periode ini.',
        'Catat pemasukan dan pengeluaranmu agar saran lebih sesuai dengan kebutuhanmu.',
      );
    }
    if (budget > 0 && expense > budget) {
      return DashboardRecommendation(
        'Pengeluaran melewati anggaran',
        'Pengeluaranmu ${formatRupiah(expense)}, melewati anggaran '
            '${formatRupiah(budget)} sebesar ${formatRupiah(expense - budget)}.',
        'Tunda belanja yang bisa menunggu dan utamakan kebutuhan harian.$categoryNote',
      );
    }
    if (hasIncome && expense >= income) {
      return DashboardRecommendation(
        'Periksa kembali pengeluaranmu',
        'Pengeluaranmu ${formatRupiah(expense)} sudah '
            '${expense > income ? 'melebihi' : 'menyamai'} pemasukan tercatat '
            '${formatRupiah(income)}.',
        'Prioritaskan kebutuhan wajib dan periksa dana yang masih tersedia sebelum belanja lagi.',
      );
    }
    if (!hasIncome) {
      return DashboardRecommendation(
        'Lengkapi catatan pemasukanmu',
        'Pengeluaranmu sudah ${formatRupiah(expense)}, tetapi pemasukan '
            'belum tercatat. Sisa dana belum bisa dipastikan.',
        'Tambahkan pemasukan yang sudah diterima agar perbandingan dana dan pengeluaran lebih jelas.',
      );
    }
    return DashboardRecommendation(
      'Utamakan kebutuhan harianmu',
      'Dari pemasukan tercatat ${formatRupiah(income)}, kamu sudah menggunakan '
          '${formatRupiah(expense)}. Selisih pemasukan dan pengeluaran periode '
          'ini ${formatRupiah(income - expense)}.',
      'Sisihkan dana untuk kebutuhan wajib sebelum belanja tambahan.$categoryNote',
    );
  }
}
