import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finmind/common/widgets/button/basic_app_button.dart';
import 'package:finmind/common/widgets/category_picker.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/core/configs/app_constants.dart' hide TransactionType;
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/data/models/category.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_state.dart';

/// Formulir ubah transaksi yang sudah ada.
///
/// Memakai `TransactionCubit.update()` sehingga hanya field yang berubah yang
/// dikirim (`PUT /api/transactions/{id}`). Jenis transaksi tidak diubah karena
/// backend menghitung ulang anggaran dari `jenis` yang tersimpan; mengubahnya
/// di sini akan membuat kategori dan jenis tidak lagi sepasang.
///
/// Kategori dipilih lewat [CategoryPicker] agar daftar berasal dari
/// `GET /api/categories` sesuai jenis transaksi. Mengembalikan [Transaction]
/// hasil server lewat `Navigator.pop`.
class EditTransaksiPage extends StatefulWidget {
  const EditTransaksiPage({super.key, required this.transaksi});

  /// Transaksi yang akan diubah.
  final Transaction transaksi;

  /// Key input nominal.
  static const Key nominalFieldKey = Key('edit-transaksi-nominal');

  /// Key input catatan.
  static const Key catatanFieldKey = Key('edit-transaksi-catatan');

  /// Key tombol simpan.
  static const Key submitButtonKey = Key('edit-transaksi-submit');

  /// Key tombol pilih tanggal.
  static const Key datePickerKey = Key('edit-transaksi-tanggal');

  @override
  State<EditTransaksiPage> createState() => _EditTransaksiPageState();
}

class _EditTransaksiPageState extends State<EditTransaksiPage> {
  late final TextEditingController _nominalController;
  late final TextEditingController _catatanController;
  late DateTime _tanggalTerpilih;
  Category? _kategoriTerpilih;

  @override
  void initState() {
    super.initState();
    final transaksi = widget.transaksi;
    _nominalController = TextEditingController(
      text: transaksi.nominal.round().toString(),
    );
    _catatanController = TextEditingController(text: transaksi.catatan);
    _tanggalTerpilih = transaksi.tanggal;
  }

  @override
  void dispose() {
    _nominalController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  bool get _isIncome => widget.transaksi.isIncome;

  /// Membaca nominal yang diketik; `null` bila kosong atau bukan angka > 0.
  double? get _nominalTerisi {
    final teks = _nominalController.text.replaceAll('.', '').trim();
    if (teks.isEmpty) return null;
    final nilai = double.tryParse(teks);
    if (nilai == null || nilai <= 0) return null;
    return nilai;
  }

  void _tampilkanPesan(String pesan) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(pesan)));
  }

  Future<void> _pilihTanggal() async {
    final dipilih = await showDatePicker(
      context: context,
      initialDate: _tanggalTerpilih,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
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
    if (!mounted || dipilih == null || dipilih == _tanggalTerpilih) return;
    setState(() => _tanggalTerpilih = dipilih);
  }

  /// Menyimpan perubahan lewat `TransactionCubit.update`.
  ///
  /// Validasi dilakukan sebelum request: nominal harus > 0 (backend memakai
  /// `gt=0`) dan tanggal tidak boleh di masa depan melebihi hari ini.
  Future<void> _simpan() async {
    final nominal = _nominalTerisi;
    if (nominal == null) {
      _tampilkanPesan('Nominal transaksi harus lebih dari nol.');
      return;
    }
    if (_tanggalTerpilih.isAfter(DateTime.now())) {
      _tampilkanPesan('Tanggal transaksi tidak boleh melebihi hari ini.');
      return;
    }

    final kategori = _kategoriTerpilih;
    final updated = await context.read<TransactionCubit>().update(
      widget.transaksi.id,
      categoryId: kategori?.id,
      kategori: kategori?.nama,
      nominal: nominal,
      tanggal: _tanggalTerpilih,
      catatan: _catatanController.text.trim(),
    );
    if (!mounted) return;
    if (updated == null) {
      _tampilkanPesan('Gagal menyimpan perubahan. Silakan coba lagi.');
      return;
    }
    Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppConstants.responsiveHorizontalPadding(
      MediaQuery.sizeOf(context).width,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const FinMindAppBar.subPage(
        title: 'Ubah Transaksi',
        pageIcon: Icons.edit_outlined,
      ),
      body: SafeArea(
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: ListView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              horizontalPad,
              12.0,
              horizontalPad,
              AppConstants.bottomScrollPadding,
            ),
            children: [
              Wrap(
                children: [
                  PillTag(
                    label: _isIncome ? 'UBAH PEMASUKAN' : 'UBAH PENGELUARAN',
                    icon: _isIncome
                        ? Icons.account_balance_wallet_outlined
                        : Icons.shopping_bag_outlined,
                    variant: PillTagVariant.info,
                    fontSize: 10,
                    iconSize: 12,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Perbarui Data Transaksi',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Hanya data yang Anda ubah yang akan dikirim ke server. '
                'Anggaran bulan terkait dihitung ulang otomatis.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 22),
              _buildNominalCard(),
              const SizedBox(height: 22),
              CategoryPicker(
                jenis: widget.transaksi.jenis,
                selected: _kategoriTerpilih,
                onSelected: (kategori) =>
                    setState(() => _kategoriTerpilih = kategori),
                columns: 2,
                childAspectRatio: 2.35,
                layout: CategoryPickerLayout.row,
                helperLabel: 'Opsional',
              ),
              const SizedBox(height: 22),
              _buildDetailCard(),
              const SizedBox(height: 24),
              BlocBuilder<TransactionCubit, TransactionState>(
                builder: (context, state) {
                  return BasicAppButton(
                    key: EditTransaksiPage.submitButtonKey,
                    title: 'Simpan Perubahan',
                    icon: Icons.check_circle_outline,
                    backgroundColor: AppColors.primaryNavy,
                    isLoading: state.isSubmitting,
                    isEnabled: !state.isSubmitting,
                    onPressed: _simpan,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNominalCard() {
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
          const Text(
            'NOMINAL TRANSAKSI',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text(
                'Rp ',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accentBlue,
                ),
              ),
              Expanded(
                child: TextField(
                  key: EditTransaksiPage.nominalFieldKey,
                  controller: _nominalController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                  decoration: const InputDecoration(
                    hintText: '0',
                    hintStyle: TextStyle(color: AppColors.textMuted),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailCard() {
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
          const Text(
            'Tanggal Transaksi',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            key: EditTransaksiPage.datePickerKey,
            onTap: _pilihTanggal,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    color: AppColors.textSecondary,
                    size: 18,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      formatTanggal(_tanggalTerpilih),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Catatan / Keterangan',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          TextField(
            key: EditTransaksiPage.catatanFieldKey,
            controller: _catatanController,
            decoration: InputDecoration(
              hintText: 'Contoh: Makan siang di kantin',
              hintStyle: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
              prefixIcon: const Icon(
                Icons.edit_note,
                color: AppColors.textSecondary,
                size: 18,
              ),
              filled: true,
              fillColor: AppColors.surfaceSecondary,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
