import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:finmind/common/widgets/cards/insight_card.dart';
import 'package:finmind/common/widgets/cards/metric_card.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/common/widgets/scaffold_with_navbar.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/presentation/forecasting/pages/expense_forecasting_page.dart';
import 'pola_konsumsi_page.dart';

class _RekomendasiItem {
  _RekomendasiItem({
    required this.judul,
    required this.subjudul,
    required this.category,
    required this.tag,
    required this.tagVariant,
    required this.descriptionSpan,
    required this.btnText,
    required this.btnIcon,
    required this.isPrimaryBtn,
    this.iconOverride,
    this.isApplied = false,
  });

  final String judul;
  final String subjudul;
  final CategoryItem category;
  final String tag;
  final PillTagVariant tagVariant;
  final InlineSpan descriptionSpan;
  final String btnText;
  final IconData btnIcon;
  final bool isPrimaryBtn;
  final IconData? iconOverride;
  bool isApplied;
}

class RekomendasiKeuanganPage extends StatefulWidget {
  const RekomendasiKeuanganPage({super.key});

  @override
  State<RekomendasiKeuanganPage> createState() =>
      _RekomendasiKeuanganPageState();
}

class _RekomendasiKeuanganPageState extends State<RekomendasiKeuanganPage> {
  static const int _currentIndex = 3; // Tab Wawasan aktif

