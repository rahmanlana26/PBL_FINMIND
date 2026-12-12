import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/formatters.dart';

/// Grafik garis arus kas responsif yang membandingkan seri Pemasukan dan Pengeluaran.
class DashboardLineChart extends StatefulWidget {
  const DashboardLineChart({
    super.key,
    required this.labels,
    required this.incomeSeries,
    required this.expenseSeries,
    this.periodLabel = '',
    this.showIncomeSeries = true,
    this.incomeLabel = 'Pemasukan',
    this.expenseLabel = 'Pengeluaran',
    this.incomeColor = AppColors.stepIndicator,
    this.expenseColor = const Color(0xFFEF4444),
    this.height = 185,
  });

  /// Label sumbu X sesuai periode aktif (misal mingguan atau bulanan).
  final List<String> labels;

  /// Seri nilai Pemasukan yang berpasangan dengan [labels].
  final List<double> incomeSeries;

  /// Seri nilai Pengeluaran yang berpasangan dengan [labels].
  final List<double> expenseSeries;

  /// Keterangan periode aktif untuk konteks tampilan poin terpilih.
  final String periodLabel;

  /// Label legenda untuk seri Pemasukan.
  final String incomeLabel;

  /// Label legenda untuk seri Pengeluaran.
  final String expenseLabel;

  /// Warna garis dan penanda seri Pemasukan.
  final bool showIncomeSeries;
  final Color incomeColor;

  /// Warna garis dan penanda seri Pengeluaran.
  final Color expenseColor;

  /// Tinggi area kanvas grafik.
  final double height;

  @override
  State<DashboardLineChart> createState() => _DashboardLineChartState();
}

class _DashboardLineChartState extends State<DashboardLineChart> {
  static const double _leftPadding = 50.0;
  static const double _rightPadding = 14.0;
  int? _selectedIndex;

  int get _pointCount => math.min(
    widget.labels.length,
    math.min(widget.incomeSeries.length, widget.expenseSeries.length),
  );

  @override
  void didUpdateWidget(covariant DashboardLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    final count = _pointCount;
    if (count == 0) {
      _selectedIndex = null;
    } else if (_selectedIndex != null && _selectedIndex! >= count) {
      _selectedIndex = count - 1;
    } else if (oldWidget.labels != widget.labels ||
        oldWidget.periodLabel != widget.periodLabel) {
      _selectedIndex = count - 1;
    }
  }

  @override
  void initState() {
    super.initState();
    if (_pointCount > 0) {
      _selectedIndex = _pointCount - 1;
    }
  }

