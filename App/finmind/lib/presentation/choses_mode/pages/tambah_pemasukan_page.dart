import 'package:flutter/material.dart';
import 'package:finmind/common/widgets/button/basic_app_button.dart';
import 'package:finmind/common/widgets/category_picker.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
// `AppConstants` mendeklarasikan enum `TransactionType` sendiri (warisan UI
// lama). Yang dipakai di sini adalah milik `api_enums.dart` agar `jenis`
// konsisten dengan kontrak backend, jadi versi lama disembunyikan.
import 'package:finmind/core/configs/app_constants.dart' hide TransactionType;
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/category.dart';
import 'package:finmind/data/models/transaction.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_cubit.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Formulir pencatatan pemasukan.
///
/// Kategori **tidak lagi** diambil dari `AppConstants`. Daftar berasal dari
/// `GET /api/categories?jenis=pemasukan` lewat `CategoryCubit`, sehingga nama
/// yang tampil sama persis dengan yang tersimpan di backend. Transaksi yang
/// disimpan mengirim `category_id` **dan** `jenis: pemasukan` sesuai kontrak
/// `POST /api/transactions`.
class TambahPemasukanPage extends StatefulWidget {
  const TambahPemasukanPage({super.key});

  /// Key nominal input, dipakai tes untuk mengisi nilai.
  static const Key nominalFieldKey = Key('pemasukan-nominal');

  /// Key catatan input.
  static const Key catatanFieldKey = Key('pemasukan-catatan');

  /// Key tombol simpan.
  static const Key submitButtonKey = Key('pemasukan-submit');

  @override
  State<TambahPemasukanPage> createState() => _TambahPemasukanPageState();
}

class _TambahPemasukanPageState extends State<TambahPemasukanPage> {
  Category? _kategoriTerpilih;
  DateTime _tanggalTerpilih = DateTime.now();
  final TextEditingController _nominalController = TextEditingController();
  final TextEditingController _catatanController = TextEditingController();