  final List<_RekomendasiItem> _daftarRekomendasi = [
    _RekomendasiItem(
      judul: 'Optimalkan Belanja Makan Siang',
      subjudul: 'Evaluasi Mingguan Pos Konsumsi',
      category: AppConstants.catMakanan,
      tag: 'Prioritas Tinggi',
      tagVariant: PillTagVariant.danger,
      iconOverride: Icons.lunch_dining_outlined,
      descriptionSpan: TextSpan(
        children: [
          const TextSpan(text: 'Beban anggaran makan minggu ke-3 mencapai '),
          const TextSpan(
            text: '77%',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.danger,
            ),
          ),
          const TextSpan(
            text: '. Masak nasi sendiri di kos dapat menghemat hingga ',
          ),
          TextSpan(
            text: '${formatRupiah(120000)}/minggu',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDark,
            ),
          ),
          const TextSpan(text: '.'),
        ],
      ),
      btnText: 'Terapkan Batas Harian ${formatRupiah(25000)}',
      btnIcon: Icons.lock_outline,
      isPrimaryBtn: true,
    ),
    _RekomendasiItem(
      judul: 'Manfaatkan Fasilitas WiFi Kampus',
      subjudul: 'Optimalisasi Fasilitas Akademik',
      category: AppConstants.catKosTagihan,
      tag: 'Rekomendasi Hemat',
      tagVariant: PillTagVariant.info,
      iconOverride: Icons.wifi,
      descriptionSpan: TextSpan(
        children: [
          const TextSpan(text: 'Pengeluaran kuota internet mencapai '),
          TextSpan(
            text: formatRupiah(75000),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDark,
            ),
          ),
          const TextSpan(
            text:
                '. Unduh materi kuliah berkapasitas besar di perpustakaan atau lab kampus.',
          ),
        ],
      ),
      btnText: 'Ingatkan saat Tiba di Kampus',
      btnIcon: Icons.location_on_outlined,
      isPrimaryBtn: false,
    ),
    _RekomendasiItem(
      judul: 'Alokasi Dana Darurat Mingguan',
      subjudul: 'Ketahanan Finansial Saku',
      category: AppConstants.catDanaCadangan,
      tag: 'Peluang Nabung',
      tagVariant: PillTagVariant.primary,
      iconOverride: Icons.account_balance_wallet_outlined,
      descriptionSpan: TextSpan(
        children: [
          const TextSpan(text: 'Sisihkan '),
          TextSpan(
            text: '${formatRupiah(50000)}/minggu',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDark,
            ),
          ),
          const TextSpan(
            text:
                ' dari sisa uang saku ke dompet darurat sebelum akhir pekan agar tidak habis impulsif.',
          ),
        ],
      ),
      btnText: 'Buat Kantong Tabungan',
      btnIcon: Icons.add_circle_outline,
      isPrimaryBtn: true,
    ),
  ];

  void _handleAction(_RekomendasiItem item) {
    setState(() {
      item.isApplied = !item.isApplied;
    });

    final String pesan = item.isApplied
        ? 'Tindakan "${item.judul}" berhasil diterapkan!'
        : 'Tindakan "${item.judul}" dibatalkan.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(pesan),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppConstants.responsiveHorizontalPadding(
      MediaQuery.sizeOf(context).width,
    );

    return ScaffoldWithNavBar(
      currentIndex: _currentIndex,
      backgroundColor: AppColors.background,
      appBar: FinMindAppBar(
        badgeText: AppConstants.defaultSemesterBadge,
        hasUnreadNotification: true,
        onNotificationTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tidak ada pemberitahuan rekomendasi baru.'),
            ),
          );
        },
      ),
      body: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          scrollbars: false,
          dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse},
        ),
        child: ListView(
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            horizontalPad,
            8.0,
            horizontalPad,
            AppConstants.bottomScrollPadding,
          ),
          children: [
            // Header Judul Page
            const Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(Icons.auto_awesome, color: AppColors.primaryDark, size: 20),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Rekomendasi Keuangan',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Saran Cerdas Terpersonalisasi (Rule-Based Engine)',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),

            // Banner Akses Pola Konsumsi (K-Means AI)
            Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ExpenseForecastingPage(),
                  ),
                ),
                child: Ink(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lightBlueBackground,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.blueBorder),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.auto_graph_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Lihat Expense Forecasting (7 Hari)',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PolaKonsumsiPage(),
                  ),
                ),
                child: Ink(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryDark],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.bubble_chart_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pola Konsumsi (K-Means AI)',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              'Lihat klasterisasi belanja kamu',
                              style: TextStyle(
                                color: AppColors.blueBorder,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Kartu Skor Kesehatan Finansial
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.cardBorder),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Skor Kesehatan Finansial',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Flexible(
                                  child: Text(
                                    'Sehat & Terkendali',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.stepIndicator,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Circular Progress Score 82/100
                      const SizedBox(
                        width: 58,
                        height: 58,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 58,
                              height: 58,
                              child: CircularProgressIndicator(
                                value: 0.82,
                                strokeWidth: 5.5,
                                backgroundColor: AppColors.surfaceSecondary,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.primaryNavy,
                                ),
                              ),
                            ),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '82',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryDark,
                                    height: 1.0,
                                  ),
                                ),
                                Text(
                                  '/100',
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 2 Sub-Card Metrik Reusable: Potensi Hemat & Status Target
                  Row(
                    children: [
                      Expanded(
                        child: MetricCard(
                          compact: true,
                          label: 'Potensi Hemat',
                          value: formatRupiah(195000),
                          icon: Icons.savings_outlined,
                          iconColor: AppColors.stepIndicator,
                          subtitle: 'Estimasi per bulan',
                          backgroundColor: AppColors.background,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: MetricCard(
                          compact: true,
                          label: 'Status Target',
                          value: '4 dari 5',
                          icon: Icons.check_circle_outline,
                          iconColor: AppColors.stepIndicator,
                          subtitle: 'Target terpenuhi',
                          backgroundColor: AppColors.background,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Tip Komunitas Mahasiswa Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primarySoft.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.blueBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: const BoxDecoration(
                      color: Color(0xFF93C5FD),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.water_drop_outlined,
                      color: Color(0xFF1E3A8A),
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'TIP KOMUNITAS MAHASISWA',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryDark,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                            SizedBox(width: 8),
                            Text(
                              '68% Rekan',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.stepIndicator,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Membawa tumbler & botol minum sendiri berhasil pangkas jajan harian hingga puluhan ribu.',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF475569),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Section Header: Daftar Rekomendasi Aktif + Badge
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Daftar Rekomendasi Aktif',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                PillTag(
                  label: '${_daftarRekomendasi.length} Tindakan',
                  variant: PillTagVariant.primary,
                  fontSize: 10,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // List Rekomendasi Cards menggunakan InsightCard reusable
            ..._daftarRekomendasi.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: InsightCard(
                  title: item.judul,
                  subtitle: item.subjudul,
                  badgeLabel: item.tag,
                  badgeVariant: item.tagVariant,
                  category: item.category,
                  descriptionSpan: item.descriptionSpan,
                  icon: item.iconOverride ?? item.category.icon,
                  actionLabel: item.btnText,
                  actionIcon: item.btnIcon,
                  isPrimaryAction: item.isPrimaryBtn,
                  isActionApplied: item.isApplied,
                  onActionPressed: () => _handleAction(item),
                ),
              ),
            ),

            // Footer Note
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 6.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.sync, size: 12, color: AppColors.textMuted),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Rekomendasi diperbarui otomatis setiap ada transaksi baru.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
