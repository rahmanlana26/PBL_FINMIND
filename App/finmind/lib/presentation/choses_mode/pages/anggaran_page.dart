import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:finmind/common/widgets/button/basic_app_button.dart';
import 'package:finmind/common/widgets/cards/insight_card.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/common/widgets/scaffold_with_navbar.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/formatters.dart';

import 'rekomendasi_keuangan_page.dart';

class _AnggaranItem {
  _AnggaranItem({
    required this.id,
    required this.category,
    required this.terpakai,
    required this.batas,
  });

  final String id;
  final CategoryItem category;
  final double terpakai;
  double batas;

  double get rasio => (terpakai / (batas > 0 ? batas : 1)).clamp(0.0, 1.0);
  int get persen => ((terpakai / (batas > 0 ? batas : 1)) * 100).round();
  double get sisa => batas - terpakai;
  bool get isMelebihi => terpakai >= batas;
  bool get isWaspada => !isMelebihi && rasio >= 0.8;

  String get catatan {
    final status = sisa >= 0
        ? 'Sisa ${formatRupiah(sisa)}'
        : 'Lebih ${formatRupiah(sisa.abs())}';
    return '$persen% terpakai • $status';
  }
}

class AnggaranPage extends StatefulWidget {
  const AnggaranPage({super.key});

  @override
  State<AnggaranPage> createState() => _AnggaranPageState();
}

class _AnggaranPageState extends State<AnggaranPage> {
  static const int _currentIndex = 2; // Tab Anggaran aktif
  String _selectedPeriod = 'Bulan Ini';

  final double _totalBatasAnggaran = 2450000;

  final List<_AnggaranItem> _daftarAnggaran = [
    _AnggaranItem(
      id: '1',
      category: AppConstants.catMakanan,
      terpakai: 850000,
      batas: 1000000,
    ),
    _AnggaranItem(
      id: '2',
      category: AppConstants.catTransportasi,
      terpakai: 210000,
      batas: 350000,
    ),
    _AnggaranItem(
      id: '3',
      category: AppConstants.catKuliah,
      terpakai: 320000,
      batas: 500000,
    ),
    _AnggaranItem(
      id: '4',
      category: AppConstants.catKosTagihan,
      terpakai: 125000,
      batas: 150000,
    ),
    _AnggaranItem(
      id: '5',
      category: AppConstants.catHiburan,
      terpakai: 380000,
      batas: 450000,
    ),
  ];

  double get _totalTerpakai =>
      _daftarAnggaran.fold(0.0, (sum, item) => sum + item.terpakai);

