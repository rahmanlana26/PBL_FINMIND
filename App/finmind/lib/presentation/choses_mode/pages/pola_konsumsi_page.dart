import 'package:flutter/material.dart';
import 'package:finmind/common/widgets/button/basic_app_button.dart';
import 'package:finmind/common/widgets/cards/insight_card.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/formatters.dart';

// ─────────────────────────── Model ───────────────────────────

class KlasterModel {
  const KlasterModel({
    required this.nama,
    required this.deskripsi,
    required this.persentase,
    required this.centroidRange,
    required this.intensitas,
    required this.intensitasBulan,
    required this.komponen,
    required this.category,
    required this.warna,
    required this.warnaLight,
  });

  final String nama;
  final String deskripsi;
  final String persentase;
  final String centroidRange;
  final String intensitas;
  final String intensitasBulan;
  final List<String> komponen;
  final CategoryItem category;
  final Color warna;
  final Color warnaLight;
}

// ─────────────────────────── Page ───────────────────────────

class PolaKonsumsiPage extends StatefulWidget {
  const PolaKonsumsiPage({super.key});

  @override
  State<PolaKonsumsiPage> createState() => _PolaKonsumsiPageState();
}

class _PolaKonsumsiPageState extends State<PolaKonsumsiPage> {
  static final _klasterData = [
    KlasterModel(
      nama: 'Klaster 1: Esensial Harian',
      deskripsi: 'Frekuensi Tinggi • Nilai Mikro',
      persentase: '48% Vol',
      centroidRange: '${formatRupiah(15000)} – ${formatRupiah(25000)}',
      intensitas: '22–28x',
      intensitasBulan: 'bulan',
      komponen: const [
        'Makan Warteg',
        'Air Galon',
        'Fotokopi Materi',
        'Parkir Kampus',
      ],
      category: AppConstants.catMakanan,
      warna: AppConstants.catMakanan.color,
      warnaLight: AppConstants.catMakanan.backgroundColor,
    ),
    KlasterModel(
      nama: 'Klaster 2: Kebutuhan Berkala',
      deskripsi: 'Frekuensi Sedang • Nilai Menengah',
      persentase: '32% Vol',
      centroidRange: '${formatRupiah(50000)} – ${formatRupiah(120000)}',
      intensitas: '6–10x',
      intensitasBulan: 'bulan',
      komponen: const ['Buku Diktat', 'Paket Data Internet', 'Bensin Motor'],
      category: AppConstants.catKuliah,
      warna: const Color(0xFF7C3AED),
      warnaLight: const Color(0xFFEDE9FE),
    ),
    KlasterModel(
      nama: 'Klaster 3: Impulsif & Sosial',
      deskripsi: 'Frekuensi Rendah • Nilai Tinggi',
      persentase: '20% Vol',
      centroidRange: '> ${formatRupiah(100000)}',
      intensitas: '2–4x',
      intensitasBulan: 'bulan',
      komponen: const ['Kafe Premium', 'Jajan Pesan Antar', 'Tiket Bioskop'],
      category: AppConstants.catHiburan,
      warna: const Color(0xFFEA580C),
      warnaLight: const Color(0xFFFFF7ED),
    ),
  ];

