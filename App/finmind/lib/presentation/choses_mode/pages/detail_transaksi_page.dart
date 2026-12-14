import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finmind/common/widgets/button/basic_app_button.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
// `AppConstants` mendeklarasikan enum `TransactionType` sendiri (warisan UI
// lama); yang dipakai di sini milik `api_enums.dart` agar sesuai kontrak.
import 'package:finmind/core/configs/app_constants.dart' hide TransactionType;
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/data/models/category.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/presentation/bloc/category/category_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_state.dart';
import 'package:finmind/presentation/choses_mode/pages/edit_transaksi_page.dart';
import 'package:finmind/presentation/helpers/category_visual_mapper.dart';
import 'package:finmind/presentation/helpers/transaksi_view.dart';

/// Detail satu transaksi dari `GET /api/transactions/{id}`.
///
/// Halaman ini menampilkan data versi server (bukan salinan daftar) agar hasil
/// edit selalu terlihat. Aksi ubah dan hapus memakai `TransactionCubit`
/// sehingga daftar, dashboard, anggaran, dan prediksi ikut disegarkan lewat
/// `TransactionChangeNotifier`.
///
/// Mengembalikan `true` lewat `Navigator.pop` bila ada perubahan, supaya
/// daftar di halaman sebelumnya tahu perlu memperbarui tampilan.
class DetailTransaksiPage extends StatefulWidget {
  const DetailTransaksiPage({super.key, required this.transaksi});

  /// Transaksi awal dari daftar; dipakai sebagai tampilan sementara sebelum
  /// versi terbaru selesai dimuat.
  final Transaction transaksi;

  /// Key tombol ubah.
  static const Key editButtonKey = Key('detail-transaksi-edit');

  /// Key tombol hapus.
  static const Key deleteButtonKey = Key('detail-transaksi-hapus');

  /// Key tombol konfirmasi hapus pada dialog.
  static const Key confirmDeleteKey = Key('detail-transaksi-konfirmasi-hapus');

  @override
  State<DetailTransaksiPage> createState() => _DetailTransaksiPageState();
}

class _DetailTransaksiPageState extends State<DetailTransaksiPage> {
  late Transaction _transaksi;

  /// `true` bila ada perubahan yang perlu diteruskan ke halaman daftar.
  bool _berubah = false;

