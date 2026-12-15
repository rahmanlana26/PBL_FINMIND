import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finmind/common/widgets/cards/financial_recommendation_card.dart';
import 'package:finmind/common/widgets/charts/dashboard_line_chart.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/common/widgets/quick_action_fab.dart';
import 'package:finmind/common/widgets/scaffold_with_navbar.dart';
import 'package:finmind/common/widgets/state_view.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/dashboard_summary.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/presentation/bloc/auth/auth_cubit.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_cubit.dart';
import 'package:finmind/presentation/bloc/dashboard/dashboard_state.dart';
import 'package:finmind/presentation/helpers/dashboard_view.dart';
import 'package:finmind/presentation/helpers/transaksi_view.dart';

import 'detail_transaksi_page.dart';
import 'tambah_pemasukan_page.dart';
import 'tambah_pengeluaran_page.dart';

/// Halaman Beranda FinMind.
///
/// Seluruh angka berasal dari satu respons `GET /api/dashboard/summary`
/// (lewat [DashboardCubit]); tidak ada data dummy maupun nilai cadangan saat
/// backend gagal atau kosong. Periode aktif dikirim sebagai `target_month`
/// berformat `YYYY-MM`.
///
/// Cubit dibaca dari `context` (disediakan `AppDependencies`). Bila tidak ada
/// `DashboardCubit` di atas widget — mis. pada tes — halaman tetap dapat
/// dibangun dan menampilkan keadaan kosong yang jujur.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  /// Bulan yang sedang diminta; `null` berarti bulan berjalan.
  ///
  /// Disimpan di widget agar tombol periode tetap menampilkan bulan yang
  /// dipilih pengguna meski cubit belum selesai memuat.
  String? _selectedMonth;
  bool _isBalanceVisible = true;
  bool _hasRequestedInitialLoad = false;

  /// Referensi `MainShell` yang menampung halaman ini.
  ///
  /// Disimpan pada [didChangeDependencies] karena pencarian ancestor di
  /// [dispose] tidak lagi aman (element sudah tidak aktif).
  MainShellState? _shell;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _shell = MainShell.maybeOf(context);
  }

  @override
  void initState() {
    super.initState();
    // Pemuatan pertama dijadwalkan setelah frame pertama agar `emit` dari cubit
    // tidak terjadi saat widget tree masih dibangun. Data hanya diminta sekali
    // per kunjungan halaman sehingga berpindah tab tidak memicu request
    // berulang; pembaruan berikutnya datang dari `refresh()` dan
    // `TransactionChangeNotifier`.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _hasRequestedInitialLoad) return;
      _hasRequestedInitialLoad = true;
      unawaited(context.read<DashboardCubit?>()?.load());
      // AppBar kini milik `MainShell`; daftarkan lembar notifikasi ML agar
      // tombol notifikasi di sana membuka isi yang sebenarnya.
      _shell?.registerNotificationHandler(0, _handleNotificationTap);
    });
  }

  @override
  void dispose() {
    _shell?.unregisterNotificationHandler(0, _handleNotificationTap);
    super.dispose();
  }

  /// Aksi tombol notifikasi untuk tab Beranda.
  void _handleNotificationTap() {
    final cubit = context.read<DashboardCubit?>();
    _showMlNoticeSheet(cubit?.state.summary);
  }

  // ── Navigasi & aksi ────────────────────────────────────────────────────

  /// Berpindah ke tab Wawasan di dalam `MainShell`.
  ///
  /// Sebelumnya halaman ini didorong sebagai route baru, sehingga bilah menu
  /// ikut beranimasi dan `DashboardPage` tetap hidup di belakangnya. Sekarang
  /// tab hanya berganti isi.
  void _openInsightsPage() {
    MainShell.maybeOf(context)?.selectTab(3);
  }

  /// Berpindah ke tab Transaksi di dalam `MainShell`.
  void _openTransaksiPage() {
    MainShell.maybeOf(context)?.selectTab(1);
  }

  void _openDetailTransaksi(Transaction transaksi) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailTransaksiPage(transaksi: transaksi),
      ),
    );
  }

  /// Membuka formulir pemasukan dari pop-up tombol `+`.
  void _openTambahPemasukan() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TambahPemasukanPage()),
    );
  }

  /// Membuka formulir pengeluaran dari pop-up tombol `+`.
  void _openTambahPengeluaran() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TambahPengeluaranPage()),
    );
  }

  Future<void> _refresh() async {
    final cubit = context.read<DashboardCubit?>();
    if (cubit == null) return;
    await cubit.refresh();
  }

  Future<void> _retry() async {
    final cubit = context.read<DashboardCubit?>();
    if (cubit == null) return;
    await cubit.load(targetMonth: _selectedMonth);
  }

  /// Membuka pemilih bulan lalu memuat periode yang dipilih.
  ///
  /// Nilai yang dikirim ke backend selalu `YYYY-MM`; batas atas adalah bulan
  /// berjalan karena data masa depan belum mungkin ada.
  Future<void> _pickPeriod() async {
    final cubit = context.read<DashboardCubit?>();
    if (cubit == null) return;

    final now = DateTime.now();
    final rawMonth =
        cubit.state.summary?.targetMonth ??
        _selectedMonth ??
        cubit.state.targetMonth;
    final activeMonth = rawMonth != null && DatePeriod.isValidMonth(rawMonth)
        ? rawMonth
        : DatePeriod.currentApiMonth();
    final initialMonth =
        DatePeriod.tryParseApiDate('$activeMonth-01') ??
        DateTime(now.year, now.month);
    final thisMonth = DateTime(now.year, now.month);

    final initial = initialMonth.isAfter(thisMonth) ? thisMonth : initialMonth;
    var year = initial.year < 2020 ? 2020 : initial.year;
    var selectedMonth = initial.month;
    final month = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateSelection) => AlertDialog(
          title: const Text('Pilih bulan ringkasan'),
          scrollable: true,
          content: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      tooltip: 'Tahun sebelumnya',
                      onPressed: year > 2020
                          ? () => updateSelection(() => year--)
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Text(
                      '$year',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tahun berikutnya',
                      onPressed: year < now.year
                          ? () => updateSelection(() {
                              year++;
                              if (year == now.year &&
                                  selectedMonth > now.month) {
                                selectedMonth = now.month;
                              }
                            })
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (var row = 0; row < 4; row++)
                  Row(
                    children: [
                      for (
                        var number = row * 3 + 1;
                        number <= row * 3 + 3;
                        number++
                      )
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: TextButton(
                              key: ValueKey('dashboard-month-$number'),
                              onPressed: year == now.year && number > now.month
                                  ? null
                                  : () => updateSelection(
                                      () => selectedMonth = number,
                                    ),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(0, 48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                  vertical: 10,
                                ),
                                backgroundColor: number == selectedMonth
                                    ? AppColors.primarySoft
                                    : null,
                                foregroundColor: AppColors.primaryDark,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                DatePeriod.monthLabel(
                                  DatePeriod.toApiMonth(DateTime(year, number)),
                                  long: true,
                                ).split(' ').first,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: number == selectedMonth
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              key: const ValueKey('dashboard-month-confirm'),
              onPressed: () => Navigator.pop(
                dialogContext,
                DatePeriod.toApiMonth(DateTime(year, selectedMonth)),
              ),
              child: const Text('Pilih'),
            ),
          ],
        ),
      ),
    );
    if (month == null || !mounted) return;

    setState(() => _selectedMonth = month);
    await cubit.selectMonth(month);
  }

  // ── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<DashboardCubit?>();
    final state = cubit?.state ?? const DashboardState.initial();
    final summary = state.summary;
    final horizontalPad = AppConstants.responsiveHorizontalPadding(
      MediaQuery.sizeOf(context).width,
    );

    // Halaman ini adalah isi tab Beranda di dalam `MainShell`: AppBar dan bilah
    // menu disediakan shell, jadi di sini hanya konten yang dapat digulir.
    //
    // Tombol `+` mengapung di atas daftar (gaya WhatsApp) dan menjadi satu-
    // satunya pintu masuk untuk mencatat pemasukan/pengeluaran, menggantikan
    // baris dua tombol yang sebelumnya menempel di bawah halaman.
    return TabPageSurface(
      child: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _refresh,
            color: AppColors.primary,
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context)
                  .copyWith(scrollbars: false),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  horizontalPad,
                  8.0,
                  horizontalPad,
                  // Ruang ekstra agar kartu terakhir tidak tertutup tombol
                  // mengapung dan bilah menu.
                  AppConstants.bottomScrollPadding + 72,
                ),
                children: [
                  _buildGreetingHeader(summary),
                  const SizedBox(height: 16),
                  ..._buildBody(state, summary),
                ],
              ),
            ),
          ),
          Positioned(
            right: horizontalPad - 4,
            bottom: 12,
            child: QuickActionFab(
              tutorialTarget: true,
              onSelect: (isIncome) {
                if (isIncome) {
                  _openTambahPemasukan();
                  return;
                }
                _openTambahPengeluaran();
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Isi halaman sesuai [state].
  ///
  /// Urutan prioritas: loading pertama → galat tanpa data → kosong → data.
  List<Widget> _buildBody(DashboardState state, DashboardSummary? summary) {
    if (state.isLoading && summary == null) {
      return const [
        StateView.loading(
          title: 'Memuat ringkasan',
          message: 'Mengambil data dashboard dari server...',
        ),
      ];
    }

    if (state.hasError) {
      return [
        StateView.error(
          title: 'Ringkasan belum bisa dimuat',
          message: state.error?.message ?? 'Periksa koneksi lalu coba lagi.',
          onRetry: _retry,
        ),
      ];
    }

    if (summary == null) {
      return const [
        StateView.empty(
          title: 'Belum ada ringkasan',
          message: 'Ringkasan akan tampil setelah data tersedia di server.',
        ),
      ];
    }

    if (DashboardView.isEmptyPeriod(summary)) {
      return [
        StateView.empty(
          title: 'Belum ada data pada ${DashboardView.periodeLabel(summary)}',
          message:
              'Tambahkan pemasukan atau pengeluaran untuk melihat '
              'ringkasan, grafik, dan rincian kategori.',
        ),
      ];
    }

    return [
      _buildFinancialSummaryCard(summary),
      const SizedBox(height: 14),
      _buildBudgetBanner(summary),
      const SizedBox(height: 18),
      _buildTrendCard(summary),
      const SizedBox(height: 22),
      _buildInsightsSection(summary),
      const SizedBox(height: 22),
      _buildRecentTransactionsSection(summary),
    ];
  }

  // ── Header ─────────────────────────────────────────────────────────────

  /// Sapaan pengguna.
  ///
  /// Nama diambil dari `AuthCubit` bila tersedia (data sesi nyata). Halaman
  /// tetap tampil tanpa nama bila `AuthCubit` tidak ada, alih-alih memakai nama
  /// dummy.
  Widget _buildGreetingHeader(DashboardSummary? summary) {
    final nama = context.watch<AuthCubit?>()?.state.user?.nama.trim() ?? '';
    final greeting = nama.isEmpty ? 'Halo 👋' : 'Halo, $nama 👋';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkNavy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                DashboardView.periodeSubtitle(summary),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        TextButton(
          key: const ValueKey('dashboard-period-picker'),
          onPressed: _pickPeriod,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primaryDark,
            backgroundColor: AppColors.primarySoft,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            minimumSize: const Size(48, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                DashboardView.periodeLabel(summary),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.keyboard_arrow_down_rounded, size: 16),
            ],
          ),
        ),
      ],
    );
  }

  // ── Ringkasan keuangan (Bagian C) ──────────────────────────────────────

  /// Kartu ringkasan: arus kas bersih, pemasukan, dan pengeluaran.
  ///
  /// Ketiganya diambil langsung dari `net_cashflow`, `total_income`, dan
  /// `current_expense` pada respons backend.
  Widget _buildFinancialSummaryCard(DashboardSummary summary) {
    final income = DashboardView.totalIncome(summary);
    final expense = DashboardView.currentExpense(summary);
    final cashflow = DashboardView.netCashflow(summary);

    final incomeText = _isBalanceVisible
        ? formatRupiah(income, showPlusSign: true)
        : '+Rp ••••••';
    final expenseText = _isBalanceVisible
        ? formatRupiah(-expense)
        : '-Rp ••••••';
    final cashflowText = _isBalanceVisible
        ? formatRupiah(cashflow, showPlusSign: cashflow > 0)
        : 'Rp •••••••';
    final cashflowColor = cashflow < 0
        ? AppColors.dangerDark
        : AppColors.darkNavy;

    return Container(
      padding: const EdgeInsets.all(18),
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
                Icons.swap_vert_rounded,
                color: AppColors.textSecondary,
                size: 16,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Arus Kas Bersih',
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
                    ? 'Sembunyikan nominal'
                    : 'Tampilkan nominal',
                icon: Icon(
                  _isBalanceVisible
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.textSecondary,
                  size: 18,
                ),
                onPressed: () {
                  setState(() => _isBalanceVisible = !_isBalanceVisible);
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              cashflowText,
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.bold,
                color: cashflowColor,
              ),
            ),
          ),
          const SizedBox(height: 6),
          _buildIncomeSourceNote(summary),
          const SizedBox(height: 14),
          _buildIncomeExpenseRow(incomeText, expenseText),
        ],
      ),
    );
  }

  /// Catatan asal angka pemasukan.
  ///
  /// Bila backend memakai anggaran sebagai pengganti pemasukan
  /// (`income_source = anggaran`), pengguna wajib tahu bahwa angkanya estimasi.
  Widget _buildIncomeSourceNote(DashboardSummary summary) {
    final isEstimated = DashboardView.incomeIsEstimated(summary);
    final color = isEstimated ? AppColors.warningDark : AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isEstimated
            ? AppColors.warningLight
            : AppColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isEstimated ? AppColors.warning : AppColors.cardBorder,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isEstimated
                ? Icons.info_outline_rounded
                : Icons.receipt_long_outlined,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              DashboardView.incomeSourceLabel(summary),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Baris pemasukan & pengeluaran berdampingan.
  Widget _buildIncomeExpenseRow(String incomeText, String expenseText) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildMetricColumn(
              label: 'Pemasukan',
              value: incomeText,
              icon: Icons.arrow_downward,
              iconColor: AppColors.accentBlue,
              iconBackground: AppColors.lightBlueBackground,
              valueColor: AppColors.darkNavy,
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            height: 28,
            width: 1,
            color: AppColors.cardBorder,
          ),
          Expanded(
            child: _buildMetricColumn(
              label: 'Pengeluaran',
              value: expenseText,
              icon: Icons.arrow_upward,
              iconColor: AppColors.danger,
              iconBackground: AppColors.dangerSoft,
              valueColor: AppColors.danger,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricColumn({
    required String label,
    required String value,
    required IconData icon,
    required Color iconColor,
    required Color iconBackground,
    required Color valueColor,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: iconBackground,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: iconColor, size: 16),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: valueColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Anggaran & proyeksi (Bagian C) ─────────────────────────────────────

  /// Banner anggaran: batas, sisa nyata, dan (bila sah) proyeksi akhir bulan.
  ///
  /// [DashboardView.realRemainingBudget] dan
  /// [DashboardView.projectedEndBalance] sengaja ditampilkan pada baris
  /// terpisah dengan label berbeda: yang pertama adalah sisa anggaran nyata,
  /// yang kedua adalah proyeksi model.
  Widget _buildBudgetBanner(DashboardSummary summary) {
    final budget = DashboardView.monthlyBudget(summary);
    final remaining = DashboardView.realRemainingBudget(summary);
    final percent = DashboardView.utilizationPercent(summary);
    final hasBudget = !DashboardView.hasNoBudget(summary);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lightBlueBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.blueBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.savings_outlined,
                color: AppColors.accentBlue,
                size: 18,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Anggaran Bulan Ini',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkNavy,
                  ),
                ),
              ),
              PillTag(
                label: DashboardView.riskLabel(summary),
                variant: _riskVariant(DashboardView.riskStatus(summary)),
                fontSize: 10,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!hasBudget)
            ..._buildNoBudgetContent()
          else
            ..._buildBudgetContent(
              summary,
              budget: budget,
              remaining: remaining,
              percent: percent,
            ),
          const SizedBox(height: 10),
          _buildProjectedBalanceRow(summary),
        ],
      ),
    );
  }

  List<Widget> _buildNoBudgetContent() => const [
    Text(
      'Belum ada anggaran untuk periode ini. Atur anggaran agar sisa dan '
      'status risiko dapat dihitung.',
      style: TextStyle(
        fontSize: 11.5,
        color: AppColors.textSecondary,
        height: 1.4,
      ),
    ),
  ];

  List<Widget> _buildBudgetContent(
    DashboardSummary summary, {
    required double budget,
    required double remaining,
    required double percent,
  }) {
    return [
      Wrap(
        spacing: 18,
        runSpacing: 10,
        children: [
          _buildMiniMetric(
            label: 'Batas Anggaran',
            value: formatRupiah(budget),
            color: AppColors.darkNavy,
          ),
          _buildMiniMetric(
            label: 'Sisa Anggaran Nyata',
            value: formatRupiah(remaining),
            color: remaining < 0 ? AppColors.dangerDark : AppColors.successDark,
          ),
        ],
      ),
      const SizedBox(height: 10),
      ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(
          value: percent / 100,
          minHeight: 6,
          backgroundColor: Colors.white,
          valueColor: AlwaysStoppedAnimation<Color>(
            DashboardView.riskColor(summary),
          ),
        ),
      ),
      const SizedBox(height: 6),
      Text(
        'Terpakai ${percent.toStringAsFixed(1)}%',
        style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
      ),
    ];
  }

  /// Baris proyeksi saldo akhir bulan.
  ///
  /// Angka `projected_end_balance` hanya ditampilkan bila model berjalan dan
  /// snapshot tidak usang; jika tidak, yang muncul adalah penjelasan alasannya.
  Widget _buildProjectedBalanceRow(DashboardSummary summary) {
    final canShow = DashboardView.canShowEndBalancePrediction(summary);
    final stale = DashboardView.isStale(summary);
    final reason = stale
        ? 'Proyeksi akhir bulan perlu diperbarui karena data berubah.'
        : DashboardView.modelStatusMessage(summary);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(
            canShow ? Icons.auto_graph_rounded : Icons.info_outline_rounded,
            size: 14,
            color: canShow ? AppColors.stepIndicator : AppColors.textMuted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              canShow
                  ? 'Proyeksi Saldo Akhir Bulan'
                  : (reason.isEmpty
                        ? 'Proyeksi akhir bulan belum tersedia.'
                        : reason),
              style: TextStyle(
                fontSize: 10.5,
                color: canShow
                    ? AppColors.textSecondary
                    : AppColors.textSecondary,
                height: 1.35,
              ),
            ),
          ),
          if (canShow)
            Text(
              formatRupiah(DashboardView.projectedEndBalance(summary)),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: AppColors.stepIndicator,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMiniMetric({
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  PillTagVariant _riskVariant(RiskStatus status) => switch (status) {
    RiskStatus.safe => PillTagVariant.success,
    RiskStatus.warning => PillTagVariant.warning,
    RiskStatus.overbudget => PillTagVariant.danger,
  };

  // ── Grafik tren harian (Bagian D) ──────────────────────────────────────

  /// Kartu grafik tren harian dari `daily_trend`.
  ///
  /// Backend hanya menyediakan tren **harian untuk bulan yang diminta**,
  /// sehingga tidak ada seri mingguan atau enam bulan. Bila deret kosong,
  /// kartu menampilkan keadaan kosong alih-alih grafik karangan.
  Widget _buildTrendCard(DashboardSummary summary) {
    final points = DashboardView.trendPoints(summary);
    final hasTrend = DashboardView.hasTrend(summary);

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
          const Text(
            'Tren Pengeluaran Harian',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.darkNavy,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            DashboardView.trendSubtitle(summary),
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          if (!hasTrend)
            const StateView.empty(
              compact: true,
              title: 'Grafik belum tersedia',
              message: 'Backend belum mengirim tren harian untuk periode ini.',
              icon: Icons.show_chart_rounded,
            )
          else
            DashboardLineChart(
              showIncomeSeries: false,
              labels: points.map((p) => p.label).toList(growable: false),
              incomeSeries: points
                  .map((p) => p.projected)
                  .toList(growable: false),
              expenseSeries: points
                  .map((p) => p.actual)
                  .toList(growable: false),
              periodLabel: DashboardView.periodeLabel(summary),
              incomeLabel: 'Proyeksi',
              expenseLabel: 'Realisasi',
              incomeColor: AppColors.stepIndicator,
              expenseColor: const Color(0xFFEF4444),
            ),
        ],
      ),
    );
  }

  // ── Wawasan & informasi ML (Bagian F) ──────────────────────────────────

  /// Rekomendasi dari realisasi periode aktif, dengan detail di tab Wawasan.
  Widget _buildInsightsSection(DashboardSummary summary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FinancialRecommendationCard(summary: summary, onTap: _openInsightsPage),
        const SizedBox(height: 10),
        ..._buildMlStatusBanners(summary),
      ],
    );
  }

  /// Informasi pembaruan prediksi yang relevan bagi pengguna.
  List<Widget> _buildMlStatusBanners(DashboardSummary summary) {
    final widgets = <Widget>[];
    if (DashboardView.isStale(summary)) {
      widgets.add(
        _buildNoticeBanner(
          icon: Icons.update_rounded,
          color: AppColors.info,
          background: AppColors.infoLight,
          border: AppColors.blueBorder,
          title: 'Data prediksi perlu diperbarui',
          message:
              'Transaksi atau anggaran berubah setelah prediksi dibuat. '
              'Jalankan ulang prediksi agar angka proyeksi kembali akurat.',
        ),
      );
      widgets.add(const SizedBox(height: 8));
    }
    return widgets;
  }

  Widget _buildNoticeBanner({
    required IconData icon,
    required Color color,
    required Color background,
    required Color border,
    required String title,
    required String message,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Daftar transaksi terbaru dari `recent_transactions`.
  ///
  /// Pemetaan memakai [TransaksiView] — helper yang sama dengan halaman
  /// Transaksi Fase 4.3 — sehingga judul, kategori, nominal, jenis, dan tanggal
  /// konsisten antar halaman. Backend tidak menyimpan jam maupun metode
  /// pembayaran, jadi keduanya tidak ditampilkan.
  Widget _buildRecentTransactionsSection(DashboardSummary summary) {
    final transactions = DashboardView.recentTransactions(summary);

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
              onPressed: _openTransaksiPage,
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
        if (transactions.isEmpty)
          const StateView.empty(
            compact: true,
            title: 'Belum ada transaksi',
            message: 'Transaksi terbaru periode ini akan tampil di sini.',
            icon: Icons.receipt_long_outlined,
          )
        else
          ...transactions.map(
            (transaksi) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _buildTransactionItem(transaksi),
            ),
          ),
      ],
    );
  }

  Widget _buildTransactionItem(Transaction transaksi) {
    final isIncome = transaksi.isIncome;
    final amountText = formatRupiah(
      TransaksiView.nominalBertanda(transaksi),
      showPlusSign: isIncome,
    );
    final amountColor = isIncome ? AppColors.stepIndicator : AppColors.darkNavy;
    final iconColor = isIncome ? AppColors.successDark : AppColors.danger;
    final iconBackground = isIncome
        ? AppColors.successLight
        : AppColors.dangerSoft;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openDetailTransaksi(transaksi),
        child: Container(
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
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isIncome
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                  color: iconColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      TransaksiView.judul(transaksi),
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
                        Text(
                          TransaksiView.namaKategori(transaksi),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          TransaksiView.tanggalLabel(transaksi),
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
              Text(
                amountText,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: amountColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Sheet detail ───────────────────────────────────────────────────────

  /// Lembar status model & peringatan ML.
  ///
  /// Menggantikan daftar notifikasi dummy: isinya diambil dari keadaan
  /// ringkasan yang sebenarnya (`model_status`, `prediction_state`,
  /// `usage_warning`, `income_source`).
  void _showMlNoticeSheet(DashboardSummary? summary) {
    final items = _buildNoticeItems(summary);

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
                            'Status Data FinMind',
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
                    ...items.map(_buildNoticeTile),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<({String title, String message, IconData icon})> _buildNoticeItems(
    DashboardSummary? summary,
  ) {
    if (summary == null) {
      return const [
        (
          title: 'Belum ada data',
          message: 'Ringkasan periode ini belum dimuat.',
          icon: Icons.info_outline_rounded,
        ),
      ];
    }

    final items = <({String title, String message, IconData icon})>[];
    final modelMessage = DashboardView.modelStatusMessage(summary);
    items.add((
      title: 'Status Model',
      message: modelMessage.isEmpty
          ? 'Model prediksi aktif dan siap digunakan.'
          : modelMessage,
      icon: Icons.memory_rounded,
    ));
    items.add((
      title: 'Kesegaran Prediksi',
      message:
          'Snapshot prediksi: ${DashboardView.predictionStateLabel(summary)}.',
      icon: Icons.update_rounded,
    ));
    if (DashboardView.incomeIsEstimated(summary)) {
      items.add((
        title: 'Sumber Pemasukan',
        message:
            'Angka pemasukan berasal dari '
            '${DashboardView.incomeSourceLabel(summary).toLowerCase()}, '
            'bukan realisasi transaksi.',
        icon: Icons.payments_outlined,
      ));
    }
    return items;
  }

  Widget _buildNoticeTile(
    ({String title, String message, IconData icon}) item,
  ) {
    return Container(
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
            child: Icon(item.icon, size: 18, color: AppColors.accentBlue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkNavy,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.message,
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
    );
  }
}