  static final _distribusi = [
    _DistribusiItem(formatRupiah(1176000), AppConstants.catMakanan.color, 0.51),
    _DistribusiItem(formatRupiah(784000), const Color(0xFF7C3AED), 0.34),
    _DistribusiItem(formatRupiah(490000), const Color(0xFFEA580C), 0.21),
  ];

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppConstants.responsiveHorizontalPadding(
      MediaQuery.sizeOf(context).width,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const FinMindAppBar.subPage(
        title: 'Pola Konsumsi',
        pageIcon: Icons.bubble_chart_rounded,
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            horizontalPad,
            8,
            horizontalPad,
            AppConstants.bottomScrollPadding,
          ),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: const [
                Expanded(
                  child: Text(
                    'Klasterisasi Pola Konsumsi Mahasiswa (K-Means AI)',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                SizedBox(width: 8),
                PillTag(
                  label: AppConstants.currentMonthPeriodLabel,
                  icon: Icons.calendar_month_rounded,
                  variant: PillTagVariant.info,
                  fontSize: 11,
                  iconSize: 13,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _PetaSebaranCard(),
            const SizedBox(height: 16),
            _DistribusiBebanCard(distribusi: _distribusi),
            const SizedBox(height: 20),
            _DaftarKlasterHeader(),
            const SizedBox(height: 12),
            ..._klasterData.map((k) => _KlasterCard(klaster: k)),
            const SizedBox(height: 6),
            const InsightCard(
              isHighlightedSurface: true,
              badgeLabel: 'K-MEANS AI',
              badgeVariant: PillTagVariant.primary,
              title: 'Wawasan FinMind',
              description: 'Pola belanja Anda didominasi kebutuhan pokok harian (48%). Tekan frekuensi transaksi di Klaster 3 di minggu akhir sebelum ujian untuk menjaga cadangan darurat tetap aman.',
              icon: Icons.lightbulb_rounded,
            ),
            const SizedBox(height: 18),
            BasicAppButton(
              title: 'Sesuaikan Parameter Klasterisasi',
              isOutlined: true,
              icon: Icons.tune_rounded,
              iconSize: 18,
              height: 50,
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Fitur sesuaikan parameter segera hadir.'),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────── Distribusi Model ───────────────────────────

class _DistribusiItem {
  const _DistribusiItem(this.label, this.warna, this.nilai);

  final String label;
  final Color warna;
  final double nilai;
}

// ─────────────────────────── Peta Sebaran Card ───────────────────────────

class _PetaSebaranCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Peta Sebaran Transaksi',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        '3 Klaster Pola Belanja Teridentifikasi',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _BadgeIterasi(),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Nominal (Y) vs Frekuensi (X)',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.textMuted, fontSize: 10),
                  ),
                ),
                SizedBox(width: 8),
                Text(
                  'K-Means: k=3',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 10),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 205,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: _KMeansScatterChart(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                _LegendDot(
                  warna: AppConstants.catMakanan.color,
                  label: 'C1: Harian (48%)',
                ),
                const _LegendDot(
                  warna: Color(0xFF7C3AED),
                  label: 'C2: Berkala (32%)',
                ),
                const _LegendDot(
                  warna: Color(0xFFEA580C),
                  label: 'C3: Sosial (20%)',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeIterasi extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Column(
        children: [
          Text(
            'Iterasi',
            style: TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            'Optimal',
            style: TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.warna, required this.label});

  final Color warna;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 10.5,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────── K-Means Scatter Chart ───────────────────────────

class _KMeansScatterChart extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ScatterPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _ScatterPainter extends CustomPainter {
  static const _clusters = [
    [0.12, 0.85, 0],
    [0.18, 0.80, 0],
    [0.14, 0.78, 0],
    [0.20, 0.82, 0],
    [0.10, 0.88, 0],
    [0.16, 0.75, 0],
    [0.22, 0.86, 0],
    [0.08, 0.90, 0],
    [0.25, 0.60, 1],
    [0.30, 0.55, 1],
    [0.28, 0.58, 1],
    [0.32, 0.52, 1],
    [0.26, 0.62, 1],
    [0.34, 0.50, 1],
    [0.70, 0.25, 2],
    [0.78, 0.18, 2],
    [0.75, 0.22, 2],
    [0.82, 0.15, 2],
    [0.68, 0.28, 2],
  ];

  static final _colors = [
    AppConstants.catMakanan.color,
    const Color(0xFF7C3AED),
    const Color(0xFFEA580C),
  ];

  static const _centroidLabels = ['Centroid C1', 'Centroid C2', 'Centroid C3'];

  @override
  void paint(Canvas canvas, Size size) {
    const double leftPad = 32;
    const double bottomPad = 20;
    const double topPad = 10;
    const double rightPad = 8;

    final plotW = size.width - leftPad - rightPad;
    final plotH = size.height - topPad - bottomPad;
    if (plotW <= 0 || plotH <= 0) return;

    Offset toPlot(double xr, double yr) =>
        Offset(leftPad + xr * plotW, topPad + yr * plotH);

    // Draw axes
    final axisPaint = Paint()
      ..color = AppColors.cardBorder
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(leftPad, topPad + plotH),
      Offset(leftPad + plotW, topPad + plotH),
      axisPaint,
    );
    canvas.drawLine(
      const Offset(leftPad, topPad),
      Offset(leftPad, topPad + plotH),
      axisPaint,
    );

    // Grid lines
    final gridPaint = Paint()
      ..color = AppColors.cardBorder.withValues(alpha: 0.6)
      ..strokeWidth = 0.6;
    for (int i = 1; i <= 4; i++) {
      final y = topPad + plotH * (1 - i / 4);
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(leftPad + plotW, y),
        gridPaint,
      );
    }

    // Clusters ellipses
    final ellipseColors = [
      _colors[0].withValues(alpha: 0.08),
      _colors[1].withValues(alpha: 0.08),
      _colors[2].withValues(alpha: 0.08),
    ];
    final ellipseBorderColors = [
      _colors[0].withValues(alpha: 0.28),
      _colors[1].withValues(alpha: 0.28),
      _colors[2].withValues(alpha: 0.28),
    ];

    final ellipseRects = [
      Rect.fromCenter(
        center: toPlot(0.16, 0.82),
        width: plotW * 0.24,
        height: plotH * 0.26,
      ),
      Rect.fromCenter(
        center: toPlot(0.30, 0.56),
        width: plotW * 0.20,
        height: plotH * 0.22,
      ),
      Rect.fromCenter(
        center: toPlot(0.75, 0.22),
        width: plotW * 0.24,
        height: plotH * 0.22,
      ),
    ];

    for (int i = 0; i < 3; i++) {
      canvas.drawOval(ellipseRects[i], Paint()..color = ellipseColors[i]);
      canvas.drawOval(
        ellipseRects[i],
        Paint()
          ..color = ellipseBorderColors[i]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    // Centroid labels
    final centroidCenters = [
      toPlot(0.16, 0.64),
      toPlot(0.30, 0.40),
      toPlot(0.75, 0.06),
    ];
    for (int i = 0; i < 3; i++) {
      final tp = TextPainter(
        text: TextSpan(
          text: _centroidLabels[i],
          style: TextStyle(
            color: _colors[i],
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        centroidCenters[i].translate(-tp.width / 2, -tp.height / 2),
      );
    }

    // Scatter dots
    for (final p in _clusters) {
      final pt = toPlot(p[0].toDouble(), p[1].toDouble());
      final c = _colors[p[2].toInt()];
      canvas.drawCircle(pt, 4, Paint()..color = c.withValues(alpha: 0.9));
      canvas.drawCircle(
        pt,
        4,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    }

    // Axis labels
    const axisStyle = TextStyle(color: AppColors.textMuted, fontSize: 9);
    for (int i = 1; i <= 4; i++) {
      final xLabel = '${i * 10}x';
      final tp = TextPainter(
        text: TextSpan(text: xLabel, style: axisStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(leftPad + plotW * i / 4 - tp.width / 2, topPad + plotH + 4),
      );
    }

    const yLabels = ['10k', '25k', '50k', '75k'];
    for (int i = 0; i < yLabels.length; i++) {
      final tp = TextPainter(
        text: TextSpan(text: yLabels[i], style: axisStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          leftPad - tp.width - 5,
          topPad + plotH * (1 - (i + 1) / 4) - tp.height / 2,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─────────────────────────── Distribusi Beban ───────────────────────────

class _DistribusiBebanCard extends StatelessWidget {
  const _DistribusiBebanCard({required this.distribusi});

  final List<_DistribusiItem> distribusi;

  @override
  Widget build(BuildContext context) {
    return Container(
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
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Distribusi Beban Anggaran',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Total: ${formatRupiah(2450000)}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Row(
              children: distribusi.map((d) {
                return Expanded(
                  flex: (d.nilai * 100).round(),
                  child: Container(height: 14, color: d.warna),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: distribusi.map((d) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: d.warna,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    d.label,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── Daftar Klaster Header ───────────────────────────

class _DaftarKlasterHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(
          child: Text(
            'Daftar Hasil Klasterisasi',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ),
        SizedBox(width: 8),
        PillTag(
          label: 'Akurasi Siluet 0.74',
          variant: PillTagVariant.success,
          fontSize: 10.5,
        ),
      ],
    );
  }
}

// ─────────────────────────── Klaster Card ───────────────────────────

class _KlasterCard extends StatelessWidget {
  const _KlasterCard({required this.klaster});

  final KlasterModel klaster;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: klaster.warna.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: klaster.warnaLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  klaster.category.icon,
                  color: klaster.warna,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      klaster.nama,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${klaster.category.name} • ${klaster.deskripsi}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PillTag(
                label: klaster.persentase,
                backgroundColor: klaster.warnaLight,
                textColor: klaster.warna,
                fontSize: 10.5,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: AppColors.cardBorder, height: 1),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pusat Titik (Centroid)',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      klaster.centroidRange,
                      style: TextStyle(
                        color: klaster.warna,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Intensitas Transaksi',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 2),
                    RichText(
                      textAlign: TextAlign.end,
                      text: TextSpan(
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                        children: [
                          TextSpan(text: klaster.intensitas),
                          TextSpan(
                            text: ' / ${klaster.intensitasBulan}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Komponen',
            style: TextStyle(color: AppColors.textMuted, fontSize: 10),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: klaster.komponen.map((k) {
              return PillTag(
                label: k,
                backgroundColor: klaster.warnaLight,
                textColor: klaster.warna,
                borderColor: klaster.warna.withValues(alpha: 0.2),
                fontSize: 10.5,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
