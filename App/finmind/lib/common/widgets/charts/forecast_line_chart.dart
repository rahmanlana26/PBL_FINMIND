import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/presentation/forecasting/data/forecast_dummy.dart';

/// Grafik garis perbandingan pengeluaran aktual dan prediksi 7 hari berbasis `fl_chart`.
class ForecastLineChart extends StatelessWidget {
  const ForecastLineChart({
    super.key,
    required this.items,
  });

  final List<DailyForecastItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox(
        height: 180,
        child: Center(
          child: Text(
            'Data grafik prediksi belum tersedia.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
          ),
        ),
      );
    }

    final predictedSpots = <FlSpot>[];
    final actualSpots = <FlSpot>[];
    double maxY = 0;

    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      predictedSpots.add(FlSpot(i.toDouble(), item.predictedAmount));
      if (item.predictedAmount > maxY) maxY = item.predictedAmount;
      if (item.actualAmount != null) {
        actualSpots.add(FlSpot(i.toDouble(), item.actualAmount!));
        if (item.actualAmount! > maxY) maxY = item.actualAmount!;
      }
    }

    final chartMaxY = maxY <= 0 ? 100000.0 : (maxY * 1.25).ceilToDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Legend
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            _buildLegendItem(
              color: AppColors.primary,
              label: 'Prediksi (Estimasi)',
              isDashed: true,
            ),
            if (actualSpots.isNotEmpty)
              _buildLegendItem(
                color: AppColors.success,
                label: 'Aktual Pembanding',
                isDashed: false,
              ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 200,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: (items.length - 1).toDouble(),
              minY: 0,
              maxY: chartMaxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: chartMaxY / 4,
                getDrawingHorizontalLine: (value) => const FlLine(
                  color: AppColors.divider,
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 44,
                    interval: chartMaxY / 4,
                    getTitlesWidget: (value, meta) {
                      if (value == 0) {
                        return const Text(
                          '0',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 10,
                          ),
                        );
                      }
                      final thousands = (value / 1000).round();
                      return Text(
                        '${thousands}rb',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 10,
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: 1,
                    reservedSize: 26,
                    getTitlesWidget: (value, meta) {
                      final idx = value.round();
                      if (idx < 0 || idx >= items.length) {
                        return const SizedBox.shrink();
                      }
                      final shortDay = items[idx].dayName.substring(0, 3);
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          shortDay,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => AppColors.primaryDark,
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((spot) {
                      final isPredicted = spot.barIndex == 0;
                      final label = isPredicted ? 'Prediksi' : 'Aktual';
                      return LineTooltipItem(
                        '$label: ${formatRupiah(spot.y)}',
                        const TextStyle(
                          color: AppColors.textOnPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    }).toList();
                  },
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: predictedSpots,
                  isCurved: true,
                  color: AppColors.primary,
                  barWidth: 2.8,
                  dashArray: [6, 4],
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (spot, percent, bar, index) =>
                        FlDotCirclePainter(
                      radius: 3.5,
                      color: AppColors.primary,
                      strokeWidth: 1.5,
                      strokeColor: AppColors.surface,
                    ),
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    color: AppColors.primarySoft.withValues(alpha: 0.35),
                  ),
                ),
                if (actualSpots.isNotEmpty)
                  LineChartBarData(
                    spots: actualSpots,
                    isCurved: true,
                    color: AppColors.success,
                    barWidth: 2.8,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, bar, index) =>
                          FlDotCirclePainter(
                        radius: 4,
                        color: AppColors.success,
                        strokeWidth: 1.5,
                        strokeColor: AppColors.surface,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLegendItem({
    required Color color,
    required String label,
    required bool isDashed,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 3,
          decoration: BoxDecoration(
            color: isDashed ? Colors.transparent : color,
            borderRadius: BorderRadius.circular(2),
            border: isDashed ? Border.all(color: color, width: 1.5) : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