  @override
  void dispose() {
    _nominalController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  /// Memilih kategori dari respons backend.
  ///
  /// `setState` dipakai agar sel yang aktif langsung tersorot; nama kategori
  /// yang dipilih tetap berasal dari [Category.nama] milik server.
  void _pilihKategori(Category kategori) {
    setState(() => _kategoriTerpilih = kategori);
  }

  void _tambahNominal(int tambahan) {
    int nominalSaatIni = 0;
    if (_nominalController.text.isNotEmpty) {
      final teksBersih = _nominalController.text.replaceAll('.', '');
      nominalSaatIni = int.tryParse(teksBersih) ?? 0;
    }

    final int total = nominalSaatIni + tambahan;
    _nominalController.text = total.toString();
    _nominalController.selection = TextSelection.fromPosition(
      TextPosition(offset: _nominalController.text.length),
    );
  }

  void _resetNominal() {
    _nominalController.clear();
  }

  Future<void> _pilihTanggal(BuildContext context) async {
    final DateTime? tanggalBaru = await showDatePicker(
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
    if (tanggalBaru != null && tanggalBaru != _tanggalTerpilih) {
      setState(() => _tanggalTerpilih = tanggalBaru);
    }
  }

  /// Membaca nominal yang diketik; `null` bila kosong atau bukan angka > 0.
  double? get _nominalTerisi {
    final teksBersih = _nominalController.text.replaceAll('.', '').trim();
    if (teksBersih.isEmpty) return null;
    final nilai = double.tryParse(teksBersih);
    if (nilai == null || nilai <= 0) return null;
    return nilai;
  }

  void _tampilkanPesan(String pesan) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(pesan)));
  }

  /// Menyimpan transaksi pemasukan.
  ///
  /// `category_id` wajib ada karena backend memprioritaskannya; `jenis` dikirim
  /// sebagai `pemasukan` agar kategori pengeluaran tidak pernah terpakai di
  /// sini.
  Future<void> _simpan() async {
    final kategori = _kategoriTerpilih;
    if (kategori == null) {
      _tampilkanPesan('Pilih kategori pemasukan terlebih dahulu.');
      return;
    }
    final nominal = _nominalTerisi;
    if (nominal == null) {
      _tampilkanPesan('Nominal pemasukan harus lebih dari nol.');
      return;
    }

    final draft = Transaction(
      id: 0,
      userId: 0,
      categoryId: kategori.id,
      kategori: kategori.nama,
      nominal: nominal,
      tanggal: _tanggalTerpilih,
      jenis: TransactionType.income,
      catatan: _catatanController.text.trim(),
    );

    try {
      final created = await context.read<TransactionCubit>().create(draft);
      if (!mounted) return;
      if (created == null) {
        _tampilkanPesan('Gagal menyimpan pemasukan. Silakan coba lagi.');
        return;
      }
      Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;
      _tampilkanPesan(error.userFacingMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppConstants.responsiveHorizontalPadding(
      MediaQuery.sizeOf(context).width,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const FinMindAppBar.subPage(
        title: 'Catat Pemasukan',
        pageIcon: Icons.account_balance_wallet_outlined,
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
              // Badge Aliran Dana Baru
              const Wrap(
                children: [
                  PillTag(
                    label: 'ALIRAN DANA BARU',
                    icon: Icons.account_balance_wallet_outlined,
                    variant: PillTagVariant.info,
                    fontSize: 10,
                    iconSize: 12,
                  ),
                ],
              ),
              const SizedBox(height: 12),

              const Text(
                'Catat Pemasukan Baru',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Tambahkan sumber dana mahasiswa agar alokasi anggaran mingguanmu selalu akurat dan teratur.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 22),

              // Card Nominal Pemasukan
              Container(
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'NOMINAL PEMASUKAN',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        GestureDetector(
                          onTap: _resetNominal,
                          child: const Row(
                            children: [
                              Icon(
                                Icons.refresh,
                                size: 13,
                                color: AppColors.textSecondary,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Reset',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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
                            key: TambahPemasukanPage.nominalFieldKey,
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
                    const SizedBox(height: 16),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildNominalCepat('+${formatRupiah(50000)}', 50000),
                          const SizedBox(width: 8),
                          _buildNominalCepat(
                            '+${formatRupiah(100000)}',
                            100000,
                          ),
                          const SizedBox(width: 8),
                          _buildNominalCepat(
                            '+${formatRupiah(500000)}',
                            500000,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Kategori pemasukan dari GET /api/categories?jenis=pemasukan
              CategoryPicker(
                jenis: TransactionType.income,
                selected: _kategoriTerpilih,
                onSelected: _pilihKategori,
                columns: 2,
                childAspectRatio: 2.35,
                layout: CategoryPickerLayout.row,
              ),
              const SizedBox(height: 22),

              // Detail Transaksi
              Container(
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
                      'Tanggal Penerimaan',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => _pilihTanggal(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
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
                                formatTanggal(
                                  _tanggalTerpilih,
                                  prefixToday: true,
                                ),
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
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      key: TambahPemasukanPage.catatanFieldKey,
                      controller: _catatanController,
                      decoration: InputDecoration(
                        hintText: 'Contoh: Uang saku bulanan dari Ibu',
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
              ),
              const SizedBox(height: 20),

              // Tips Hemat Banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.lightBlueBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primarySoft),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.savings_outlined, color: AppColors.accentBlue),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tips Hemat Mahasiswa',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryDark,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Sisihkan minimal 10% dari uang saku ini ke pos dana darurat sebelum dipakai jajan!',
                            style: TextStyle(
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
              const SizedBox(height: 24),

              // Tombol Simpan Pemasukan
              BlocBuilder<TransactionCubit, TransactionState>(
                builder: (context, state) {
                  return BasicAppButton(
                    key: TambahPemasukanPage.submitButtonKey,
                    title: 'Simpan Pemasukan',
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

  Widget _buildNominalCepat(String text, int amount) {
    return GestureDetector(
      onTap: () => _tambahNominal(amount),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceSecondary,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
