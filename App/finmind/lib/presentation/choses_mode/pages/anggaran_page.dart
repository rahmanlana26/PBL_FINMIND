import 'package:flutter/material.dart';
import 'dart:ui';
import 'dashboard_page.dart';
import 'transaksi_page.dart';
import 'profile_page.dart';
import 'rekomendasi_keuangan_page.dart';

class AnggaranPage extends StatefulWidget {
  const AnggaranPage({super.key});

  @override
  State<AnggaranPage> createState() => _AnggaranPageState();
}

class _AnggaranPageState extends State<AnggaranPage> {
  final int _currentIndex = 2; // Tab Anggaran aktif
  String _selectedPeriod = 'Bulan Ini';

  // Total Anggaran
  final double _totalBatasAnggaran = 2450000;
  
  // Daftar kategori anggaran
  final List<Map<String, dynamic>> _daftarAnggaran = [
    {
      'id': '1',
      'kategori': 'Makanan & Minuman',
      'icon': Icons.restaurant_outlined,
      'terpakai': 850000.0,
      'batas': 1000000.0,
      'warna': const Color(0xFF3B82F6),
      'warnaBg': const Color(0xFFEFF6FF),
      'catatan': '85% terpakai • Sisa Rp 150.000',
    },
    {
      'id': '2',
      'kategori': 'Transportasi Harian',
      'icon': Icons.directions_bus_outlined,
      'terpakai': 210000.0,
      'batas': 350000.0,
      'warna': const Color(0xFF2563EB),
      'warnaBg': const Color(0xFFDBEAFE),
      'catatan': '60% terpakai • Sisa Rp 140.000',
    },
    {
      'id': '3',
      'kategori': 'Kuliah & Edukasi',
      'icon': Icons.school_outlined,
      'terpakai': 320000.0,
      'batas': 500000.0,
      'warna': const Color(0xFF1D3557),
      'warnaBg': const Color(0xFFF1F5F9),
      'catatan': '64% terpakai • Sisa Rp 180.000',
    },
    {
      'id': '4',
      'kategori': 'Paket Data & Tagihan',
      'icon': Icons.wifi,
      'terpakai': 125000.0,
      'batas': 150000.0,
      'warna': const Color(0xFF3B82F6),
      'warnaBg': const Color(0xFFEFF6FF),
      'catatan': '83% terpakai • Sisa Rp 25.000',
    },
    {
      'id': '5',
      'kategori': 'Hiburan & Santai',
      'icon': Icons.local_cafe_outlined,
      'terpakai': 380000.0,
      'batas': 450000.0,
      'warna': const Color(0xFFE63946),
      'warnaBg': const Color(0xFFFEE2E2),
      'catatan': '84% terpakai • Sisa Rp 70.000',
    },
  ];

  double get _totalTerpakai =>
      _daftarAnggaran.fold(0.0, (sum, item) => sum + (item['terpakai'] as double));