  void _tampilkanModalTambahAnggaran() {
    CategoryItem selectedCategory = AppConstants.catKesehatan;
    final TextEditingController batasController = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
                left: 20,
                right: 20,
                top: 16,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Buat Anggaran Baru',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryDark,
                              ),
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
                      const Text(
                        'Pilih Kategori Pengeluaran',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: AppConstants.expenseCategories.map((cat) {
                          final isSelected = cat.id == selectedCategory.id;
                          return GestureDetector(
                            onTap: () =>
                                setModalState(() => selectedCategory = cat),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primaryNavy
                                    : AppColors.background,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primaryNavy
                                      : AppColors.cardBorder,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    cat.icon,
                                    size: 15,
                                    color: isSelected
                                        ? Colors.white
                                        : cat.color,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    cat.name,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.primaryDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Batas Nominal Anggaran (Rp)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: batasController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          hintText: 'Contoh: 500000',
                          prefixText: 'Rp ',
                          prefixStyle: TextStyle(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      BasicAppButton(
                        title: 'Simpan Anggaran',
                        height: 48,
                        backgroundColor: AppColors.primaryNavy,
                        onPressed: () {
                          final double nominal =
                              double.tryParse(
                                batasController.text.replaceAll('.', '').trim(),
                              ) ??
                              0;
                          if (nominal <= 0) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Masukkan batas nominal anggaran yang valid!',
                                ),
                              ),
                            );
                            return;
                          }

                          setState(() {
                            final existingIdx = _daftarAnggaran.indexWhere(
                              (e) => e.category.id == selectedCategory.id,
                            );
                            if (existingIdx != -1) {
                              _daftarAnggaran[existingIdx].batas = nominal;
                            } else {
                              _daftarAnggaran.add(
                                _AnggaranItem(
                                  id: DateTime.now().millisecondsSinceEpoch
                                      .toString(),
                                  category: selectedCategory,
                                  terpakai: 0,
                                  batas: nominal,
                                ),
                              );
                            }
                          });

                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Anggaran "${selectedCategory.name}" berhasil disimpan!',
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _tampilkanModalEdit(_AnggaranItem item) {
    final TextEditingController batasController = TextEditingController(
      text: item.batas.toInt().toString(),
    );

    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Sesuaikan ${item.category.name}',
            style: const TextStyle(
              color: AppColors.primaryDark,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ubah batas maksimal pengeluaran:',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: batasController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  prefixText: 'Rp ',
                  prefixStyle: TextStyle(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'Batal',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            SizedBox(
              width: 110,
              height: 40,
              child: BasicAppButton(
                title: 'Simpan',
                height: 40,
                backgroundColor: AppColors.primaryNavy,
                borderRadius: 10,
                onPressed: () {
                  final double? batasBaru = double.tryParse(
                    batasController.text.replaceAll('.', '').trim(),
                  );
                  if (batasBaru != null && batasBaru > 0) {
                    setState(() {
                      item.batas = batasBaru;
                    });
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Batas anggaran berhasil diperbarui!'),
                      ),
                    );
                  }
                },
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final double persentaseTotal = (_totalTerpakai / _totalBatasAnggaran).clamp(
      0.0,
      1.0,
    );
    final double sisaTotal = _totalBatasAnggaran - _totalTerpakai;
    final double horizontalPad = AppConstants.responsiveHorizontalPadding(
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
              content: Text('Tidak ada pemberitahuan anggaran baru.'),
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
            // Header Judul Page & Filter Periode
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rencana Anggaran',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Kontrol pengeluaran agar hemat & terarah',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                PopupMenuButton<String>(
                  initialValue: _selectedPeriod,
                  onSelected: (String val) {
                    setState(() => _selectedPeriod = val);
                  },
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'Bulan Ini',
                      child: Text('Bulan Ini (Okt 2024)'),
                    ),
                    PopupMenuItem(
                      value: 'Bulan Lalu',
                      child: Text('Bulan Lalu (Sep 2024)'),
                    ),
                    PopupMenuItem(
                      value: 'Semester',
                      child: Text('Satu Semester'),
                    ),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.lightBlueBackground,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.primarySoft),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 13,
                          color: AppColors.stepIndicator,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _selectedPeriod,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.stepIndicator,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.arrow_drop_down,
                          size: 16,
                          color: AppColors.stepIndicator,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Kartu Ringkasan Distribusi Beban Anggaran Total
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        child: Text(
                          'Distribusi Beban Anggaran',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'Total Target',
                            style: TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            formatRupiah(_totalBatasAnggaran),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      height: 10,
                      child: LinearProgressIndicator(
                        value: persentaseTotal,
                        backgroundColor: AppColors.surfaceSecondary,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          persentaseTotal > 0.9
                              ? AppColors.danger
                              : AppColors.primaryNavy,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.primaryNavy,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Terpakai: ${formatRupiah(_totalTerpakai)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.accentBlue,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  'Sisa: ${formatRupiah(sisaTotal > 0 ? sisaTotal : 0)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.stepIndicator,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Banner Insight Anggaran Reusable
            InsightCard(
              isHighlightedSurface: true,
              title: 'Wawasan Anggaran FinMind',
              description:
                  'Pola konsumsi menunjukkan pos ${AppConstants.catMakanan.name} mendekati ambang batas aman. Prioritaskan memasak mandiri untuk menghemat hingga ${formatRupiah(150000)}.',
              icon: Icons.lightbulb_outline,
            ),
            const SizedBox(height: 20),

            // Section Header: Daftar Pos Anggaran & Tombol Tambah
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Daftar Pos Anggaran',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: _tampilkanModalTambahAnggaran,
                  icon: const Icon(
                    Icons.add_circle_outline,
                    size: 16,
                    color: AppColors.stepIndicator,
                  ),
                  label: const Text(
                    'Tambah Pos',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.stepIndicator,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // List Pos Anggaran (Kategori dari AppConstants)
            ..._daftarAnggaran.map((item) => _buildBudgetCard(item)),

            const SizedBox(height: 8),

            // Button Aksi: Optimasi Alokasi dengan AI -> RekomendasiKeuanganPage
            BasicAppButton(
              title: 'Optimasi Alokasi dengan AI',
              height: 48,
              isOutlined: true,
              icon: Icons.tune,
              iconSize: 18,
              backgroundColor: AppColors.lightBlueBackground,
              foregroundColor: AppColors.stepIndicator,
              borderColor: AppColors.primarySoft,
              borderRadius: 16,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.stepIndicator,
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const RekomendasiKeuanganPage(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBudgetCard(_AnggaranItem item) {
    final statusVariant = item.isMelebihi
        ? PillTagVariant.danger
        : (item.isWaspada ? PillTagVariant.warning : PillTagVariant.success);
    final statusLabel = item.isMelebihi
        ? 'Melebihi'
        : (item.isWaspada ? 'Waspada' : 'Aman');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.isMelebihi
              ? const Color(0xFFFECACA)
              : AppColors.cardBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: item.category.backgroundColor,
                  borderRadius: BorderRadius.circular(12),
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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.category.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        PillTag(
                          label: statusLabel,
                          variant: statusVariant,
                          fontSize: 9.5,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.catatan,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: item.isMelebihi
                            ? AppColors.dangerDark
                            : AppColors.textSecondary,
                        fontWeight: item.isMelebihi
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                constraints: const BoxConstraints.tightFor(
                  width: 36,
                  height: 36,
                ),
                padding: EdgeInsets.zero,
                icon: const Icon(
                  Icons.edit_note,
                  color: AppColors.textMuted,
                  size: 22,
                ),
                tooltip: 'Sesuaikan Batas',
                onPressed: () => _tampilkanModalEdit(item),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 6,
              child: LinearProgressIndicator(
                value: item.rasio,
                backgroundColor: AppColors.surfaceSecondary,
                valueColor: AlwaysStoppedAnimation<Color>(
                  item.rasio > 0.9 ? AppColors.danger : AppColors.accentBlue,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  formatRupiah(item.terpakai),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Batas: ${formatRupiah(item.batas)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
