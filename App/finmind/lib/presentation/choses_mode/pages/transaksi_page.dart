import 'package:flutter/material.dart';

import 'dart:ui';

import 'dashboard_page.dart';

class TransaksiPage extends StatefulWidget {
  const TransaksiPage({super.key});

  @override
  State<TransaksiPage> createState() => _TransaksiPageState();
}

class _TransaksiPageState extends State<TransaksiPage> {
  int _currentIndex = 1;
  String _filterAktif = 'Semua';

  // Data tiruan transaksi
  final List _semuaTransaksi = [
    {
      'icon': Icons.fastfood_outlined,
      'title': 'Kantin Fakultas Teknik',
      'kategori': 'Makan',
      'waktu': 'Hari Ini, 12:35 • QRIS GoPay',
      'jumlah': '-Rp 18.000',
      'tipe': 'Pengeluaran',
      'tanggalHeader': 'Hari Ini — 24 Oktober 2024',
      'totalHeader': '-Rp 43.000',
    },
    {
      'icon': Icons.directions_bus_outlined,
      'title': 'Top Up Saldo Flazz',
      'kategori': 'Transportasi',
      'waktu': 'Hari Ini, 07:15 • Flazz Mandiri',
      'jumlah': '-Rp 25.000',
      'tipe': 'Pengeluaran',
      'tanggalHeader': 'Hari Ini — 24 Oktober 2024',
      'totalHeader': '-Rp 43.000',
    },
    {
      'icon': Icons.payments_outlined,
      'title': 'Transfer Honor Magang',
      'kategori': 'Uang Saku',
      'waktu': 'Kemarin, 16:40 • Bank BNI',
      'jumlah': '+Rp 800.000',
      'tipe': 'Pemasukan',
      'tanggalHeader': 'Kemarin — 23 Oktober 2024',
      'totalHeader': '+Rp 763.000 Net',
    },
    {
      'icon': Icons.school_outlined,
      'title': 'Fotokopi Diktat Kalkulus',
      'kategori': 'Kategori Lain',
      'waktu': 'Kemarin, 13:10 • Tunai',
      'jumlah': '-Rp 15.000',
      'tipe': 'Pengeluaran',
      'tanggalHeader': 'Kemarin — 23 Oktober 2024',
      'totalHeader': '+Rp 763.000 Net',
    },
    {
      'icon': Icons.local_cafe_outlined,
      'title': 'Kopi Susu Belajar Bersama',
      'kategori': 'Makan',
      'waktu': 'Kemarin, 10:05 • QRIS Dana',
      'jumlah': '-Rp 22.000',
      'tipe': 'Pengeluaran',
      'tanggalHeader': 'Kemarin — 23 Oktober 2024',
      'totalHeader': '+Rp 763.000 Net',
    },
    {
      'icon': Icons.wifi,
      'title': 'Paket Data Internet Edukasi',
      'kategori': 'Kategori Lain',
      'waktu': '20 Okt, 18:22 • ShopeePay',
      'jumlah': '-Rp 75.000',
      'tipe': 'Pengeluaran',
      'tanggalHeader': '20 Oktober 2024 — Minggu Lalu',
      'totalHeader': '-Rp 75.000',
    },
  ];

