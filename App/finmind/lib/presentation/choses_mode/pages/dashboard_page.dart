import 'package:flutter/material.dart';
import 'package:finmind/common/widgets/charts/dashboard_line_chart.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'anggaran_page.dart';
import 'profile_page.dart';
import 'rekomendasi_keuangan_page.dart';
import 'tambah_pemasukan_page.dart';
import 'tambah_pengeluaran_page.dart';
import 'transaksi_page.dart';

/// Periode filter untuk ringkasan arus kas pada Dashboard.
enum DashboardPeriod { mingguan, bulanan }

/// Jenis kartu wawasan ML pada seksi Financial Insights.
enum DashboardInsightType { forecasting, recommendation, riskAnalysis }

/// Model informasi profil singkat dan semester pengguna di header Dashboard.
class DashboardProfileSummary {
  const DashboardProfileSummary({
    required this.userName,
    required this.userRole,
    required this.semesterShortBadge,
    required this.semesterLabel,
    required this.greetingSubtitle,
  });

  final String userName;
  final String userRole;
  final String semesterShortBadge;
  final String semesterLabel;
  final String greetingSubtitle;
}

/// Model ringkasan keuangan utama pada kartu Financial Summary.
class DashboardFinancialSummary {
  const DashboardFinancialSummary({
    required this.availableBalance,
    required this.totalIncome,
    required this.totalExpense,
    required this.periodLabel,
    required this.countdownTitle,
    required this.countdownSubtitle,
    required this.dailyLimitLabel,
  });

  final double availableBalance;
  final double totalIncome;
  final double totalExpense;
  final String periodLabel;
  final String countdownTitle;
  final String countdownSubtitle;
  final String dailyLimitLabel;
}

/// Model data seri arus kas dan indikator pengeluaran per periode aktif.
class SpendingOverviewPeriodData {
  const SpendingOverviewPeriodData({
    required this.period,
    required this.tabLabel,
    required this.subtitle,
    required this.totalExpense,
    required this.expenseChangeLabel,
    required this.isExpenseImproved,
    required this.labels,
    required this.incomeSeries,
    required this.expenseSeries,
  });

  final DashboardPeriod period;
  final String tabLabel;
  final String subtitle;
  final double totalExpense;
  final String expenseChangeLabel;
  final bool isExpenseImproved;
  final List<String> labels;
  final List<double> incomeSeries;
  final List<double> expenseSeries;
}

/// Model kartu Financial Insights berbasis analitik ML.
class DashboardInsightItem {
  const DashboardInsightItem({
    required this.type,
    required this.badgeLabel,
    required this.title,
    required this.metricHighlight,
    required this.description,
    required this.detailSummary,
    required this.detailBullets,
    required this.icon,
    required this.accentColor,
    required this.badgeBgColor,
    this.hasDirectRoute = false,
  });

  final DashboardInsightType type;
  final String badgeLabel;
  final String title;
  final String metricHighlight;
  final String description;
  final String detailSummary;
  final List<String> detailBullets;
  final IconData icon;
  final Color accentColor;
  final Color badgeBgColor;
  final bool hasDirectRoute;
}

/// Model item transaksi terbaru pada Dashboard.
class DashboardTransactionItem {
  const DashboardTransactionItem({
    required this.title,
    required this.category,
    required this.dateLabel,
    required this.amount,
    required this.isIncome,
    required this.paymentMethod,
    required this.icon,
  });

  final String title;
  final String category;
  final String dateLabel;
  final double amount;
  final bool isIncome;
  final String paymentMethod;
  final IconData icon;
}

/// Model notifikasi ringkas pada popup lonceng Dashboard.
class DashboardNotificationItem {
  const DashboardNotificationItem({
    required this.title,
    required this.message,
    required this.timeLabel,
    required this.icon,
  });

  final String title;
  final String message;
  final String timeLabel;
  final IconData icon;
}

/// Sumber data dummy terpusat dan deterministik untuk halaman Dashboard (MOB-02).
abstract final class DashboardDummyData {
  static const DashboardProfileSummary profile = DashboardProfileSummary(
    userName: 'Meita',
    userRole: 'Mahasiswa Aktif',
    semesterShortBadge: 'Smtr Genap',
    semesterLabel: 'Semester 4',
    greetingSubtitle: 'Pantau arus kas kuliahmu hari ini.',
  );

