import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/common/widgets/scaffold_with_navbar.dart';
import 'package:finmind/common/widgets/state_view.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/formatters.dart';

class _TransaksiDummyItem {
  const _TransaksiDummyItem({
    required this.title,
    required this.category,
    required this.waktu,
    required this.nominal,
  });

  final String title;
  final CategoryItem category;
  final String waktu;
  final double nominal;

  bool get isIncome => category.type == TransactionType.income;
}

class TransaksiPage extends StatefulWidget {
  const TransaksiPage({super.key});

  @override
  State<TransaksiPage> createState() => _TransaksiPageState();
}

class _TransaksiPageState extends State<TransaksiPage> {
  static const int _currentIndex = 1;
  static const String _filterAll = 'Semua';
  static const String _filterExpense = 'Pengeluaran';
  static const String _filterIncome = 'Pemasukan';

  final TextEditingController _searchController = TextEditingController();
  String _filterAktif = _filterAll;
  String _searchQuery = '';

  late final List<_TransaksiDummyItem> _semuaTransaksi = [
    const _TransaksiDummyItem(
      title: 'Kantin Fakultas Teknik',
      category: AppConstants.catMakanan,
      waktu: 'Hari Ini, 12:35 • QRIS GoPay',
      nominal: 18000,
    ),
    const _TransaksiDummyItem(
      title: 'Top Up Saldo Flazz',
      category: AppConstants.catTransportasi,
      waktu: 'Hari Ini, 07:15 • Flazz Mandiri',
      nominal: 25000,
    ),
    const _TransaksiDummyItem(
      title: 'Transfer Honor Magang',
      category: AppConstants.catGajiMagang,
      waktu: 'Kemarin, 16:40 • Bank BNI',
      nominal: 800000,
    ),
    _TransaksiDummyItem(
      title: 'Kiriman Uang Saku Ortu',
      category: AppConstants.catUangSaku,
      waktu: '${formatTanggal(DateTime(2024, 10, 26))} • Bank BRI',
      nominal: 1500000,
    ),
    const _TransaksiDummyItem(
      title: 'Fotokopi Diktat Kalkulus',
      category: AppConstants.catKuliah,
      waktu: 'Kemarin, 13:10 • Tunai',
      nominal: 15000,
    ),
    const _TransaksiDummyItem(
      title: 'Kopi Susu Belajar Bersama',
      category: AppConstants.catHiburan,
      waktu: 'Kemarin, 10:05 • QRIS Dana',
      nominal: 22000,
    ),
    _TransaksiDummyItem(
      title: 'Paket Data Internet Edukasi',
      category: AppConstants.catKosTagihan,
      waktu: '${formatTanggal(DateTime(2024, 10, 20))} • ShopeePay',
      nominal: 75000,
    ),
  ];

  late final List<String> _filterOptions = [
    _filterAll,
    _filterExpense,
    _filterIncome,
    AppConstants.catUangSaku.name,
    AppConstants.catGajiMagang.name,
    ...AppConstants.expenseCategories.take(6).map((cat) => cat.name),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _filterAktif = _filterAll;
      _searchQuery = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppConstants.responsiveHorizontalPadding(
      MediaQuery.sizeOf(context).width,
    );
    final query = _searchQuery.trim().toLowerCase();

    final transaksiTampil = _semuaTransaksi.where((item) {
      final matchesFilter = switch (_filterAktif) {
        _filterAll => true,
        _filterExpense => !item.isIncome,
        _filterIncome => item.isIncome,
        _ => item.category.name == _filterAktif,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      return item.title.toLowerCase().contains(query) ||
          item.category.name.toLowerCase().contains(query) ||
          item.waktu.toLowerCase().contains(query);
    }).toList();

    return ScaffoldWithNavBar(
      currentIndex: _currentIndex,
      backgroundColor: AppColors.background,
      appBar: const FinMindAppBar(
        badgeText: AppConstants.defaultSemesterBadge,
        hasUnreadNotification: true,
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
            10.0,
            horizontalPad,
            AppConstants.bottomScrollPadding,
          ),
          children: [
            // Kolom Pencarian + Tombol Reset/Filter
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      hintText: 'Cari transaksi atau catatan..',
                      hintStyle: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                      filled: true,
                      fillColor: AppColors.surfaceSecondary,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Material(
                  color: AppColors.lightBlueBackground,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _resetFilters,
                    child: const Tooltip(
                      message: 'Reset Filter',
                      child: SizedBox(
                        width: 46,
                        height: 46,
                        child: Icon(
                          Icons.tune_rounded,
                          color: AppColors.primaryLight,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Filter Kategori dari AppConstants
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(right: 8),
                physics: const BouncingScrollPhysics(),
                itemCount: _filterOptions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  return _buildFilterChip(_filterOptions[index]);
                },
              ),
            ),
            const SizedBox(height: 18),

            // Card Arus Kas
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.cardBorder),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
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
                        child: Row(
                          children: [
                            Icon(
                              Icons.circle,
                              size: 8,
                              color: AppColors.primaryDark,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Arus Kas • Oktober 2024',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const PillTag(
                        label: 'Bulan Berjalan',
                        variant: PillTagVariant.neutral,
                        fontSize: 10,
                        padding: EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _buildKolomArusKas(
                          'Pemasukan',
                          formatRupiah(3800000),
                          AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildKolomArusKas(
                          'Pengeluaran',
                          formatRupiah(1350000),
                          AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildKolomArusKas(
                          'Sisa Saldo',
                          formatRupiah(2450000),
                          AppColors.accentBlue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: AppColors.blueBorder,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 35,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.primaryNavy,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const Expanded(flex: 65, child: SizedBox()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Daftar Transaksi Dinamis
            if (transaksiTampil.isEmpty)
              StateView.empty(
                compact: true,
                title: 'Tidak Ada Transaksi',
                message:
                    'Tidak ditemukan transaksi untuk filter "$_filterAktif".',
                actionLabel: 'Reset Filter',
                onAction: _resetFilters,
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: transaksiTampil.length,
                itemBuilder: (context, index) {
                  return _buildTransactionItem(transaksiTampil[index]);
                },
              ),

            const SizedBox(height: 16),
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: AppColors.lightBlueBackground,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.cloud_done_outlined,
                    color: AppColors.accentBlue,
                    size: 16,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Semua catatan transaksi sinkron & aman',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _filterAktif == label;
    return GestureDetector(
      onTap: () => setState(() => _filterAktif = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryNavy
              : AppColors.lightBlueBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primaryNavy : AppColors.primarySoft,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isSelected
                ? AppColors.textOnPrimary
                : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildKolomArusKas(String judul, String nominal, Color warnaNominal) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          judul,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            nominal,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: warnaNominal,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionItem(_TransaksiDummyItem item) {
    final amountText = formatRupiah(
      item.isIncome ? item.nominal : -item.nominal,
      showPlusSign: item.isIncome,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: item.category.backgroundColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              item.category.icon,
              color: item.category.color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    PillTag.fromCategory(
                      item.category,
                      fontSize: 9.5,
                    ),
                    Text(
                      item.waktu,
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
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: item.isIncome
                  ? AppColors.stepIndicator
                  : AppColors.primaryDark,
            ),
          ),
        ],
      ),
    );
  }
}
