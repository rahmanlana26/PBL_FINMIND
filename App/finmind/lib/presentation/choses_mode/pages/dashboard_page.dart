import 'package:flutter/material.dart';
import 'package:finmind/common/widgets/button/basic_app_button.dart';
import 'package:finmind/common/widgets/cards/insight_card.dart';
import 'package:finmind/common/widgets/charts/dashboard_line_chart.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/common/widgets/scaffold_with_navbar.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/presentation/forecasting/pages/expense_forecasting_page.dart';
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
    required this.categoryItem,
    required this.dateLabel,
    required this.amount,
    required this.isIncome,
    required this.paymentMethod,
  });

  final String title;
  final CategoryItem categoryItem;
  final String dateLabel;
  final double amount;
  final bool isIncome;
  final String paymentMethod;

  String get category => categoryItem.name;
  IconData get icon => categoryItem.icon;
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
    semesterShortBadge: AppConstants.defaultSemesterBadge,
    semesterLabel: 'Semester 4',
    greetingSubtitle: 'Pantau arus kas kuliahmu hari ini.',
  );

  static const DashboardFinancialSummary financialSummary =
      DashboardFinancialSummary(
    availableBalance: 2450000,
    totalIncome: 3800000,
    totalExpense: 1350000,
    periodLabel: 'Periode 1–31 ${AppConstants.currentMonthPeriodLabel} • ${AppConstants.defaultSemesterBadge}',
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
      categoryItem: AppConstants.catMakanan,
      dateLabel: '29 Okt 2024 • 12:45',
      amount: 18000,
      isIncome: false,
      paymentMethod: 'Tunai',
    ),
    DashboardTransactionItem(
      title: 'Fotokopi Modul Kuliah',
      categoryItem: AppConstants.catKuliah,
      dateLabel: '28 Okt 2024 • 15:20',
      amount: 15000,
      isIncome: false,
      paymentMethod: 'QRIS',
    ),
    DashboardTransactionItem(
      title: 'Kiriman Uang Saku Ortu',
      categoryItem: AppConstants.catUangSaku,
      dateLabel: '26 Okt 2024 • 08:30',
      amount: 1500000,
      isIncome: true,
      paymentMethod: 'Transfer Bank',
    ),
    DashboardTransactionItem(
      title: 'Top Up Saldo Flazz',
      categoryItem: AppConstants.catTransportasi,
      dateLabel: '24 Okt 2024 • 07:15',
      amount: 25000,
      isIncome: false,
      paymentMethod: 'Flazz',
    ),
    DashboardTransactionItem(
      title: 'Paket Data Internet Edukasi',
      categoryItem: AppConstants.catKosTagihan,
      dateLabel: '22 Okt 2024 • 18:22',
      amount: 75000,
      isIncome: false,
      paymentMethod: 'ShopeePay',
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
  static const int _currentIndex = 0;
  bool _isBalanceVisible = true;
  DashboardPeriod _selectedPeriod = DashboardPeriod.mingguan;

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
                    if (item.type == DashboardInsightType.forecasting) ...[
                      BasicAppButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ExpenseForecastingPage(),
                            ),
                          );
                        },
                        title: 'Buka Detail Expense Forecasting',
                        isOutlined: true,
                        height: 46,
                        icon: Icons.auto_graph_rounded,
                        iconSize: 18,
                      ),
                      const SizedBox(height: 10),
                    ],
                    BasicAppButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openInsightsPage();
                      },
                      title: 'Lihat Rekomendasi di Halaman Wawasan',
                      height: 46,
                      icon: Icons.insights_outlined,
                      iconSize: 18,
                      textStyle: const TextStyle(
                        color: AppColors.textOnPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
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

  @override
  Widget build(BuildContext context) {
    const profile = DashboardDummyData.profile;
    const summary = DashboardDummyData.financialSummary;
    final activeOverview =
        DashboardDummyData.spendingOverviewByPeriod[_selectedPeriod]!;
    const transactions = DashboardDummyData.recentTransactions;
    const insights = DashboardDummyData.insights;
    final horizontalPad = AppConstants.responsiveHorizontalPadding(
      MediaQuery.sizeOf(context).width,
    );

    return ScaffoldWithNavBar(
      currentIndex: _currentIndex,
      backgroundColor: AppColors.background,
      appBar: FinMindAppBar(
        badgeText: profile.semesterShortBadge,
        hasUnreadNotification: true,
        onNotificationTap: _showNotificationsSheet,
      ),
      body: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: ListView(
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            horizontalPad,
            8.0,
            horizontalPad,
            AppConstants.bottomScrollPadding,
          ),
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
          ],
        ),
      ),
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
        PillTag(
          label: profile.semesterLabel,
          variant: PillTagVariant.primary,
          fontSize: 11,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        ),
      ],
    );
  }

  Widget _buildFinancialSummaryCard(DashboardFinancialSummary summary) {
    final saldoText = _isBalanceVisible
        ? formatRupiah(summary.availableBalance)
        : 'Rp •••••••';
    final incomeText = _isBalanceVisible
        ? formatRupiah(summary.totalIncome, showPlusSign: true)
        : '+Rp ••••••';
    final expenseText = _isBalanceVisible
        ? formatRupiah(-summary.totalExpense)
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
                child: BasicAppButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const TambahPemasukanPage(),
                      ),
                    );
                  },
                  title: 'Pemasukan',
                  height: 44,
                  icon: Icons.add,
                  iconSize: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  textStyle: const TextStyle(
                    color: AppColors.textOnPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: BasicAppButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const TambahPengeluaranPage(),
                      ),
                    );
                  },
                  title: 'Pengeluaran',
                  isOutlined: true,
                  height: 44,
                  icon: Icons.remove,
                  iconSize: 16,
                  backgroundColor: AppColors.lightBlueBackground,
                  foregroundColor: AppColors.primary,
                  borderColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  textStyle: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          BasicAppButton(
            onPressed: _openInsightsPage,
            title: 'Buka Wawasan & Insights Keuangan',
            isOutlined: true,
            height: 42,
            icon: Icons.insights_outlined,
            iconSize: 16,
            backgroundColor: AppColors.background,
            foregroundColor: AppColors.stepIndicator,
            borderColor: const Color(0xFFDBEAFE),
            borderRadius: 12,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            textStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.stepIndicator,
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
                      formatRupiah(overview.totalExpense),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkNavy,
                      ),
                    ),
                  ],
                ),
                PillTag(
                  label: overview.expenseChangeLabel,
                  variant: overview.isExpenseImproved
                      ? PillTagVariant.success
                      : PillTagVariant.danger,
                  icon: trendIcon,
                  backgroundColor: trendBg,
                  textColor: trendColor,
                  fontSize: 10.5,
                  iconSize: 14,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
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
                  PillTag(
                    label: 'ML Coach',
                    variant: PillTagVariant.info,
                    backgroundColor: AppColors.primarySoft,
                    textColor: AppColors.stepIndicator,
                    fontSize: 10,
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
    final variant = switch (item.type) {
      DashboardInsightType.forecasting => PillTagVariant.info,
      DashboardInsightType.recommendation => PillTagVariant.primary,
      DashboardInsightType.riskAnalysis => PillTagVariant.success,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InsightCard(
        title: item.title,
        description: item.description,
        badgeLabel: item.badgeLabel,
        badgeVariant: variant,
        highlightText: item.metricHighlight,
        icon: item.icon,
        accentColor: item.accentColor,
        iconBackgroundColor: item.badgeBgColor,
        onTap: () => _onInsightTapped(item),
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
    final amountText = formatRupiah(
      tx.isIncome ? tx.amount : -tx.amount,
      showPlusSign: tx.isIncome,
    );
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
              color: tx.categoryItem.backgroundColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              tx.categoryItem.icon,
              color: tx.categoryItem.color,
              size: 20,
            ),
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
                    PillTag.fromCategory(
                      tx.categoryItem,
                      fontSize: 9.5,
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
}