  static const DashboardFinancialSummary financialSummary =
      DashboardFinancialSummary(
    availableBalance: 2450000,
    totalIncome: 3800000,
    totalExpense: 1350000,
    periodLabel: 'Periode 1–31 Okt 2024 • Smtr Genap',
    countdownTitle: '18 Hari Menuju Kiriman',
    countdownSubtitle: 'Estimasi tiba 16 Nov',
    dailyLimitLabel: 'Rp 45.000/hari',
  );

  static const Map<DashboardPeriod, SpendingOverviewPeriodData>
      spendingOverviewByPeriod = {
    DashboardPeriod.mingguan: SpendingOverviewPeriodData(
      period: DashboardPeriod.mingguan,
      tabLabel: 'Mingguan',
      subtitle: 'Perbandingan arus kas 7 hari terakhir',
      totalExpense: 315000,
      expenseChangeLabel: 'Hemat 12,5% vs minggu lalu',
      isExpenseImproved: true,
      labels: ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'],
      incomeSeries: [150000, 0, 120000, 50000, 350000, 100000, 80000],
      expenseSeries: [42000, 38000, 65000, 41000, 54000, 48000, 27000],
    ),
    DashboardPeriod.bulanan: SpendingOverviewPeriodData(
      period: DashboardPeriod.bulanan,
      tabLabel: 'Bulanan',
      subtitle: 'Perbandingan arus kas 6 bulan terakhir',
      totalExpense: 1350000,
      expenseChangeLabel: 'Hemat 16,6% vs Sep',
      isExpenseImproved: true,
      labels: ['Mei', 'Jun', 'Jul', 'Agt', 'Sep', 'Okt'],
      incomeSeries: [3200000, 3400000, 3100000, 3600000, 3500000, 3800000],
      expenseSeries: [1850000, 1720000, 1580000, 1690000, 1620000, 1350000],
    ),
  };

  static const List<DashboardInsightItem> insights = [
    DashboardInsightItem(
      type: DashboardInsightType.forecasting,
      badgeLabel: 'FORECASTING',
      title: 'Prediksi Pengeluaran 7 Hari',
      metricHighlight: 'Rp 310.000',
      description:
          'Estimasi belanja 7 hari ke depan sekitar Rp 44.300/hari, masih di bawah batas harian.',
      detailSummary:
          'Model Forecasting menganalisis pola konsumsi 3 minggu terakhir dan memproyeksikan total pengeluaran 7 hari ke depan tetap terkendali.',
      detailBullets: [
        'Proyeksi rata-rata harian: Rp 44.285/hari (batas Rp 45.000/hari)',
        'Estimasi pos Makanan & Minuman: Rp 175.000',
        'Estimasi Transportasi & Kuliah: Rp 135.000',
      ],
      icon: Icons.trending_up_rounded,
      accentColor: AppColors.stepIndicator,
      badgeBgColor: AppColors.lightBlueBackground,
    ),
    DashboardInsightItem(
      type: DashboardInsightType.recommendation,
      badgeLabel: 'RECOMMENDATION',
      title: 'Masak Nasi di Kost, Hemat 40%',
      metricHighlight: 'Hemat Rp 120rb/mg',
      description:
          'Rekomendasi terbaru: optimalkan pos makan siang dan alokasikan ke tabungan darurat.',
      detailSummary:
          'Tersambung langsung dengan halaman Rekomendasi Keuangan untuk menerapkan aksi penghematan.',
      detailBullets: [],
      icon: Icons.lightbulb_outline_rounded,
      accentColor: AppColors.primary,
      badgeBgColor: Color(0xFFDBEAFE),
      hasDirectRoute: true,
    ),
    DashboardInsightItem(
      type: DashboardInsightType.riskAnalysis,
      badgeLabel: 'RISK ANALYSIS',
      title: 'Tingkat Risiko Keuangan: Rendah',
      metricHighlight: 'Skor 82/100',
      description:
          'Rasio pengeluaran 35,5% dari pemasukan. Ketahanan saldo semester dalam kondisi sehat.',
      detailSummary:
          'Risk Analysis menilai kestabilan arus kas mahasiswa berdasarkan rasio belanja terhadap pemasukan dan cadangan dana harian.',
      detailBullets: [
        'Skor kesehatan finansial: 82/100 (Sehat & Terkendali)',
        'Rasio pengeluaran bulan berjalan: 35,5% dari total pemasukan',
        'Saldo tersedia Rp 2.450.000 aman untuk kebutuhan 18 hari ke depan',
      ],
      icon: Icons.shield_outlined,
      accentColor: Color(0xFF059669),
      badgeBgColor: Color(0xFFECFDF5),
    ),
  ];