  @override
  void initState() {
    super.initState();
    _transaksi = widget.transaksi;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _muatVersiTerbaru();
    });
  }

  /// Mengambil transaksi terbaru dari server bila id-nya valid.
  Future<void> _muatVersiTerbaru() async {
    if (_transaksi.id <= 0) return;
    final terbaru = await context.read<TransactionCubit>().loadDetail(
      _transaksi.id,
    );
    if (!mounted || terbaru == null) return;
    setState(() => _transaksi = terbaru);
  }

  void _tampilkanPesan(String pesan) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(pesan)));
  }

  Future<void> _bukaEdit() async {
    final hasil = await Navigator.of(context).push<Transaction>(
      MaterialPageRoute(
        builder: (context) => EditTransaksiPage(transaksi: _transaksi),
      ),
    );
    if (!mounted || hasil == null) return;
    setState(() {
      _transaksi = hasil;
      _berubah = true;
    });
  }

  Future<void> _konfirmasiHapus() async {
    final disetujui = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: Text(
          'Transaksi "${TransaksiView.judul(_transaksi)}" akan dihapus '
          'permanen. Anggaran dan prediksi bulan ini ikut diperbarui.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            key: DetailTransaksiPage.confirmDeleteKey,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (!mounted || disetujui != true) return;

    final berhasil = await context.read<TransactionCubit>().delete(
      _transaksi.id,
    );
    if (!mounted) return;
    if (!berhasil) {
      _tampilkanPesan('Gagal menghapus transaksi. Silakan coba lagi.');
      return;
    }
    _tampilkanPesan('Transaksi berhasil dihapus.');
    // Kembali ke daftar; `TransactionCubit` sudah memuat ulang datanya.
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppConstants.responsiveHorizontalPadding(
      MediaQuery.sizeOf(context).width,
    );
    final transaksi = _transaksi;
    final warna = CategoryVisualMapper.colorFor(
      _cariKategori(transaksi.kategori)?.warna,
    );
    final background = CategoryVisualMapper.backgroundFor(
      _cariKategori(transaksi.kategori)?.warna,
    );

    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        // Teruskan status perubahan agar daftar di halaman sebelumnya tahu
        // perlu memperbarui tampilan.
        Navigator.of(context).pop(_berubah);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: const FinMindAppBar.subPage(
          title: 'Detail Transaksi',
          pageIcon: Icons.receipt_long_outlined,
        ),
        body: SafeArea(
          child: ListView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              horizontalPad,
              12.0,
              horizontalPad,
              AppConstants.bottomScrollPadding,
            ),
            children: [
              _buildHeaderCard(transaksi, warna, background),
              const SizedBox(height: 18),
              _buildDetailCard(transaksi),
              const SizedBox(height: 20),
              BlocBuilder<TransactionCubit, TransactionState>(
                builder: (context, state) {
                  return Column(
                    children: [
                      BasicAppButton(
                        key: DetailTransaksiPage.editButtonKey,
                        title: 'Ubah Transaksi',
                        icon: Icons.edit_outlined,
                        backgroundColor: AppColors.primaryNavy,
                        isEnabled: !state.isSubmitting,
                        onPressed: _bukaEdit,
                      ),
                      const SizedBox(height: 10),
                      BasicAppButton(
                        key: DetailTransaksiPage.deleteButtonKey,
                        title: 'Hapus Transaksi',
                        icon: Icons.delete_outline,
                        isOutlined: true,
                        isLoading: state.isSubmitting,
                        isEnabled: !state.isSubmitting,
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.danger,
                        ),
                        onPressed: _konfirmasiHapus,
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(
    Transaction transaksi,
    Color warna,
    Color background,
  ) {
    final nominal = formatRupiah(
      transaksi.signedNominal,
      showPlusSign: transaksi.isIncome,
    );
    final kategori = _cariKategori(transaksi.kategori);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: background,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  CategoryVisualMapper.iconForCategory(
                    transaksi.kategori,
                    ikon: kategori?.ikon,
                  ),
                  color: warna,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  TransaksiView.judul(transaksi),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            nominal,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: transaksi.isIncome
                  ? AppColors.stepIndicator
                  : AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              PillTag(
                label: TransaksiView.namaKategori(transaksi),
                textColor: warna,
                backgroundColor: background,
                fontSize: 10,
              ),
              PillTag(
                label: transaksi.isIncome ? 'PEMASUKAN' : 'PENGELUARAN',
                variant: transaksi.isIncome
                    ? PillTagVariant.success
                    : PillTagVariant.neutral,
                fontSize: 10,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailCard(Transaction transaksi) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBaris(
            Icons.calendar_today_outlined,
            'Tanggal',
            DatePeriod.dateLabel(transaksi.tanggal),
          ),
          const SizedBox(height: 14),
          _buildBaris(
            Icons.category_outlined,
            'Kategori',
            TransaksiView.namaKategori(transaksi),
          ),
          const SizedBox(height: 14),
          _buildBaris(
            Icons.edit_note,
            'Catatan',
            transaksi.hasCatatan ? transaksi.cleanCatatan : 'â€”',
          ),
          const SizedBox(height: 14),
          _buildBaris(
            Icons.confirmation_number_outlined,
            'ID Transaksi',
            '#${transaksi.id}',
          ),
        ],
      ),
    );
  }

  Widget _buildBaris(IconData ikon, String label, String nilai) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(ikon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 10),
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            nilai,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryDark,
            ),
          ),
        ),
      ],
    );
  }

  /// Mencari kategori backend berdasarkan nama agar ikon/warnanya konsisten
  /// dengan daftar transaksi.
  Category? _cariKategori(String nama) {
    final target = nama.trim().toLowerCase();
    if (target.isEmpty) return null;
    for (final kategori in context.read<CategoryCubit>().state.categories) {
      if (kategori.nama.trim().toLowerCase() == target) return kategori;
    }
    return null;
  }
}
