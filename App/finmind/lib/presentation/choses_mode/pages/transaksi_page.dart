import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/common/widgets/scaffold_with_navbar.dart';
import 'package:finmind/common/widgets/state_view.dart';
// `AppConstants` mendeklarasikan enum `TransactionType` sendiri (warisan UI
// lama). Yang dipakai di sini adalah milik `api_enums.dart` agar `jenis`
// konsisten dengan kontrak backend, jadi versi lama disembunyikan.
import 'package:finmind/core/configs/app_constants.dart' hide TransactionType;
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/category.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/presentation/bloc/category/category_cubit.dart';
import 'package:finmind/presentation/bloc/category/category_state.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_state.dart';
import 'package:finmind/presentation/choses_mode/pages/detail_transaksi_page.dart';
import 'package:finmind/presentation/helpers/category_visual_mapper.dart';
import 'package:finmind/presentation/helpers/transaksi_view.dart';

/// Daftar transaksi yang bersumber dari `GET /api/transactions`.
///
/// Seluruh data dummy sudah dihapus. Filter yang dikirim ke backend hanya
/// parameter yang memang didukung kontrak: `target_month` (`YYYY-MM`) dan
/// `jenis`. Filter kategori dikirim sebagai `kategori` berisi `Category.nama`
/// apa adanya, sedangkan pencarian teks dilakukan **lokal** karena backend tidak
/// menyediakan parameter `q`.
class TransaksiPage extends StatefulWidget {
  const TransaksiPage({super.key});

  /// Key chip filter untuk kategori dengan nama [nama].
  static Key filterChipKey(String nama) => Key('filter-chip-$nama');

  /// Key chip "Semua".
  static const Key filterAllKey = Key('filter-chip-Semua');

  /// Key tombol pemilih periode bulan.
  static const Key monthPickerKey = Key('transaksi-month-picker');

  /// Key kolom pencarian.
  static const Key searchFieldKey = Key('transaksi-search');

  /// Key pembungkus daftar yang mendukung pull-to-refresh.
  static const Key refreshIndicatorKey = Key('transaksi-refresh');

  /// Key item transaksi dengan id [id].
  static Key itemKey(int id) => Key('transaksi-item-$id');

  /// Key tombol "Coba Lagi" pada state gagal.
  static const Key retryButtonKey = Key('transaksi-retry');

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

