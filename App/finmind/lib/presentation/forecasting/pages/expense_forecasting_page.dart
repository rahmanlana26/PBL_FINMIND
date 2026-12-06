import 'package:flutter/material.dart';
import 'package:finmind/common/widgets/cards/insight_card.dart';
import 'package:finmind/common/widgets/cards/metric_card.dart';
import 'package:finmind/common/widgets/charts/forecast_line_chart.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/common/widgets/scaffold_with_navbar.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/presentation/forecasting/data/forecast_dummy.dart';
import 'package:finmind/presentation/forecasting/widgets/daily_forecast_card.dart';

/// Halaman Expense Forecasting untuk menampilkan prediksi pengeluaran 7 hari ke depan.
class ExpenseForecastingPage extends StatelessWidget {
  const ExpenseForecastingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppConstants.responsiveHorizontalPadding(
      MediaQuery.sizeOf(context).width,
    );
    final items = ForecastDummyData.items;

    return ScaffoldWithNavBar(
      currentIndex: 3, // Bagian dari tab Wawasan
      backgroundColor: AppColors.background,
      appBar: const FinMindAppBar.subPage(
        title: 'Expense Forecasting',
        pageIcon: Icons.auto_graph_rounded,
      ),
      body: ListView(
        physics: const ClampingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          horizontalPad,
          12,
          horizontalPad,
          AppConstants.bottomScrollPadding,
        ),
        children: [
          // a) Forecast Summary
          _buildForecastSummary(),
          const SizedBox(height: 18),

          // b) Forecast Chart
          _buildForecastChartSection(items),
          const SizedBox(height: 18),

          // d) Forecast Insight
          _buildForecastInsight(),
          const SizedBox(height: 20),

          // c) Daily Forecast
          _buildDailyForecastHeader(items.length),
          const SizedBox(height: 10),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: DailyForecastCard(item: item),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForecastSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  ForecastDummyData.periodLabel,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const PillTag(
                label: 'Estimasi',
                variant: PillTagVariant.info,
                icon: Icons.info_outline_rounded,
                fontSize: 10,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: MetricCard(
                  compact: true,
                  label: 'Total Prediksi 7 Hari',
                  value: formatRupiah(ForecastDummyData.totalPredicted),
                  icon: Icons.account_balance_wallet_outlined,
                  iconColor: AppColors.primary,
                  iconBackgroundColor: AppColors.lightBlueBackground,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: MetricCard(
                  compact: true,
                  label: 'Rata-rata / Hari',
                  value: formatRupiah(ForecastDummyData.averageDaily),
                  icon: Icons.today_rounded,
                  iconColor: AppColors.primaryDark,
                  iconBackgroundColor: AppColors.surfaceSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.lightBlueBackground,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.blueBorder),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.auto_awesome_outlined,
                  size: 16,
                  color: AppColors.primary,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ForecastDummyData.estimationNotice,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textPrimary,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForecastChartSection(List<DailyForecastItem> items) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Grafik Aktual vs Prediksi',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Perbandingan pengeluaran harian minggu ini',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          ForecastLineChart(items: items),
        ],
      ),
    );
  }

  Widget _buildForecastInsight() {
    return const InsightCard(
      title: ForecastDummyData.insightTitle,
      subtitle: 'Analisis Tren 7 Hari',
      description: ForecastDummyData.insightDescription,
      icon: Icons.trending_down_rounded,
      accentColor: AppColors.success,
      iconBackgroundColor: AppColors.successLight,
      badgeLabel: ForecastDummyData.trendSummary,
      badgeVariant: PillTagVariant.success,
      isHighlightedSurface: true,
    );
  }

  Widget _buildDailyForecastHeader(int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Prediksi Harian (Senin – Minggu)',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        PillTag(
          label: '$count Hari',
          variant: PillTagVariant.neutral,
          fontSize: 10.5,
        ),
      ],
    );
  }
}