  void _onItemTapped(int index) {
    if (index == _currentIndex) return;
    if (index == 0) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const DashboardPage()),
      );
    } else if (index == 1) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const TransaksiPage()),
      );
    } else if (index == 2) {
      // Halaman ini
    } else if (index == 3) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const RekomendasiKeuanganPage()),
      );
    }
  }

  // Dialog Tambah / Atur Anggaran Baru
  void _tampilkanModalTambahAnggaran() {
    final TextEditingController kategoriController = TextEditingController();
    final TextEditingController batasController = TextEditingController();
    IconData iconTerpilih = Icons.category_outlined;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Buat Anggaran Baru',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1D3557),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Color(0xFF64748B), size: 20),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Nama Kategori / Pos Belanja',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1D3557),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: kategoriController,
                    decoration: InputDecoration(
                      hintText: 'Contoh: Belanja Bulanan, Buku',
                      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF2C4A6F), width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Batas Nominal Anggaran (Rp)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1D3557),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: batasController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'Contoh: 500000',
                      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                      prefixText: 'Rp ',
                      prefixStyle: const TextStyle(
                        color: Color(0xFF1D3557),
                        fontWeight: FontWeight.bold,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF2C4A6F), width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2C4A6F),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        if (kategoriController.text.trim().isEmpty ||
                            batasController.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Harap lengkapi nama kategori dan nominal!'),
                            ),
                          );
                          return;
                        }

                        final double nominal =
                            double.tryParse(batasController.text.replaceAll('.', '').trim()) ?? 0;

                        setState(() {
                          _daftarAnggaran.add({
                            'id': DateTime.now().millisecondsSinceEpoch.toString(),
                            'kategori': kategoriController.text.trim(),
                            'icon': iconTerpilih,
                            'terpakai': 0.0,
                            'batas': nominal,
                            'warna': const Color(0xFF2563EB),
                            'warnaBg': const Color(0xFFEFF6FF),
                            'catatan': '0% terpakai • Sisa Rp ${_formatRupiah(nominal)}',
                          });
                        });

                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Anggaran "${kategoriController.text.trim()}" berhasil dibuat!',
                            ),
                          ),
                        );
                      },
                      child: const Text(
                        'Simpan Anggaran',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // Dialog Edit Anggaran
  void _tampilkanModalEdit(Map<String, dynamic> item) {
    final TextEditingController batasController = TextEditingController(
      text: item['batas'].toInt().toString(),
    );

    showDialog(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Sesuaikan ${item['kategori']}',
            style: const TextStyle(
              color: Color(0xFF1D3557),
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
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: batasController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  prefixText: 'Rp ',
                  prefixStyle: const TextStyle(
                    color: Color(0xFF1D3557),
                    fontWeight: FontWeight.bold,
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal', style: TextStyle(color: Color(0xFF64748B))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2C4A6F),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                final double? batasBaru = double.tryParse(batasController.text.replaceAll('.', '').trim());
                if (batasBaru != null && batasBaru > 0) {
                  setState(() {
                    item['batas'] = batasBaru;
                    double sisa = item['batas'] - item['terpakai'];
                    int persen = ((item['terpakai'] / item['batas']) * 100).toInt();
                    item['catatan'] =
                        '$persen% terpakai • ${sisa >= 0 ? "Sisa Rp ${_formatRupiah(sisa)}" : "Lebih Rp ${_formatRupiah(sisa.abs())}"}';
                  });
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Batas anggaran berhasil diperbarui!')),
                  );
                }
              },
              child: const Text('Simpan', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  String _formatRupiah(double nominal) {
    String str = nominal.toInt().toString();
    String hasil = '';
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      count++;
      hasil = str[i] + hasil;
      if (count % 3 == 0 && i != 0) {
        hasil = '.$hasil';
      }
    }
    return hasil;
  }

  @override
  Widget build(BuildContext context) {
    double persentaseTotal = (_totalTerpakai / _totalBatasAnggaran).clamp(0.0, 1.0);
    double sisaTotal = _totalBatasAnggaran - _totalTerpakai;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'FinMind',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1D3557),
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Center(
              child: Text(
                'Smtr Genap',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2563EB),
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Color(0xFF1D3557)),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Tidak ada pemberitahuan anggaran baru.')),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFF1D3557),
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
      ),
      body: SafeArea(
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            scrollbars: false,
            dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse},
          ),
          child: ListView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
            children: [
              // Header Judul Page & Filter Periode
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Rencana Anggaran',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1D3557),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Kontrol pengeluaran agar hemat & terarah',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                  // Dropdown / Button Periode Bulan
                  PopupMenuButton<String>(
                    initialValue: _selectedPeriod,
                    onSelected: (String val) {
                      setState(() {
                        _selectedPeriod = val;
                      });
                    },
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFDBEAFE)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined, size: 13, color: Color(0xFF2563EB)),
                          const SizedBox(width: 5),
                          Text(
                            _selectedPeriod,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(Icons.arrow_drop_down, size: 16, color: Color(0xFF2563EB)),
                        ],
                      ),
                    ),
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'Bulan Ini', child: Text('Bulan Ini (Okt 2024)')),
                      const PopupMenuItem(value: 'Bulan Lalu', child: Text('Bulan Lalu (Sep 2024)')),
                      const PopupMenuItem(value: 'Semester', child: Text('Satu Semester')),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Kartu Ringkasan Distribusi Beban Anggaran Total
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Distribusi Beban Anggaran',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1D3557),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              'Total Target',
                              style: TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                            ),
                            Text(
                              'Rp ${_formatRupiah(_totalBatasAnggaran)}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1D3557),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Progress Bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        height: 10,
                        child: LinearProgressIndicator(
                          value: persentaseTotal,
                          backgroundColor: const Color(0xFFF1F5F9),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            persentaseTotal > 0.9 ? const Color(0xFFE63946) : const Color(0xFF2C4A6F),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFF2C4A6F),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Terpakai: Rp ${_formatRupiah(_totalTerpakai)}',
                              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFF3B82F6),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Sisa: Rp ${_formatRupiah(sisaTotal > 0 ? sisaTotal : 0)}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF2563EB),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Banner Insight / Rekomendasi Alokasi (Gaya Klastering AI FinMind)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFDBEAFE)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Color(0xFF1D3557),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.lightbulb_outline, color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Wawasan Anggaran FinMind',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1D3557),
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Pola konsumsi menunjukkan pos Makan & Minuman mendekati ambang batas aman. Prioritaskan memasak mandiri untuk menghemat hingga Rp 150.000.',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF475569),
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Section Header: Daftar Pos Anggaran & Tombol Tambah
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Daftar Pos Anggaran',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1D3557),
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: _tampilkanModalTambahAnggaran,
                    icon: const Icon(Icons.add_circle_outline, size: 16, color: Color(0xFF2563EB)),
                    label: const Text(
                      'Tambah Pos',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // List Pos Anggaran
              ..._daftarAnggaran.map((item) {
                double terpakai = item['terpakai'] as double;
                double batas = item['batas'] as double;
                double rasio = (terpakai / (batas > 0 ? batas : 1)).clamp(0.0, 1.0);
                bool isMelebihi = terpakai >= batas;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isMelebihi ? const Color(0xFFFECACA) : const Color(0xFFE2E8F0),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.02),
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
                              color: item['warnaBg'] as Color,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(item['icon'] as IconData, color: item['warna'] as Color, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['kategori'] as String,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1D3557),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item['catatan'] as String,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isMelebihi ? const Color(0xFFDC2626) : const Color(0xFF64748B),
                                    fontWeight: isMelebihi ? FontWeight.w600 : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_note, color: Color(0xFF94A3B8), size: 22),
                            tooltip: 'Sesuaikan Batas',
                            onPressed: () => _tampilkanModalEdit(item),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Progress Bar Per Pos
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          height: 6,
                          child: LinearProgressIndicator(
                            value: rasio,
                            backgroundColor: const Color(0xFFF1F5F9),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              rasio > 0.9 ? const Color(0xFFE63946) : const Color(0xFF3B82F6),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Rp ${_formatRupiah(terpakai)}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1D3557),
                            ),
                          ),
                          Text(
                            'Batas: Rp ${_formatRupiah(batas)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),

              const SizedBox(height: 16),

              // Button Aksi: Sesuaikan Parameter / Alokasi Anggaran Cerdas
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEFF6FF),
                    foregroundColor: const Color(0xFF2563EB),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: Color(0xFFDBEAFE)),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const RekomendasiKeuanganPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.tune, size: 18),
                  label: const Text(
                    'Optimasi Alokasi dengan AI',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        margin: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(Icons.home_outlined, 'Beranda', 0),
            _buildNavItem(Icons.receipt_long_outlined, 'Transaksi', 1),
            _buildNavItem(Icons.pie_chart_outline, 'Anggaran', 2),
            _buildNavItem(Icons.insights_outlined, 'Wawasan', 3),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    bool isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => _onItemTapped(index),
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isSelected ? const Color(0xFF2C4A6F) : const Color(0xFF94A3B8),
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? const Color(0xFF2C4A6F) : const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }
}
