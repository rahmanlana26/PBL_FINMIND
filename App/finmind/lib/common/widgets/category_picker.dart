import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finmind/common/widgets/state_view.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/category.dart';
import 'package:finmind/presentation/bloc/category/category_cubit.dart';
import 'package:finmind/presentation/bloc/category/category_state.dart';
import 'package:finmind/presentation/helpers/category_visual_mapper.dart';

/// Gaya sel kategori.
enum CategoryPickerLayout {
  /// Ikon di kiri, nama di kanan. Cocok untuk 2 kolom.
  row,

  /// Ikon di atas, nama di bawah. Cocok untuk 3 kolom.
  column,
}

/// Pemilih kategori transaksi yang bersumber dari `GET /api/categories`.
///
/// Widget ini menangani seluruh siklus hidup pemuatan kategori sehingga halaman
/// formulir cukup menyerahkan [selected] dan [onSelected]:
///
/// | Kondisi | Tampilan |
/// |---|---|
/// | `initial` / `loading` | [StateView.loading] |
/// | `failure` tanpa data | [StateView.error] + tombol coba lagi |
/// | `success` tanpa kategori | [StateView.empty] + tombol muat ulang |
/// | `success` berisi kategori | Grid kategori |
///
/// Daftar dimuat sekali saat widget pertama dibangun (lewat
/// [CategoryCubit.load]) dan dapat disegarkan lewat tombol coba lagi/muat
/// ulang.
///
/// Nama, ikon, dan warna diambil apa adanya dari [Category] sehingga label yang
/// terlihat pengguna identik dengan yang dikirim ke backend.
class CategoryPicker extends StatefulWidget {
  const CategoryPicker({
    super.key,
    required this.jenis,
    required this.selected,
    required this.onSelected,
    this.columns = 2,
    this.childAspectRatio = 2.35,
    this.layout = CategoryPickerLayout.row,
    this.headerLabel,
    this.helperLabel,
  });

  /// Jenis kategori yang diminta ke backend (`pemasukan`/`pengeluaran`).
  ///
  /// Nilai ini diteruskan sebagai query `jenis` sehingga backend yang
  /// menyaring, bukan UI.
  final TransactionType jenis;

  /// Kategori yang sedang dipilih; `null` bila belum ada.
  final Category? selected;

  /// Dipanggil ketika pengguna memilih kategori.
  final ValueChanged<Category> onSelected;

  /// Jumlah kolom grid.
  final int columns;

  /// Rasio lebar:tinggi tiap sel grid.
  final double childAspectRatio;

  /// Gaya tampilan tiap sel kategori.
  final CategoryPickerLayout layout;

  /// Label judul di atas grid; `null` memakai label bawaan sesuai [jenis].
  final String? headerLabel;

  /// Label bantuan kecil di kanan judul.
  final String? helperLabel;

  /// Key tombol coba lagi pada kondisi gagal.
  static const Key retryButtonKey = Key('category-picker-retry');

  /// Key tombol muat ulang pada kondisi kosong.
  static const Key refreshButtonKey = Key('category-picker-refresh');

  /// Membuat key unik untuk sel kategori [id].
  static Key tileKey(int id) => Key('category-tile-$id');

  @override
  State<CategoryPicker> createState() => _CategoryPickerState();
}