  static const List<DashboardTransactionItem> recentTransactions = [
    DashboardTransactionItem(
      title: 'Makan Siang Warteg',
      category: 'Makanan',
      dateLabel: '29 Okt 2024 • 12:45',
      amount: 18000,
      isIncome: false,
      paymentMethod: 'Tunai',
      icon: Icons.restaurant_menu,
    ),
    DashboardTransactionItem(
      title: 'Fotokopi Modul Kuliah',
      category: 'Kuliah',
      dateLabel: '28 Okt 2024 • 15:20',
      amount: 15000,
      isIncome: false,
      paymentMethod: 'QRIS',
      icon: Icons.menu_book_outlined,
    ),
    DashboardTransactionItem(
      title: 'Kiriman Uang Saku Ortu',
      category: 'Uang Saku',
      dateLabel: '26 Okt 2024 • 08:30',
      amount: 1500000,
      isIncome: true,
      paymentMethod: 'Transfer Bank',
      icon: Icons.account_balance_wallet_outlined,
    ),
    DashboardTransactionItem(
      title: 'Top Up Saldo Flazz',
      category: 'Transportasi',
      dateLabel: '24 Okt 2024 • 07:15',
      amount: 25000,
      isIncome: false,
      paymentMethod: 'Flazz',
      icon: Icons.directions_bus_outlined,
    ),
    DashboardTransactionItem(
      title: 'Paket Data Internet Edukasi',
      category: 'Tagihan',
      dateLabel: '22 Okt 2024 • 18:22',
      amount: 75000,
      isIncome: false,
      paymentMethod: 'ShopeePay',
      icon: Icons.wifi,
    ),
  ];

  static const List<DashboardNotificationItem> notifications = [
    DashboardNotificationItem(
      title: 'Prediksi Pengeluaran 7 Hari',
      message: 'Estimasi belanja minggu depan Rp 310.000 (masih aman).',
      timeLabel: 'Baru saja',
      icon: Icons.trending_up_rounded,
    ),
    DashboardNotificationItem(
      title: 'Rekomendasi Hemat Terbaru',
      message: 'Masak nasi di kost dapat menghemat hingga Rp 120.000/minggu.',
      timeLabel: '2 jam lalu',
      icon: Icons.lightbulb_outline_rounded,
    ),
    DashboardNotificationItem(
      title: 'Pengingat Batas Harian',
      message: 'Batas aman belanja harianmu saat ini Rp 45.000/hari.',
      timeLabel: 'Hari ini',
      icon: Icons.calendar_today_outlined,
    ),
  ];
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final int _currentIndex = 0;
  bool _isBalanceVisible = true;
  DashboardPeriod _selectedPeriod = DashboardPeriod.mingguan;