  void _onItemTapped(int index) {
    if (index == 0) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const DashboardPage()),
      );
    } else if (index == 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Halaman Anggaran (Segera Hadir)')),
      );
    } else if (index == 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Halaman Wawasan (Segera Hadir)')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final transaksiTampil = _semuaTransaksi.where((item) {
      if (_filterAktif == 'Semua') return true;
      if (_filterAktif == 'Pengeluaran') return item['tipe'] == 'Pengeluaran';
      if (_filterAktif == 'Pemasukan') return item['tipe'] == 'Pemasukan';
      return item['kategori'] == _filterAktif;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'FinMind',
          style: TextStyle(
            color: Color(0xFF1D3557),
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.notifications_outlined,
              color: Color(0xFF1D3557),
            ),
            onPressed: () {},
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
                onPressed: () {},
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
            padding: const EdgeInsets.symmetric(
              horizontal: 20.0,
              vertical: 12.0,
            ),
            children: [
              // 1. Kolom Pencarian & Tombol Filter
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const TextField(
                        decoration: InputDecoration(
                          icon: Icon(
                            Icons.search,
                            color: Color(0xFF64748B),
                            size: 20,
                          ),
                          hintText: 'Cari transaksi, toko, atau catatan..',
                          hintStyle: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF94A3B8),
                          ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.tune,
                      color: Color(0xFF3B82F6),
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 2. Chip Filter Kategori (Bisa digeser)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    _buildFilterChip('Semua'),
                    const SizedBox(width: 8),
                    _buildFilterChip('Pengeluaran'),
                    const SizedBox(width: 8),
                    _buildFilterChip('Pemasukan'),
                    const SizedBox(width: 8),
                    _buildFilterChip('Uang Saku'),
                    const SizedBox(width: 8),
                    _buildFilterChip('Makan'),
                    const SizedBox(width: 8),
                    _buildFilterChip('Transportasi'),
                    const SizedBox(width: 8),
                    _buildFilterChip('Kategori Lain'),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 3. Card Arus Kas
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: const [
                            Icon(
                              Icons.circle,
                              size: 8,
                              color: Color(0xFF1D3557),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Arus Kas • Oktober 2024',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1D3557),
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Bulan Berjalan',
                            style: TextStyle(
                              fontSize: 10,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildKolomArusKas(
                          'Pemasukan',
                          'Rp 3.800.000',
                          const Color(0xFF1D3557),
                        ),
                        _buildKolomArusKas(
                          'Pengeluaran',
                          'Rp 1.350.000',
                          const Color(0xFF1D3557),
                        ),
                        _buildKolomArusKas(
                          'Sisa Saldo',
                          'Rp 2.450.000',
                          const Color(0xFF3B82F6),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: const Color(0xFFBFDBFE),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 35,
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF2C4A6F),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                          const Expanded(flex: 65, child: SizedBox()),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: const [
                            Icon(
                              Icons.circle,
                              size: 6,
                              color: Color(0xFF2C4A6F),
                            ),
                            SizedBox(width: 4),
                            Text(
                              '35.5% Terpakai',
                              style: TextStyle(
                                fontSize: 10,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: const [
                            Icon(
                              Icons.circle,
                              size: 6,
                              color: Color(0xFF93C5FD),
                            ),
                            SizedBox(width: 4),
                            Text(
                              '64.5% Aman',
                              style: TextStyle(
                                fontSize: 10,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 4. Daftar Transaksi yang Dinamis Berdasarkan Filter
              transaksiTampil.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40.0),
                      child: Center(
                        child: Text(
                          'Tidak ada transaksi untuk kategori ini.',
                          style: TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: transaksiTampil.length,
                      itemBuilder: (context, index) {
                        final tx = transaksiTampil[index];
                        final bool isPemasukan = tx['tipe'] == 'Pemasukan';

                        return _buildTransactionItem(
                          icon: tx['icon'],
                          title: tx['title'],
                          kategori: tx['kategori'],
                          waktuBayar: tx['waktu'],
                          jumlah: tx['jumlah'],
                          isPemasukan: isPemasukan,
                        );
                      },
                    ),

              const SizedBox(height: 20),
              // Footer Sinkronisasi
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: Color(0xFFEFF6FF),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.cloud_done_outlined,
                      color: Color(0xFF3B82F6),
                      size: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Semua catatan transaksi sinkron & aman',
                    style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
                  ),
                ],
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
      // Bilah Navigasi Bawah
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: const Color(0xFFF8FAFC),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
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
      ),
    );
  }

  // --- HELPER WIDGETS ---

  Widget _buildFilterChip(String label) {
    bool isSelected = _filterAktif == label;
    return GestureDetector(
      onTap: () {
        setState(() {
          _filterAktif = label;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2C4A6F) : const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : const Color(0xFF64748B),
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
          style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 4),
        Text(
          nominal,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: warnaNominal,
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionItem({
    required IconData icon,
    required String title,
    required String kategori,
    required String waktuBayar,
    required String jumlah,
    required bool isPemasukan,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Color(0xFFEFF6FF),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: const Color(0xFF3B82F6), size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1D3557),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDBEAFE),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        kategori,
                        style: const TextStyle(
                          fontSize: 9,
                          color: Color(0xFF1E3A8A),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Dibungkus Expanded agar aman dari RenderFlex overflow
                    Expanded(
                      child: Text(
                        waktuBayar,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF94A3B8),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            jumlah,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: isPemasukan
                  ? const Color(0xFF3B82F6)
                  : const Color(0xFF1D3557),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    bool isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => _onItemTapped(index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isSelected
                ? const Color(0xFF2C4A6F)
                : const Color(0xFF94A3B8),
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected
                  ? const Color(0xFF2C4A6F)
                  : const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }
}