class _CategoryPickerState extends State<CategoryPicker> {
  @override
  void initState() {
    super.initState();
    // Dimuat setelah frame pertama agar `emit` tidak terjadi saat tree masih
    // dibangun, dan agar `context` sudah siap untuk `read`.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ensureLoaded();
    });
  }

  /// Memuat daftar bila data untuk jenis ini belum tersedia.
  ///
  /// `CategoryCubit` dipakai bersama seluruh halaman, jadi bila data untuk
  /// jenis yang sama sudah ada (mis. halaman dibuka ulang) tidak perlu request
  /// tambahan.
  void _ensureLoaded() {
    final cubit = context.read<CategoryCubit>();
    final state = cubit.state;
    if (state.isLoading) return;
    final hasMatchingData =
        state.hasData &&
        state.categories.isNotEmpty &&
        state.categories.every((c) => c.jenis == widget.jenis);
    if (hasMatchingData) return;
    cubit.load(jenis: widget.jenis);
  }

  Future<void> _reload() async {
    if (!mounted) return;
    await context.read<CategoryCubit>().load(jenis: widget.jenis);
  }

  /// Kategori yang ditampilkan: hanya yang sesuai jenis formulir.
  List<Category> _visibleCategories(CategoryState state) {
    return switch (widget.jenis) {
      TransactionType.income => state.incomes,
      TransactionType.expense => state.expenses,
    };
  }

  String get _defaultHeader => switch (widget.jenis) {
    TransactionType.income => 'Kategori Pemasukan',
    TransactionType.expense => 'Pilih Kategori Belanja',
  };

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CategoryCubit, CategoryState>(
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.categories != current.categories,
      builder: (context, state) {
        final categories = _visibleCategories(state);
        final header = widget.headerLabel ?? _defaultHeader;
        final helper =
            widget.helperLabel ??
            (state.hasData ? '${categories.length} Kategori' : 'Memuat...');

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    header,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  helper,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildBody(state, categories),
          ],
        );
      },
    );
  }

  Widget _buildBody(CategoryState state, List<Category> categories) {
    // `initial` dan `loading` diperlakukan sama: belum ada yang bisa dipilih.
    if (state.status == CategoryStatus.initial || state.isLoading) {
      return const StateView.loading(
        compact: true,
        title: 'Memuat kategori',
        message: 'Mengambil daftar kategori dari server...',
      );
    }

    if (state.hasError) {
      return StateView.error(
        key: CategoryPicker.retryButtonKey,
        compact: true,
        title: 'Kategori gagal dimuat',
        message:
            state.error?.message ??
            'Tidak dapat mengambil daftar kategori. Periksa koneksi Anda.',
        actionLabel: 'Coba Lagi',
        onRetry: _reload,
      );
    }

    if (categories.isEmpty) {
      return StateView.empty(
        key: CategoryPicker.refreshButtonKey,
        compact: true,
        title: 'Belum Ada Kategori',
        message: widget.jenis.isIncome
            ? 'Belum ada kategori pemasukan. Tambahkan kategori terlebih dahulu.'
            : 'Belum ada kategori pengeluaran. Tambahkan kategori terlebih dahulu.',
        icon: Icons.category_outlined,
        actionLabel: 'Muat Ulang',
        onAction: _reload,
      );
    }

    return _buildGrid(categories);
  }

  Widget _buildGrid(List<Category> categories) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: widget.columns,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: widget.childAspectRatio,
      ),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final kategori = categories[index];
        final isSelected = widget.selected?.id == kategori.id;
        return widget.layout == CategoryPickerLayout.row
            ? _buildRowTile(kategori, isSelected)
            : _buildColumnTile(kategori, isSelected);
      },
    );
  }

  /// Sel 2 kolom: ikon di kiri, nama kategori di kanan.
  Widget _buildRowTile(Category kategori, bool isSelected) {
    return GestureDetector(
      key: CategoryPicker.tileKey(kategori.id),
      onTap: () => widget.onSelected(kategori),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryNavy : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primaryNavy : AppColors.cardBorder,
          ),
        ),
        child: Row(
          children: [
            Icon(
              CategoryVisualMapper.iconFor(kategori.ikon),
              color: isSelected
                  ? Colors.white
                  : CategoryVisualMapper.colorFor(kategori.warna),
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                kategori.nama,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : AppColors.primaryDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Sel 3 kolom: ikon di atas, nama di bawah.
  Widget _buildColumnTile(Category kategori, bool isSelected) {
    return GestureDetector(
      key: CategoryPicker.tileKey(kategori.id),
      onTap: () => widget.onSelected(kategori),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryNavy : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primaryNavy : AppColors.cardBorder,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CategoryVisualMapper.iconFor(kategori.ikon),
              color: isSelected
                  ? Colors.white
                  : CategoryVisualMapper.colorFor(kategori.warna),
              size: 24,
            ),
            const SizedBox(height: 8),
            Text(
              kategori.nama,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                height: 1.2,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