  void _onItemTapped(int index) {
    if (index == _currentIndex) return;
    if (index == 1) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const TransaksiPage()),
      );
    } else if (index == 2) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const AnggaranPage()),
      );
    } else if (index == 3) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const RekomendasiKeuanganPage(),
        ),
      );
    }
  }

  void _openInsightsPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const RekomendasiKeuanganPage(),
      ),
    );
  }

  void _onInsightTapped(DashboardInsightItem item) {
    if (item.hasDirectRoute ||
        item.type == DashboardInsightType.recommendation) {
      _openInsightsPage();
      return;
    }
    _showInsightDetailSheet(item);
  }

  void _showNotificationsSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final maxHeight = MediaQuery.of(ctx).size.height * 0.78;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.cardBorder,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Notifikasi FinMind',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.darkNavy,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...DashboardDummyData.notifications.map(
                      (notif) => Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.lightBlueBackground,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                notif.icon,
                                size: 18,
                                color: AppColors.accentBlue,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          notif.title,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.darkNavy,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        notif.timeLabel,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    notif.message,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textSecondary,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showInsightDetailSheet(DashboardInsightItem item) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final maxHeight = MediaQuery.of(ctx).size.height * 0.82;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.cardBorder,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: item.badgeBgColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            item.icon,
                            color: item.accentColor,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.badgeLabel,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                  color: item.accentColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.darkNavy,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close,
                            color: AppColors.textSecondary,
                            size: 20,
                          ),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.metricHighlight,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: item.accentColor,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.detailSummary,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...item.detailBullets.map(
                      (bullet) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: item.accentColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                bullet,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.darkNavy,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openInsightsPage();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(
                          Icons.insights_outlined,
                          color: Colors.white,
                          size: 18,
                        ),
                        label: const Text(
                          'Lihat Rekomendasi di Halaman Wawasan',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  String _formatRupiah(double nominal) {
    final intVal = nominal.round().abs();
    final str = intVal.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      count++;
      buffer.write(str[i]);
      if (count % 3 == 0 && i != 0) {
        buffer.write('.');
      }
    }
    return buffer.toString().split('').reversed.join();
  }

  @override
  Widget build(BuildContext context) {
    const profile = DashboardDummyData.profile;
    const summary = DashboardDummyData.financialSummary;
    final activeOverview =
        DashboardDummyData.spendingOverviewByPeriod[_selectedPeriod]!;
    const transactions = DashboardDummyData.recentTransactions;
    const insights = DashboardDummyData.insights;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(profile),
      body: SafeArea(
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: ListView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
            children: [
              _buildGreetingHeader(profile),
              const SizedBox(height: 16),
              _buildFinancialSummaryCard(summary),
              const SizedBox(height: 14),
              _buildCountdownAndLimitBanner(summary),
              const SizedBox(height: 18),
              _buildSpendingOverviewCard(activeOverview),
              const SizedBox(height: 22),
              _buildFinancialInsightsSection(insights),
              const SizedBox(height: 22),
              _buildRecentTransactionsSection(transactions),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  PreferredSizeWidget _buildAppBar(DashboardProfileSummary profile) {
    return AppBar(
      backgroundColor: AppColors.background,
      elevation: 0,
      automaticallyImplyLeading: false,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Flexible(
            child: Text(
              'FinMind',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.darkNavy,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.lightBlueBackground,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              profile.semesterShortBadge,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.stepIndicator,
              ),
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(
            Icons.notifications_outlined,
            color: AppColors.darkNavy,
          ),
          tooltip: 'Notifikasi',
          onPressed: _showNotificationsSheet,
        ),
        const SizedBox(width: 4),
        Padding(
          padding: const EdgeInsets.only(right: 16.0),
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.darkNavy,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.person, color: Colors.white, size: 18),
              tooltip: 'Profil Saya',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ProfilePage()),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGreetingHeader(DashboardProfileSummary profile) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo, ${profile.userName} 👋',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkNavy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${profile.userRole} • ${profile.greetingSubtitle}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFFDBEAFE),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            profile.semesterLabel,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.stepIndicator,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFinancialSummaryCard(DashboardFinancialSummary summary) {
    final saldoText = _isBalanceVisible
        ? 'Rp ${_formatRupiah(summary.availableBalance)}'
        : 'Rp •••••••';
    final incomeText = _isBalanceVisible
        ? '+Rp ${_formatRupiah(summary.totalIncome)}'
        : '+Rp ••••••';
    final expenseText = _isBalanceVisible
        ? '-Rp ${_formatRupiah(summary.totalExpense)}'
        : '-Rp ••••••';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: AppColors.textSecondary,
                size: 16,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Total Saldo Tersedia',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              IconButton(
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                tooltip: _isBalanceVisible
                    ? 'Sembunyikan saldo'
                    : 'Tampilkan saldo',
                icon: Icon(
                  _isBalanceVisible
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.textSecondary,
                  size: 18,
                ),
                onPressed: () {
                  setState(() {
                    _isBalanceVisible = !_isBalanceVisible;
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              saldoText,
              style: const TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.bold,
                color: AppColors.darkNavy,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.date_range_outlined,
                  size: 12,
                  color: AppColors.stepIndicator,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    summary.periodLabel,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Pemasukan & Pengeluaran ringkas
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: AppColors.lightBlueBackground,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_downward,
                          color: AppColors.accentBlue,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Pemasukan',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                incomeText,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.darkNavy,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  height: 28,
                  width: 1,
                  color: AppColors.cardBorder,
                ),
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: Color(0xFFFEF2F2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_upward,
                          color: Color(0xFFEF4444),
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Pengeluaran',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                expenseText,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFEF4444),
                                ),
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
          ),
          const SizedBox(height: 14),

          // Quick Actions: + Pemasukan, - Pengeluaran, dan shortcut ke Wawasan/Insights
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const TambahPemasukanPage(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 8,
                    ),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add, color: Colors.white, size: 16),
                      SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Pemasukan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const TambahPengeluaranPage(),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.lightBlueBackground,
                    side: BorderSide.none,
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.remove, color: AppColors.primary, size: 16),
                      SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Pengeluaran',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _openInsightsPage,
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.background,
                side: const BorderSide(color: Color(0xFFDBEAFE)),
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.insights_outlined,
                    size: 16,
                    color: AppColors.stepIndicator,
                  ),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Buka Wawasan & Insights Keuangan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.stepIndicator,
                      ),
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 15,
                    color: AppColors.stepIndicator,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCountdownAndLimitBanner(DashboardFinancialSummary summary) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lightBlueBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFBFDBFE), width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  color: AppColors.accentBlue,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        summary.countdownTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkNavy,
                        ),
                      ),
                      Text(
                        summary.countdownSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'Batas Harian',
                  style: TextStyle(
                    fontSize: 9.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  summary.dailyLimitLabel,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpendingOverviewCard(SpendingOverviewPeriodData overview) {
    final trendColor =
        overview.isExpenseImproved ? const Color(0xFF059669) : const Color(0xFFEF4444);
    final trendBg =
        overview.isExpenseImproved ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2);
    final trendIcon =
        overview.isExpenseImproved ? Icons.trending_down_rounded : Icons.trending_up_rounded;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Spending Overview',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkNavy,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      overview.subtitle,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                _buildPeriodToggle(),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Indikator perubahan pengeluaran sesuai periode aktif
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pengeluaran ${overview.tabLabel}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Rp ${_formatRupiah(overview.totalExpense)}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkNavy,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: trendBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(trendIcon, size: 14, color: trendColor),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          overview.expenseChangeLabel,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: trendColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Grafik garis Pemasukan vs Pengeluaran
          DashboardLineChart(
            labels: overview.labels,
            incomeSeries: overview.incomeSeries,
            expenseSeries: overview.expenseSeries,
            periodLabel: overview.tabLabel,
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodToggle() {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildPeriodChip(DashboardPeriod.mingguan, 'Mingguan'),
          _buildPeriodChip(DashboardPeriod.bulanan, 'Bulanan'),
        ],
      ),
    );
  }

  Widget _buildPeriodChip(DashboardPeriod period, String label) {
    final isSelected = _selectedPeriod == period;
    return GestureDetector(
      onTap: () {
        if (_selectedPeriod != period) {
          setState(() => _selectedPeriod = period);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildFinancialInsightsSection(List<DashboardInsightItem> insights) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Financial Insights',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkNavy,
                    ),
                  ),
                  _MiniBadge(
                    text: 'ML Coach',
                    textColor: AppColors.stepIndicator,
                    bgColor: Color(0xFFDBEAFE),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: _openInsightsPage,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                visualDensity: VisualDensity.compact,
              ),
              child: const Text(
                'Wawasan >',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.accentBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...insights.map((item) => _buildInsightCard(item)),
      ],
    );
  }

  Widget _buildInsightCard(DashboardInsightItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _onInsightTapped(item),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: item.badgeBgColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(item.icon, color: item.accentColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            item.badgeLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: item.accentColor,
                              letterSpacing: 0.5,
                            ),
                          ),
                          _MiniBadge(
                            text: item.metricHighlight,
                            textColor: item.accentColor,
                            bgColor: item.badgeBgColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkNavy,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.description,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRecentTransactionsSection(
    List<DashboardTransactionItem> transactions,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Aktivitas Terakhir',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkNavy,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const TransaksiPage()),
                );
              },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                visualDensity: VisualDensity.compact,
              ),
              child: const Text(
                'Lihat Semua >',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.accentBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...transactions.map(
          (tx) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _buildTransactionItem(tx),
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionItem(DashboardTransactionItem tx) {
    final amountPrefix = tx.isIncome ? '+Rp ' : '-Rp ';
    final amountText = '$amountPrefix${_formatRupiah(tx.amount)}';
    final amountColor =
        tx.isIncome ? AppColors.stepIndicator : AppColors.darkNavy;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder, width: 1),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.lightBlueBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(tx.icon, color: AppColors.accentBlue, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkNavy,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        tx.category,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Text(
                      tx.dateLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                amountText,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: amountColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                tx.paymentMethod,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: AppColors.background,
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            children: [
              _buildNavItem(Icons.home_outlined, 'Beranda', 0),
              _buildNavItem(Icons.receipt_long_outlined, 'Transaksi', 1),
              _buildNavItem(Icons.pie_chart_outline, 'Anggaran', 2),
              _buildNavItem(Icons.insights_outlined, 'Wawasan', 3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = _currentIndex == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _onItemTapped(index),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? AppColors.primary : AppColors.textMuted,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? AppColors.primary : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({
    required this.text,
    required this.textColor,
    required this.bgColor,
  });

  final String text;
  final Color textColor;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }
}