  @override
  void initState() {
    super.initState();
    // Data transaksi dan kategori dimuat setelah frame pertama agar `emit`
    // tidak terjadi saat tree sedang dibangun.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ensureCategoriesLoaded();
      _ensureTransactionsLoaded();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Memuat kategori untuk chip filter bila belum ada.
  void _ensureCategoriesLoaded() {
    final cubit = context.read<CategoryCubit>();
    if (cubit.state.status == CategoryStatus.initial) {
      cubit.load();
    }
  }

  /// Memuat transaksi bila belum pernah dimuat.
  ///
  /// Menghindari request berulang saat pengguna berpindah tab lalu kembali,
  /// karena `TransactionCubit` dipakai bersama seluruh halaman.
  void _ensureTransactionsLoaded() {
    final cubit = context.read<TransactionCubit>();
    if (cubit.state.status == TransactionStatus.initial) {
      cubit.load();
    }
  }

  /// Menerapkan filter aktif ke cubit sehingga backend yang menyaring.
  Future<void> _terapkanFilter() async {
    final cubit = context.read<TransactionCubit>();
    await cubit.load(
      targetMonth: cubit.state.targetMonth,
      jenis: _jenisFilterAktif(),
      kategori: _kategoriFilterAktif(),
    );
  }

  /// Jenis yang dikirim ke backend sesuai chip aktif.
  TransactionType? _jenisFilterAktif() => switch (_filterAktif) {
    _filterExpense => TransactionType.expense,
    _filterIncome => TransactionType.income,
    // "Semua" dan chip kategori tidak membatasi jenis; kategori pengeluaran
    // hanya menghasilkan pengeluaran dan sebaliknya.
    _ => null,
  };

  /// Nama kategori yang dikirim ke backend, atau `null` bila chip bukan kategori.
  ///
  /// Nilainya diambil langsung dari chip (yang berasal dari `Category.nama`)
  /// sehingga identik dengan nilai tersimpan di server.
  String? _kategoriFilterAktif() {
    if (_filterAktif == _filterAll ||
        _filterAktif == _filterExpense ||
        _filterAktif == _filterIncome) {
      return null;
    }
    return _filterAktif;
  }

  Future<void> _resetFilters() async {
    _searchController.clear();
    setState(() {
      _filterAktif = _filterAll;
      _searchQuery = '';
    });
    await _terapkanFilter();
  }

  // ---------------------------------------------------------------- periode

  Future<void> _pilihBulan() async {
    final cubit = context.read<TransactionCubit>();
    final sekarang = DateTime.now();
    final bulanAktif = cubit.state.targetMonth;
    final awal = bulanAktif == null
        ? sekarang
        : (DatePeriod.tryParseApiDate('$bulanAktif-01') ?? sekarang);

    final dipilih = await showDatePicker(
      context: context,
      initialDate: DateTime(awal.year, awal.month),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030, 12),
      helpText: 'Pilih Periode Bulan',
      initialDatePickerMode: DatePickerMode.year,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryNavy,
              onPrimary: Colors.white,
              onSurface: AppColors.primaryDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (!mounted || dipilih == null) return;

    // Backend memakai `YYYY-MM`, bukan label tampilan.
    await cubit.load(
      targetMonth: DatePeriod.toApiMonth(dipilih),
      jenis: _jenisFilterAktif(),
      kategori: _kategoriFilterAktif(),
    );
  }

  /// Menghapus filter bulan sehingga seluruh periode dimuat.
  Future<void> _hapusFilterBulan() async {
    final cubit = context.read<TransactionCubit>();
    await cubit.load(
      jenis: _jenisFilterAktif(),
      kategori: _kategoriFilterAktif(),
    );
  }

  /// Menyaring daftar dari cubit secara lokal untuk pencarian teks.
  ///
  /// Pencarian tidak pernah mengubah [TransactionState.transactions]; hasilnya
  /// hanya daftar turunan sehingga data sumber tetap utuh.
  List<Transaction> _cariLokal(List<Transaction> sumber) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return sumber;
    return sumber.where((transaksi) {
      return TransaksiView.judul(transaksi).toLowerCase().contains(query) ||
          transaksi.kategori.toLowerCase().contains(query) ||
          transaksi.catatan.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _bukaDetail(Transaction transaksi) async {
    final berubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => DetailTransaksiPage(transaksi: transaksi),
      ),
    );
    // `TransactionCubit` sudah memuat ulang daftar setelah ubah/hapus, jadi di
    // sini cukup memastikan tampilan ikut diperbarui.
    if (!mounted || berubah != true) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppConstants.responsiveHorizontalPadding(
      MediaQuery.sizeOf(context).width,
    );

    return ScaffoldWithNavBar(
      currentIndex: _currentIndex,
      backgroundColor: AppColors.background,
      appBar: const FinMindAppBar(
        badgeText: AppConstants.defaultSemesterBadge,
        hasUnreadNotification: true,
      ),
      body: BlocBuilder<TransactionCubit, TransactionState>(
        builder: (context, state) {
          final transaksiTampil = _cariLokal(state.transactions);

          return ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              scrollbars: false,
              dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse},
            ),
            child: RefreshIndicator(
              key: TransaksiPage.refreshIndicatorKey,
              color: AppColors.primary,
              onRefresh: () => context.read<TransactionCubit>().refresh(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: ClampingScrollPhysics(),
                ),
                padding: EdgeInsets.fromLTRB(
                  horizontalPad,
                  10.0,
                  horizontalPad,
                  AppConstants.bottomScrollPadding,
                ),
                children: [
                  _buildSearchRow(),
                  const SizedBox(height: 14),
                  _buildCategoryFilters(),
                  const SizedBox(height: 14),
                  _buildPeriodRow(state),
                  const SizedBox(height: 18),
                  _buildArusKasCard(state),
                  const SizedBox(height: 20),
                  _buildDaftar(state, transaksiTampil),
                  const SizedBox(height: 16),
                  _buildSinkronFooter(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ------------------------------------------------------------ komponen UI

  Widget _buildSearchRow() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            key: TransaksiPage.searchFieldKey,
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
    );
  }

  Widget _buildCategoryFilters() {
    return BlocBuilder<CategoryCubit, CategoryState>(
      builder: (context, state) {
        final kategoriFilter = _filterOptionsFrom(state);
        return SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(right: 8),
            physics: const BouncingScrollPhysics(),
            itemCount: kategoriFilter.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              return _buildFilterChip(kategoriFilter[index]);
            },
          ),
        );
      },
    );
  }

  /// Baris periode aktif + tombol pilih bulan (`YYYY-MM`).
  Widget _buildPeriodRow(TransactionState state) {
    final bulan = state.targetMonth;
    final label = bulan == null
        ? 'Seluruh Periode'
        : DatePeriod.monthLabel(bulan, long: true);
    final isFiltered = bulan != null;

    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            key: TransaksiPage.monthPickerKey,
            onTap: _pilihBulan,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isFiltered
                      ? AppColors.primaryNavy
                      : AppColors.cardBorder,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_month_outlined,
                    size: 16,
                    color: isFiltered
                        ? AppColors.primaryNavy
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isFiltered
                            ? AppColors.primaryNavy
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (isFiltered) ...[
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _hapusFilterBulan,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.lightBlueBackground,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'Semua Bulan',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryLight,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// Kartu arus kas dari data nyata pada daftar yang sedang ditampilkan.
  Widget _buildArusKasCard(TransactionState state) {
    final bulan = state.targetMonth;
    final judulBulan = bulan == null
        ? 'Seluruh Periode'
        : DatePeriod.monthLabel(bulan, long: true);

    return Container(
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
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      Icons.circle,
                      size: 8,
                      color: AppColors.primaryDark,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Arus Kas â€¢ $judulBulan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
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
              PillTag(
                label: '${state.transactions.length} Transaksi',
                variant: PillTagVariant.neutral,
                fontSize: 10,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _buildKolomArusKas(
                  'Pemasukan',
                  formatRupiah(state.totalIncome),
                  AppColors.primaryDark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildKolomArusKas(
                  'Pengeluaran',
                  formatRupiah(state.totalExpense),
                  AppColors.primaryDark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildKolomArusKas(
                  'Sisa Saldo',
                  formatRupiah(state.netCashflow),
                  AppColors.accentBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _buildArusKasBar(state),
        ],
      ),
    );
  }

  /// Bar proporsi pengeluaran terhadap total arus kas.
  Widget _buildArusKasBar(TransactionState state) {
    final total = state.totalIncome + state.totalExpense;
    final rasioKeluar = total <= 0 ? 0.0 : state.totalExpense / total;
    final flexKeluar = (rasioKeluar * 100).round().clamp(0, 100);
    final flexMasuk = 100 - flexKeluar;

    return Container(
      height: 6,
      decoration: BoxDecoration(
        color: AppColors.blueBorder,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          if (flexMasuk > 0)
            Expanded(
              flex: flexMasuk,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.primaryNavy,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          if (flexKeluar > 0)
            Expanded(
              flex: flexKeluar,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.accentBlue,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Menampilkan daftar sesuai status cubit.
  Widget _buildDaftar(TransactionState state, List<Transaction> items) {
    // `initial` dan `loading` diperlakukan sama: belum ada yang bisa tampilkan.
    if (state.status == TransactionStatus.initial || state.isLoading) {
      return const StateView.loading(
        compact: true,
        title: 'Memuat transaksi',
        message: 'Mengambil catatan transaksi dari server...',
      );
    }

    if (state.hasError) {
      return StateView.error(
        key: TransaksiPage.retryButtonKey,
        compact: true,
        title: 'Transaksi gagal dimuat',
        message:
            state.error?.message ??
            'Tidak dapat mengambil daftar transaksi. Periksa koneksi Anda.',
        actionLabel: 'Coba Lagi',
        onRetry: _terapkanFilter,
      );
    }

    if (items.isEmpty) {
      return _buildEmptyState(state);
    }

    return Column(children: _buildGroupedSections(items));
  }

  Widget _buildEmptyState(TransactionState state) {
    final adaFilter = state.hasActiveFilter || _searchQuery.trim().isNotEmpty;
    if (adaFilter) {
      return StateView.empty(
        compact: true,
        title: 'Tidak Ada Transaksi',
        message: _pesanKosong(state),
        actionLabel: 'Reset Filter',
        onAction: _resetFilters,
      );
    }
    return const StateView.empty(
      compact: true,
      title: 'Belum Ada Transaksi',
      message:
          'Catatan transaksi akan tampil di sini setelah Anda '
          'menambahkan pemasukan atau pengeluaran.',
    );
  }

  /// Menjelaskan filter mana yang membuat daftar kosong.
  String _pesanKosong(TransactionState state) {
    final bagian = <String>[];
    final query = _searchQuery.trim();
    if (query.isNotEmpty) bagian.add('pencarian "$query"');
    if (state.targetMonth != null) {
      bagian.add('periode ${DatePeriod.monthLabel(state.targetMonth!)}');
    }
    final kategori = _kategoriFilterAktif();
    if (kategori != null) bagian.add('kategori "$kategori"');
    final jenis = _jenisFilterAktif();
    if (jenis != null) bagian.add('jenis ${jenis.apiValue}');
    if (bagian.isEmpty) {
      return 'Tidak ditemukan transaksi untuk filter yang dipilih.';
    }
    return 'Tidak ditemukan transaksi untuk ${bagian.join(', ')}.';
  }

  List<Widget> _buildGroupedSections(List<Transaction> items) {
    final widgets = <Widget>[];

    for (final group in TransaksiView.urutanGroup) {
      final groupItems = items
          .where((item) => TransaksiView.groupOf(item) == group)
          .toList();
      if (groupItems.isEmpty) continue;

      final netTotal = groupItems.fold<double>(
        0,
        (sum, item) => sum + item.signedNominal,
      );
      final hasIncome = groupItems.any((item) => item.isIncome);

      final icon = switch (group) {
        TransaksiGroup.hariIni => Icons.calendar_today_outlined,
        TransaksiGroup.kemarin => Icons.history_rounded,
        TransaksiGroup.mingguIni => Icons.date_range_outlined,
        TransaksiGroup.lebihLama => Icons.inventory_2_outlined,
      };
      final title = TransaksiView.groupTitle(group, groupItems);

      final totalLabel = hasIncome && netTotal > 0
          ? '${formatRupiah(netTotal, showPlusSign: true)} Net'
          : formatRupiah(netTotal, showPlusSign: true);

      if (widgets.isNotEmpty) {
        widgets.add(const SizedBox(height: 10));
      }

      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Icon(icon, size: 15, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                totalLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: netTotal >= 0
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );

      for (final item in groupItems) {
        widgets.add(_buildTransactionItem(item));
      }
    }
    return widgets;
  }

  /// Menyusun daftar chip filter dari state kategori backend.
  ///
  /// Tiga chip pertama selalu ada (Semua/Pengeluaran/Pemasukan) agar filter
  /// dasar tetap bisa dipakai meski kategori gagal dimuat. Chip kategori hanya
  /// memakai `Category.nama` apa adanya, sehingga nilai yang dikirim sebagai
  /// `kategori` ke API identik dengan yang tampil di layar.
  List<String> _filterOptionsFrom(CategoryState state) {
    return <String>[
      _filterAll,
      _filterExpense,
      _filterIncome,
      ...state.categories.map((category) => category.nama),
    ];
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _filterAktif == label;
    return GestureDetector(
      key: TransaksiPage.filterChipKey(label),
      onTap: () {
        if (_filterAktif == label) return;
        setState(() => _filterAktif = label);
        // Perubahan chip memuat data sesuai parameter baru.
        _terapkanFilter();
      },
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
          style: const TextStyle(
            fontSize: 10.5,
            color: AppColors.textSecondary,
          ),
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

  Widget _buildSinkronFooter() {
    return Column(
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
    );
  }

  /// Item transaksi dari DTO [Transaction].
  ///
  /// Yang ditampilkan hanya field yang tersedia di backend: judul (dari
  /// catatan), nama kategori, tanggal, dan nominal. Jam serta metode pembayaran
  /// sengaja tidak ada karena tidak disimpan server.
  Widget _buildTransactionItem(Transaction transaksi) {
    final kat = _cariKategori(transaksi.kategori);
    final warna = CategoryVisualMapper.colorFor(kat?.warna);
    final background = CategoryVisualMapper.backgroundFor(kat?.warna);
    final ikon = CategoryVisualMapper.iconFor(kat?.ikon);
    final amountText = formatRupiah(
      transaksi.signedNominal,
      showPlusSign: transaksi.isIncome,
    );

    return GestureDetector(
      key: TransaksiPage.itemKey(transaksi.id),
      onTap: () => _bukaDetail(transaksi),
      child: Container(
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
                color: background,
                shape: BoxShape.circle,
              ),
              child: Icon(ikon, color: warna, size: 20),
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
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      PillTag(
                        label: TransaksiView.namaKategori(transaksi),
                        textColor: warna,
                        backgroundColor: background,
                        fontSize: 9.5,
                      ),
                      Text(
                        TransaksiView.tanggalLabel(transaksi),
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
                color: transaksi.isIncome
                    ? AppColors.stepIndicator
                    : AppColors.primaryDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Mencari kategori dari state [CategoryCubit] berdasarkan nama.
  ///
  /// Transaksi hanya menyimpan nama kategori, jadi ikon/warna diambil dari
  /// daftar kategori yang sudah dimuat. Bila tidak ditemukan, mapper memakai
  /// nilai fallback yang aman.
  Category? _cariKategori(String nama) {
    final target = nama.trim().toLowerCase();
    if (target.isEmpty) return null;
    for (final category in context.read<CategoryCubit>().state.categories) {
      if (category.nama.trim().toLowerCase() == target) return category;
    }
    return null;
  }
}