  void _handleTouch(Offset localPosition, double chartWidth) {
    final count = _pointCount;
    if (count <= 0) return;

    if (count == 1) {
      setState(() => _selectedIndex = 0);
      return;
    }

    final plotWidth = math.max(1.0, chartWidth - _leftPadding - _rightPadding);
    final clampedX = (localPosition.dx - _leftPadding).clamp(0.0, plotWidth);
    final ratio = clampedX / plotWidth;
    final nearestIndex = (ratio * (count - 1)).round().clamp(0, count - 1);

    if (_selectedIndex != nearestIndex) {
      setState(() => _selectedIndex = nearestIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = _pointCount;
    if (count == 0) {
      return Container(
        height: widget.height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: const Text(
          'Data grafik arus kas belum tersedia.',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      );
    }

    final activeIdx = (_selectedIndex ?? (count - 1)).clamp(0, count - 1);
    final activeLabel = widget.labels[activeIdx];
    final activeIncome = widget.incomeSeries[activeIdx];
    final activeExpense = widget.expenseSeries[activeIdx];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Legenda + badge periode
        Wrap(
          spacing: 14,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (widget.showIncomeSeries)
              _LegendDot(color: widget.incomeColor, label: widget.incomeLabel),
            _LegendDot(color: widget.expenseColor, label: widget.expenseLabel),
            if (widget.periodLabel.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.lightBlueBackground,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  widget.periodLabel,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.stepIndicator,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),

        // Ringkasan nilai titik yang sedang dipilih
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                activeLabel,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkNavy,
                ),
              ),
              if (widget.showIncomeSeries)
                Text(
                  '${widget.incomeLabel}: ${formatRupiah(activeIncome)}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: widget.incomeColor,
                  ),
                ),
              Text(
                '${widget.expenseLabel}: ${formatRupiah(activeExpense)}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: widget.expenseColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Kanvas CustomPaint grafik garis
        LayoutBuilder(
          builder: (context, constraints) {
            final chartWidth = constraints.maxWidth;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) =>
                  _handleTouch(details.localPosition, chartWidth),
              onHorizontalDragUpdate: (details) =>
                  _handleTouch(details.localPosition, chartWidth),
              child: SizedBox(
                width: chartWidth,
                height: widget.height,
                child: CustomPaint(
                  painter: _DashboardLineChartPainter(
                    showIncomeSeries: widget.showIncomeSeries,
                    labels: widget.labels.sublist(0, count),
                    incomeSeries: widget.incomeSeries.sublist(0, count),
                    expenseSeries: widget.expenseSeries.sublist(0, count),
                    incomeColor: widget.incomeColor,
                    expenseColor: widget.expenseColor,
                    selectedIndex: activeIdx,
                    leftPadding: _leftPadding,
                    rightPadding: _rightPadding,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _DashboardLineChartPainter extends CustomPainter {
  _DashboardLineChartPainter({
    required this.showIncomeSeries,
    required this.labels,
    required this.incomeSeries,
    required this.expenseSeries,
    required this.incomeColor,
    required this.expenseColor,
    required this.selectedIndex,
    required this.leftPadding,
    required this.rightPadding,
  });

  final List<String> labels;
  final List<double> incomeSeries;
  final List<double> expenseSeries;
  final bool showIncomeSeries;
  final Color incomeColor;
  final Color expenseColor;
  final int selectedIndex;
  final double leftPadding;
  final double rightPadding;

  static const double _topPadding = 12.0;
  static const double _bottomPadding = 24.0;

  @override
  void paint(Canvas canvas, Size size) {
    final count = labels.length;
    if (count == 0) return;

    final plotWidth = math.max(1.0, size.width - leftPadding - rightPadding);
    final plotHeight = math.max(
      1.0,
      size.height - _topPadding - _bottomPadding,
    );
    final bottomY = _topPadding + plotHeight;

    double maxVal = 0;
    for (int i = 0; i < count; i++) {
      maxVal = math.max(
        maxVal,
        showIncomeSeries
            ? math.max(incomeSeries[i], expenseSeries[i])
            : expenseSeries[i],
      );
    }
    final niceMax = _computeNiceMax(maxVal);

    _drawGridAndYAxis(canvas, size, plotWidth, plotHeight, bottomY, niceMax);

    final incomePoints = _buildPoints(
      values: incomeSeries,
      count: count,
      plotWidth: plotWidth,
      plotHeight: plotHeight,
      bottomY: bottomY,
      niceMax: niceMax,
    );
    final expensePoints = _buildPoints(
      values: expenseSeries,
      count: count,
      plotWidth: plotWidth,
      plotHeight: plotHeight,
      bottomY: bottomY,
      niceMax: niceMax,
    );

    _drawSelectedGuide(
      canvas: canvas,
      x: incomePoints[selectedIndex].dx,
      topY: _topPadding,
      bottomY: bottomY,
    );

    if (showIncomeSeries) {
      _drawSeries(
        canvas: canvas,
        points: incomePoints,
        color: incomeColor,
        bottomY: bottomY,
        topY: _topPadding,
        selectedIndex: selectedIndex,
      );
    }
    _drawSeries(
      canvas: canvas,
      points: expensePoints,
      color: expenseColor,
      bottomY: bottomY,
      topY: _topPadding,
      selectedIndex: selectedIndex,
    );

    _drawXAxisLabels(
      canvas: canvas,
      points: incomePoints,
      size: size,
      bottomY: bottomY,
    );
  }

  void _drawGridAndYAxis(
    Canvas canvas,
    Size size,
    double plotWidth,
    double plotHeight,
    double bottomY,
    double niceMax,
  ) {
    const int gridCount = 3;
    final gridPaint = Paint()
      ..color = AppColors.cardBorder
      ..strokeWidth = 1.0;

    for (int i = 0; i <= gridCount; i++) {
      final ratio = i / gridCount;
      final y = bottomY - (ratio * plotHeight);

      if (i == 0) {
        canvas.drawLine(
          Offset(leftPadding, y),
          Offset(leftPadding + plotWidth, y),
          gridPaint,
        );
      } else {
        _drawDashedHorizontalLine(
          canvas: canvas,
          startX: leftPadding,
          endX: leftPadding + plotWidth,
          y: y,
          paint: gridPaint,
        );
      }

      final tickValue = niceMax * ratio;
      final tickText = _formatCompactRupiah(tickValue);
      final tp = TextPainter(
        text: TextSpan(
          text: tickText,
          style: const TextStyle(
            fontSize: 9.5,
            color: AppColors.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: leftPadding - 6);

      tp.paint(canvas, Offset(leftPadding - 6 - tp.width, y - (tp.height / 2)));
    }
  }

  void _drawDashedHorizontalLine({
    required Canvas canvas,
    required double startX,
    required double endX,
    required double y,
    required Paint paint,
  }) {
    const double dashWidth = 4.0;
    const double dashSpace = 4.0;
    double currentX = startX;
    while (currentX < endX) {
      final nextX = math.min(currentX + dashWidth, endX);
      canvas.drawLine(Offset(currentX, y), Offset(nextX, y), paint);
      currentX += dashWidth + dashSpace;
    }
  }

  List<Offset> _buildPoints({
    required List<double> values,
    required int count,
    required double plotWidth,
    required double plotHeight,
    required double bottomY,
    required double niceMax,
  }) {
    final points = <Offset>[];
    for (int i = 0; i < count; i++) {
      final x = count == 1
          ? leftPadding + (plotWidth / 2)
          : leftPadding + (i / (count - 1)) * plotWidth;
      final clampedVal = values[i].clamp(0.0, niceMax);
      final y = bottomY - ((clampedVal / niceMax) * plotHeight);
      points.add(Offset(x, y));
    }
    return points;
  }

  void _drawSelectedGuide({
    required Canvas canvas,
    required double x,
    required double topY,
    required double bottomY,
  }) {
    final guidePaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.28)
      ..strokeWidth = 1.2;
    const double dashHeight = 4.0;
    const double dashSpace = 3.0;
    double y = topY;
    while (y < bottomY) {
      final nextY = math.min(y + dashHeight, bottomY);
      canvas.drawLine(Offset(x, y), Offset(x, nextY), guidePaint);
      y += dashHeight + dashSpace;
    }
  }

  void _drawSeries({
    required Canvas canvas,
    required List<Offset> points,
    required Color color,
    required double bottomY,
    required double topY,
    required int selectedIndex,
  }) {
    if (points.isEmpty) return;

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      final midX = (prev.dx + curr.dx) / 2;
      linePath.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
    }

    if (points.length > 1) {
      final fillPath = Path.from(linePath)
        ..lineTo(points.last.dx, bottomY)
        ..lineTo(points.first.dx, bottomY)
        ..close();

      final fillPaint = Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                color.withValues(alpha: 0.16),
                color.withValues(alpha: 0.0),
              ],
            ).createShader(
              Rect.fromLTRB(points.first.dx, topY, points.last.dx, bottomY),
            );
      canvas.drawPath(fillPath, fillPaint);
    }

    final strokePaint = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, strokePaint);

    final whiteFill = Paint()..color = Colors.white;
    final dotPaint = Paint()..color = color;

    for (int i = 0; i < points.length; i++) {
      final pt = points[i];
      final isSelected = i == selectedIndex;
      canvas.drawCircle(pt, isSelected ? 5.2 : 3.8, whiteFill);
      canvas.drawCircle(pt, isSelected ? 3.5 : 2.3, dotPaint);
    }
  }

  void _drawXAxisLabels({
    required Canvas canvas,
    required List<Offset> points,
    required Size size,
    required double bottomY,
  }) {
    final count = labels.length;
    final int step = count > 8 ? (count / 6).ceil() : 1;

    for (int i = 0; i < count; i++) {
      if (i % step != 0 && i != count - 1) continue;

      final isSelected = i == selectedIndex;
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            fontSize: 10,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? AppColors.darkNavy : AppColors.textSecondary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final rawX = points[i].dx - (tp.width / 2);
      final double minX = leftPadding - 4.0;
      final double maxX = math.max(minX, size.width - rightPadding - tp.width);
      final double clampedX = rawX.clamp(minX, maxX).toDouble();
      tp.paint(canvas, Offset(clampedX, bottomY + 6));
    }
  }

  double _computeNiceMax(double rawMax) {
    if (rawMax <= 0) return 300000;
    final padded = rawMax * 1.15;
    final exponent = (math.log(padded) / math.ln10).floor();
    final magnitude = math.pow(10, exponent).toDouble();
    final normalized = padded / magnitude;

    double niceFactor;
    if (normalized <= 1.2) {
      niceFactor = 1.2;
    } else if (normalized <= 1.5) {
      niceFactor = 1.5;
    } else if (normalized <= 2.0) {
      niceFactor = 2.0;
    } else if (normalized <= 3.0) {
      niceFactor = 3.0;
    } else if (normalized <= 4.5) {
      niceFactor = 4.5;
    } else if (normalized <= 6.0) {
      niceFactor = 6.0;
    } else if (normalized <= 9.0) {
      niceFactor = 9.0;
    } else {
      niceFactor = 12.0;
    }
    return niceFactor * magnitude;
  }

  @override
  bool shouldRepaint(covariant _DashboardLineChartPainter oldDelegate) {
    return oldDelegate.showIncomeSeries != showIncomeSeries ||
        oldDelegate.labels != labels ||
        oldDelegate.incomeSeries != incomeSeries ||
        oldDelegate.expenseSeries != expenseSeries ||
        oldDelegate.incomeColor != incomeColor ||
        oldDelegate.expenseColor != expenseColor ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}

String _formatCompactRupiah(double value) {
  if (value <= 0) return 'Rp 0';
  if (value >= 1000000) {
    final millions = value / 1000000;
    final formatted = (millions % 1 == 0)
        ? millions.toInt().toString()
        : millions.toStringAsFixed(1).replaceAll('.', ',');
    return 'Rp ${formatted}jt';
  }
  if (value >= 1000) {
    return 'Rp ${(value / 1000).round()}rb';
  }
  return 'Rp ${value.round()}';
}
