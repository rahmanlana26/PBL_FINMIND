import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:finmind/common/widgets/button/basic_app_button.dart';
import 'package:finmind/common/widgets/cards/insight_card.dart';
import 'package:finmind/common/widgets/cards/metric_card.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/common/widgets/scaffold_with_navbar.dart';
import 'package:finmind/common/widgets/state_view.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/formatters.dart';

/// Halaman pratinjau seluruh fondasi UI dan komponen reusable FinMind.
/// Berguna untuk pengecekan visual dan dokumentasi screenshot.
class UiPreviewPage extends StatefulWidget {
  const UiPreviewPage({super.key});

  @override
  State<UiPreviewPage> createState() => _UiPreviewPageState();
}

class _UiPreviewPageState extends State<UiPreviewPage> {
  int _previewNavIndex = 0;
  bool _isApplied = false;
  bool _isButtonLoading = false;
  bool _useSubPageAppBar = false;

  @override
  Widget build(BuildContext context) {
    final sampleDate = DateTime(2024, 10, 24);

    return ScaffoldWithNavBar(
      currentIndex: _previewNavIndex,
      onTabSelected: (index) {
        setState(() => _previewNavIndex = index);
      },
      appBar: _useSubPageAppBar
          ? FinMindAppBar.subPage(
              title: 'Mode Sub-Page / Form',
              pageIcon: Icons.palette_outlined,
              onBackTap: () => setState(() => _useSubPageAppBar = false),
            )
          : FinMindAppBar(
              badgeText: AppConstants.defaultSemesterBadge,
              hasUnreadNotification: true,
              onNotificationTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Contoh aksi notifikasi FinMindAppBar.'),
                  ),
                );
              },
            ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppConstants.responsiveHorizontalPadding(
            MediaQuery.sizeOf(context).width,
          ),
          12,
          AppConstants.responsiveHorizontalPadding(
            MediaQuery.sizeOf(context).width,
          ),
          AppConstants.bottomScrollPadding,
        ),
        children: [
          _buildSectionTitle('1. AppBar & Warna Utama'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _colorChip('Primary', AppColors.primary),
              _colorChip('Dark Navy', AppColors.primaryDark),
              _colorChip('Light Blue', AppColors.primaryLight),
              _colorChip('Success', AppColors.success),
              _colorChip('Warning', AppColors.warning),
              _colorChip('Danger', AppColors.danger),
            ],
          ),
          const SizedBox(height: 10),
          BasicAppButton(
            title: _useSubPageAppBar
                ? 'Kembali ke AppBar Utama'
                : 'Preview AppBar Mode Sub-Page',
            height: 42,
            isOutlined: true,
            icon: Icons.swap_horiz_rounded,
            onPressed: () {
              setState(() => _useSubPageAppBar = !_useSubPageAppBar);
            },
          ),
          const SizedBox(height: 22),

          _buildSectionTitle('2. Formatter Rupiah & Tanggal (intl id_ID)'),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _formatterRow('formatRupiah(2450000)', formatRupiah(2450000)),
                  const Divider(height: 16),
                  _formatterRow(
                    'showPlusSign: true',
                    formatRupiah(3800000, showPlusSign: true),
                  ),
                  const Divider(height: 16),
                  _formatterRow('Negatif', formatRupiah(-35000)),
                  const Divider(height: 16),
                  _formatterRow(
                    'formatTanggal (pendek)',
                    formatTanggal(sampleDate),
                  ),
                  const Divider(height: 16),
                  _formatterRow(
                    'formatTanggal (lengkap)',
                    formatTanggal(
                      DateTime(2024, 10, 23),
                      pattern: 'd MMMM yyyy',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),

          _buildSectionTitle('3. BasicAppButton & Input Theme'),
          const SizedBox(height: 8),
          const TextField(
            decoration: InputDecoration(
              hintText: 'Contoh Input Rounded FinMind',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 12),
          BasicAppButton(
            title: 'Simpan Pemasukan',
            icon: Icons.check_circle_outline,
            onPressed: () {
              setState(() => _isButtonLoading = !_isButtonLoading);
            },
          ),
          const SizedBox(height: 10),
          BasicAppButton(
            title: 'Mulai Sekarang (Pill)',
            isPill: true,
            icon: Icons.arrow_forward_rounded,
            iconAfterText: true,
            onPressed: () {},
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: BasicAppButton(
                  title: 'Outlined',
                  isOutlined: true,
                  height: 46,
                  onPressed: () {},
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: BasicAppButton(
                  title: 'Loading',
                  isLoading: _isButtonLoading,
                  height: 46,
                  onPressed: () {
                    setState(() => _isButtonLoading = !_isButtonLoading);
                  },
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: BasicAppButton(
                  title: 'Disabled',
                  height: 46,
                  onPressed: null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),

          _buildSectionTitle('4. PillTag & Kategori Terpusat'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              PillTag(
                label: 'Aman',
                variant: PillTagVariant.success,
                showDot: true,
              ),
              PillTag(
                label: 'Prioritas Tinggi',
                variant: PillTagVariant.danger,
              ),
              PillTag(label: 'Rekomendasi Hemat', variant: PillTagVariant.info),
              PillTag(label: 'Peluang Nabung', variant: PillTagVariant.primary),
              PillTag(
                label: 'Turun -13%',
                variant: PillTagVariant.success,
                icon: Icons.trending_down_rounded,
              ),
              PillTag(
                label: 'Naik +10%',
                variant: PillTagVariant.warning,
                icon: Icons.trending_up_rounded,
              ),
              PillTag(label: 'Tetap 0%', variant: PillTagVariant.neutral),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...AppConstants.incomeCategories
                  .take(3)
                  .map((c) => PillTag.fromCategory(c, showIcon: true)),
              ...AppConstants.expenseCategories
                  .take(4)
                  .map((c) => PillTag.fromCategory(c, showIcon: true)),
            ],
          ),
          const SizedBox(height: 22),

          _buildSectionTitle('5. MetricCard & Grafik fl_chart'),
          const SizedBox(height: 8),
          MetricCard(
            label: 'Total Saldo Tersedia',
            value: formatRupiah(2450000),
            icon: Icons.account_balance_wallet_outlined,
            deltaLabel: 'Hemat -25%',
            deltaVariant: PillTagVariant.success,
            deltaIcon: Icons.trending_down_rounded,
            subtitle: 'Periode aktif: ${formatTanggal(sampleDate)}',
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: MetricCard(
                  compact: true,
                  label: 'Potensi Hemat',
                  value: formatRupiah(195000),
                  icon: Icons.savings_outlined,
                  iconColor: AppColors.stepIndicator,
                  deltaLabel: '+12%/bln',
                  deltaVariant: PillTagVariant.info,
                  subtitle: 'Target bulan ini',
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: MetricCard(
                  compact: true,
                  label: 'Skor Kesehatan',
                  value: '82/100',
                  icon: Icons.shield_outlined,
                  iconColor: AppColors.successDark,
                  iconBackgroundColor: AppColors.successLight,
                  deltaLabel: 'Aman',
                  deltaVariant: PillTagVariant.success,
                  subtitle: '4 dari 5 terpenuhi',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SizedBox(
                height: 110,
                child: LineChart(
                  LineChartData(
                    gridData: const FlGridData(show: false),
                    titlesData: const FlTitlesData(show: false),
                    borderData: FlBorderData(show: false),
                    lineBarsData: [
                      LineChartBarData(
                        isCurved: true,
                        color: AppColors.primary,
                        barWidth: 3,
                        dotData: const FlDotData(show: true),
                        belowBarData: BarAreaData(
                          show: true,
                          color: AppColors.primaryLight.withValues(alpha: 0.14),
                        ),
                        spots: const [
                          FlSpot(0, 2.2),
                          FlSpot(1, 2.8),
                          FlSpot(2, 2.1),
                          FlSpot(3, 3.4),
                          FlSpot(4, 3.1),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),

          _buildSectionTitle('6. InsightCard'),
          const SizedBox(height: 8),
          const InsightCard(
            isHighlightedSurface: true,
            title: 'Wawasan FinMind',
            description: 'Pola konsumsi didominasi kebutuhan pokok harian. Jaga batas makan siang agar cadangan darurat tetap aman.',
            badgeLabel: 'ML COACH',
            badgeVariant: PillTagVariant.primary,
          ),
          const SizedBox(height: 10),
          InsightCard(
            title: 'Optimalkan Belanja Makan Siang',
            subtitle: 'Evaluasi Mingguan Pos Konsumsi',
            description: 'Beban anggaran makan minggu ke-3 mencapai 77%. Terapkan batas harian untuk berhemat.',
            badgeLabel: 'Prioritas Tinggi',
            badgeVariant: PillTagVariant.danger,
            highlightText: 'Hemat Rp 120.000/mgg',
            icon: Icons.lunch_dining_outlined,
            actionLabel: 'Terapkan Batas Harian Rp 25.000',
            actionIcon: Icons.lock_outline,
            isActionApplied: _isApplied,
            onActionPressed: () {
              setState(() => _isApplied = !_isApplied);
            },
          ),
          const SizedBox(height: 22),

          _buildSectionTitle('7. StateView (Loading, Empty, Error, Info)'),
          const SizedBox(height: 8),
          const StateView.loading(compact: true),
          const SizedBox(height: 10),
          const StateView.empty(compact: true),
          const SizedBox(height: 10),
          StateView.error(
            compact: true,
            onRetry: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Mencoba memuat ulang data...')),
              );
            },
          ),
          const SizedBox(height: 10),
          const StateView.info(compact: true),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _colorChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _formatterRow(String label, String output) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          output,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
