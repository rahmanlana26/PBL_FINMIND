import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:finmind/common/widgets/cards/insight_card.dart';
import 'package:finmind/common/widgets/cards/metric_card.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/common/widgets/state_view.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/data/models/spending_pattern.dart';
import 'package:finmind/presentation/bloc/spending_pattern/spending_pattern_cubit.dart';
import 'package:finmind/presentation/bloc/spending_pattern/spending_pattern_state.dart';
import 'package:finmind/presentation/choses_mode/pages/tambah_pengeluaran_page.dart';

class PolaKonsumsiPage extends StatefulWidget {
  const PolaKonsumsiPage({super.key});
  @override
  State<PolaKonsumsiPage> createState() => _PolaKonsumsiPageState();
}

class _PolaKonsumsiPageState extends State<PolaKonsumsiPage> {
  int? _selectedDay;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<SpendingPatternCubit>().load(DatePeriod.currentApiMonth());
      }
    });
  }

  Future<void> _selectMonth(String selected) async {
    final now = DateTime.now();
    var year = int.parse(selected.substring(0, 4));
    final month = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: StatefulBuilder(
          builder: (context, update) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Tahun sebelumnya',
                      onPressed: year > 2000
                          ? () => update(() => year--)
                          : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Text(
                        'Pilih bulan · $year',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tahun berikutnya',
                      onPressed: year < now.year
                          ? () => update(() => year++)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                GridView.count(
                  shrinkWrap: true,
                  crossAxisCount: 3,
                  childAspectRatio: 2.1,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  physics: const NeverScrollableScrollPhysics(),
                  children: List.generate(12, (index) {
                    final value = DatePeriod.toApiMonth(
                      DateTime(year, index + 1),
                    );
                    return OutlinedButton(
                      onPressed: year == now.year && index + 1 > now.month
                          ? null
                          : () => Navigator.pop(context, value),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: value == selected
                            ? AppColors.primarySoft
                            : null,
                      ),
                      child: Text(
                        DatePeriod.monthLabel(value).split(' ').first,
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!mounted || month == null) return;
    setState(() => _selectedDay = null);
    await context.read<SpendingPatternCubit>().load(month);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: const FinMindAppBar.subPage(
      title: 'Pola Konsumsi',
      pageIcon: Icons.bar_chart_rounded,
    ),
    body: SafeArea(
      child: BlocBuilder<SpendingPatternCubit, SpendingPatternState>(
        builder: (context, state) {
          final month = state.month ?? DatePeriod.currentApiMonth();
          final data = state.data;
          return RefreshIndicator(
            onRefresh: () =>
                context.read<SpendingPatternCubit>().load(month, refresh: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                AppConstants.responsiveHorizontalPadding(
                  MediaQuery.sizeOf(context).width,
                ),
                8,
                AppConstants.responsiveHorizontalPadding(
                  MediaQuery.sizeOf(context).width,
                ),
                AppConstants.bottomScrollPadding,
              ),
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Analisis pengeluaran aktual',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      key: const ValueKey('spending-month-picker'),
                      onPressed: () => _selectMonth(month),
                      icon: const Icon(Icons.calendar_month_rounded, size: 16),
                      label: Text(DatePeriod.monthLabel(month)),
                    ),
                  ],
                ),
                if (state.loading && data != null)
                  const LinearProgressIndicator(minHeight: 2),
                const SizedBox(height: 12),
                if (state.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: StateView.error(
                      message: state.error!.message,
                      onRetry: () => context.read<SpendingPatternCubit>().load(
                        month,
                        refresh: true,
                      ),
                      compact: true,
                    ),
                  ),
                if (data == null && state.error == null)
                  const StateView.loading(title: 'Memuat pola pengeluaran')
                else if (data != null && data.count == 0)
                  StateView.empty(
                    title: 'Belum ada pengeluaran pada periode ini',
                    message: data.hasHistory
                        ? 'Pilih bulan lain atau catat pengeluaran Anda.'
                        : 'Mulai mencatat pengeluaran untuk melihat pola transaksi Anda.',
                    actionLabel: 'Catat pengeluaran',
                    onAction: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const TambahPengeluaranPage(),
                      ),
                    ),
                  )
                else if (data != null)
                  ..._content(data),
              ],
            ),
          );
        },
      ),
    ),
  );

  List<Widget> _content(SpendingPattern data) => [
    MetricCard(
      label: 'Total pengeluaran',
      value: formatRupiah(data.total),
      icon: Icons.account_balance_wallet_outlined,
      subtitle:
          '${data.count} transaksi · Rata-rata ${formatRupiah(data.average)} / transaksi',
    ),
    const SizedBox(height: 12),
    if (!data.sufficient) ...[
      const StateView.info(
        title: 'Data masih terbatas',
        compact: true,
        message: 'Statistik tersedia, tetapi minimal 10 transaksi dianjurkan untuk membaca pola.',
      ),
      const SizedBox(height: 12),
    ],
    _panel(
      'Pola waktu pengeluaran',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _selectedDay != null && _selectedDay! < data.weekdays.length
                ? '${data.weekdays[_selectedDay!].label}: ${formatRupiah(data.weekdays[_selectedDay!].total)} · ${data.weekdays[_selectedDay!].count} transaksi'
                : 'Total Rupiah per hari dalam seminggu · Ketuk batang',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final maxTotal = data.weekdays.fold<double>(
                0,
                (value, day) => math.max(value, day.total),
              );
              return SizedBox(
                height: 170,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(data.weekdays.length, (index) {
                    final day = data.weekdays[index];
                    return Expanded(
                      child: Semantics(
                        button: true,
                        label:
                            '${day.label}, ${formatRupiah(day.total)}, ${day.count} transaksi',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => setState(() => _selectedDay = index),
                          child: Tooltip(
                            message:
                                '${formatRupiah(day.total)} · ${day.count} transaksi',
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  curve: Curves.easeOut,
                                  width: math.min(
                                    28,
                                    constraints.maxWidth / 12,
                                  ),
                                  height: maxTotal > 0
                                      ? (day.total / maxTotal) * 138
                                      : 0,
                                  decoration: BoxDecoration(
                                    color: _selectedDay == index
                                        ? AppColors.primaryDark
                                        : AppColors.primary,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  day.label,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(height: 6),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              );
            },
          ),
        ],
      ),
    ),
    const SizedBox(height: 16),
    _panel(
      'Distribusi rentang nominal',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Panjang batang menunjukkan porsi nominal pengeluaran.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 14),
          ...data.buckets.map(
            (bucket) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bucket.label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: (bucket.amountShare / 100).clamp(0, 1),
                      minHeight: 8,
                      backgroundColor: AppColors.surfaceSecondary,
                      color: _bucketColor(bucket.key),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${formatRupiah(bucket.total)} · ${bucket.amountShare.toStringAsFixed(1)}% nominal',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
    const SizedBox(height: 16),
    Row(
      children: [
        const Expanded(
          child: Text(
            'Kelompok Pengeluaran',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ),
        PillTag(
          label: '${data.count} transaksi',
          variant: PillTagVariant.info,
          fontSize: 10.5,
        ),
      ],
    ),
    const SizedBox(height: 12),
    ...data.buckets.map(
      (bucket) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _panel(
          bucket.label,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                bucket.max == null
                    ? '> ${formatRupiah(bucket.min)}'
                    : '${bucket.min == 0 ? '≤' : '> ${formatRupiah(bucket.min)} s.d.'} ${formatRupiah(bucket.max!)}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${bucket.count} transaksi · ${bucket.countShare.toStringAsFixed(1)}% jumlah transaksi',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Rata-rata ${formatRupiah(bucket.average)} · ${bucket.frequency.toStringAsFixed(1)}x / minggu',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              if (bucket.categories.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  bucket.categories.join(' · '),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
    if (data.topCategory != null) ...[
      _panel(
        'Kategori terbesar',
        Text(
          data.topCategory!,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      const SizedBox(height: 12),
    ],
    _panel(
      'Perbandingan periode',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            data.comparisonLabel,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            data.changePercent == null
                ? 'Belum ada data pembanding.'
                : '${data.changePercent! >= 0 ? 'Naik' : 'Turun'} ${data.changePercent!.abs().toStringAsFixed(1)}% · Pembanding ${formatRupiah(data.previousTotal)}',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
    const SizedBox(height: 16),
    ...data.indicators
        .where((item) => item.code != 'LOW_SAMPLE')
        .take(3)
        .map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InsightCard(
              title: item.title,
              description: item.description,
              badgeLabel: 'DARI TRANSAKSI',
              badgeVariant: item.severity == 'alert'
                  ? PillTagVariant.warning
                  : PillTagVariant.info,
              isHighlightedSurface: true,
            ),
          ),
        ),
    if (data.outliers.isNotEmpty)
      _panel(
        'Transaksi dengan nominal tidak biasa',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Berdasarkan sebaran nominal (IQR), bukan penilaian kebiasaan belanja.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            ...data.outliers.map(
              (item) => Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  '${item.category} · ${item.date}\n${formatRupiah(item.amount)}',
                  style: const TextStyle(color: AppColors.textPrimary),
                ),
              ),
            ),
          ],
        ),
      ),
    const SizedBox(height: 12),
    const Text(
      'Analisis statistik deskriptif dari transaksi pengeluaran pada periode terpilih.',
      style: TextStyle(color: AppColors.textMuted, fontSize: 11),
    ),
  ];

  Color _bucketColor(String key) => switch (key) {
    'mikro' => AppColors.primary,
    'menengah' => AppColors.info,
    _ => AppColors.warning,
  };

  Widget _panel(String title, Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.cardBorder),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.05),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );
}
