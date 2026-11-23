import 'package:flutter/material.dart';
import 'dart:ui';
import 'dashboard_page.dart';
import 'transaksi_page.dart';
import 'anggaran_page.dart';
import 'profile_page.dart';

class RekomendasiKeuanganPage extends StatefulWidget {
  const RekomendasiKeuanganPage({super.key});

  @override
  State<RekomendasiKeuanganPage> createState() => _RekomendasiKeuanganPageState();
}

class _RekomendasiKeuanganPageState extends State<RekomendasiKeuanganPage> {
  final int _currentIndex = 3; // Tab Wawasan aktif

  // State rekomendasi aktif
  final List<Map<String, dynamic>> _daftarRekomendasi = [
    {
      'id': '1',
      'judul': 'Optimalkan Belanja Makan Siang',
      'subjudul': 'Evaluasi Mingguan Pos Konsumsi',
      'tag': 'Prioritas Tinggi',
      'tagColor': Color(0xFFEF4444),
      'tagBgColor': Color(0xFFFEE2E2),
      'icon': Icons.lunch_dining_outlined,
      'iconBg': Color(0xFFFEE2E2),
      'iconColor': Color(0xFFEF4444),
      'deskripsiSpans': [
        {'text': 'Beban anggaran makan minggu ke-3 mencapai '},
        {'text': '77%', 'bold': true, 'color': Color(0xFFEF4444)},
        {'text': '. Masak nasi sendiri di kos dapat menghemat hingga '},
        {'text': 'Rp 120.000/minggu', 'bold': true, 'color': Color(0xFF1D3557)},
        {'text': '.'},
      ],
      'btnText': 'Terapkan Batas Harian Rp 25.000',
      'btnIcon': Icons.lock_outline,
      'isPrimaryBtn': true,
      'isApplied': false,
    },
    {
      'id': '2',
      'judul': 'Manfaatkan Fasilitas WiFi Kampus',
      'subjudul': 'Optimalisasi Fasilitas Akademik',
      'tag': 'Rekomendasi Hemat',
      'tagColor': Color(0xFF2563EB),
      'tagBgColor': Color(0xFFDBEAFE),
      'icon': Icons.wifi,
      'iconBg': Color(0xFFDBEAFE),
      'iconColor': Color(0xFF2563EB),
      'deskripsiSpans': [
        {'text': 'Pengeluaran kuota internet mencapai '},
        {'text': 'Rp 75.000', 'bold': true, 'color': Color(0xFF1D3557)},
        {'text': '. Unduh materi kuliah berkapasitas besar di perpustakaan atau lab kampus.'},
      ],
      'btnText': 'Ingatkan saat Tiba di Kampus',
      'btnIcon': Icons.location_on_outlined,
      'isPrimaryBtn': false,
      'isApplied': false,
    },
    {
      'id': '3',
      'judul': 'Alokasi Dana Darurat Mingguan',
      'subjudul': 'Ketahanan Finansial Saku',
      'tag': 'Peluang Nabung',
      'tagColor': Color(0xFF2563EB),
      'tagBgColor': Color(0xFFDBEAFE),
      'icon': Icons.account_balance_wallet_outlined,
      'iconBg': Color(0xFFDBEAFE),
      'iconColor': Color(0xFF2563EB),
      'deskripsiSpans': [
        {'text': 'Sisihkan '},
        {'text': 'Rp 50.000/minggu', 'bold': true, 'color': Color(0xFF1D3557)},
        {'text': ' dari sisa uang saku ke dompet darurat sebelum akhir pekan agar tidak habis impulsif.'},
      ],
      'btnText': 'Buat Kantong Tabungan',
      'btnIcon': Icons.add_circle_outline,
      'isPrimaryBtn': true,
      'isApplied': false,
    },
  ];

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
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const AnggaranPage()),
      );
    } else if (index == 3) {
      // Current page
    }
  }

  void _handleAction(Map<String, dynamic> item) {
    setState(() {
      item['isApplied'] = !(item['isApplied'] as bool);
    });

    String pesan = (item['isApplied'] as bool)
        ? 'Tindakan "${item['judul']}" berhasil diterapkan!'
        : 'Tindakan "${item['judul']}" dibatalkan.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(pesan),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Color(0xFF1D3557)),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Tidak ada pemberitahuan rekomendasi baru.')),
              );
            },
          ),
          const SizedBox(width: 4),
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
              // Header Judul Page dengan Icon Sparkle
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: const [
                  Icon(Icons.auto_awesome, color: Color(0xFF1D3557), size: 20),
                  SizedBox(width: 6),
                  Text(
                    'Rekomendasi Keuangan',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1D3557),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Saran Cerdas Terpersonalisasi (Rule-Based Engine)',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 16),

              // Kartu Skor Kesehatan Finansial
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
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Skor Kesehatan Finansial',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Text(
                                  'Sehat & Terkendali',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1D3557),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF2563EB),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        // Circular Progress Score 82/100
                        SizedBox(
                          width: 58,
                          height: 58,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              const SizedBox(
                                width: 58,
                                height: 58,
                                child: CircularProgressIndicator(
                                  value: 0.82,
                                  strokeWidth: 5.5,
                                  backgroundColor: Color(0xFFF1F5F9),
                                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2C4A6F)),
                                ),
                              ),
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Text(
                                    '82',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1D3557),
                                      height: 1.0,
                                    ),
                                  ),
                                  Text(
                                    '/100',
                                    style: TextStyle(
                                      fontSize: 9,
                                      color: Color(0xFF94A3B8),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 2 Sub-Card: Potensi Hemat & Status Target
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: const [
                                    Icon(Icons.savings_outlined, size: 14, color: Color(0xFF2563EB)),
                                    SizedBox(width: 5),
                                    Text(
                                      'Potensi Hemat',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Color(0xFF64748B),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                RichText(
                                  text: const TextSpan(
                                    style: TextStyle(color: Color(0xFF1D3557), fontSize: 13),
                                    children: [
                                      TextSpan(
                                        text: 'Rp 195.000',
                                        style: TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                      TextSpan(
                                        text: '/bln',
                                        style: TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: const [
                                    Icon(Icons.check_circle_outline, size: 14, color: Color(0xFF2563EB)),
                                    SizedBox(width: 5),
                                    Text(
                                      'Status Target',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Color(0xFF64748B),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                RichText(
                                  text: const TextSpan(
                                    style: TextStyle(color: Color(0xFF1D3557), fontSize: 13),
                                    children: [
                                      TextSpan(
                                        text: '4 dari 5 ',
                                        style: TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                      TextSpan(
                                        text: 'Terpenuhi',
                                        style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Tip Komunitas Mahasiswa Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFDBEAFE).withOpacity(0.5),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: const BoxDecoration(
                        color: Color(0xFF93C5FD),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.water_drop_outlined, color: Color(0xFF1E3A8A), size: 16),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: const [
                              Text(
                                'TIP KOMUNITAS MAHASISWA',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1D3557),
                                  letterSpacing: 0.5,
                                ),
                              ),
                              Text(
                                '68% Rekan',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2563EB),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Membawa tumbler & botol minum sendiri berhasil pangkas jajan harian hingga puluhan ribu.',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF475569),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Section Header: Daftar Rekomendasi Aktif + Badge
              Row(
                children: [
                  const Text(
                    'Daftar Rekomendasi Aktif',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1D3557),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDBEAFE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_daftarRekomendasi.length} Tindakan',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E3A8A),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // List Rekomendasi Cards
              ..._daftarRekomendasi.map((item) {
                bool isApplied = item['isApplied'] as bool;

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isApplied ? const Color(0xFF93C5FD) : const Color(0xFFE2E8F0),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.03),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Card: Icon + Title + Tag
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: item['iconBg'] as Color,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              item['icon'] as IconData,
                              color: item['iconColor'] as Color,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['judul'] as String,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1D3557),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item['subjudul'] as String,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: item['tagBgColor'] as Color,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item['tag'] as String,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: item['tagColor'] as Color,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Deskripsi dengan Styled Spans
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                            height: 1.45,
                          ),
                          children: (item['deskripsiSpans'] as List<Map<String, dynamic>>).map((span) {
                            return TextSpan(
                              text: span['text'] as String,
                              style: TextStyle(
                                fontWeight: (span['bold'] == true) ? FontWeight.bold : FontWeight.normal,
                                color: span['color'] as Color?,
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Tombol Aksi
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isApplied
                                ? const Color(0xFF2563EB)
                                : (item['isPrimaryBtn'] as bool
                                    ? const Color(0xFF2C4A6F)
                                    : const Color(0xFFEFF6FF)),
                            foregroundColor: isApplied
                                ? Colors.white
                                : (item['isPrimaryBtn'] as bool
                                    ? Colors.white
                                    : const Color(0xFF2563EB)),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: (item['isPrimaryBtn'] as bool || isApplied)
                                    ? Colors.transparent
                                    : const Color(0xFFDBEAFE),
                              ),
                            ),
                          ),
                          onPressed: () => _handleAction(item),
                          icon: Icon(
                            isApplied ? Icons.check_circle : (item['btnIcon'] as IconData),
                            size: 16,
                          ),
                          label: Text(
                            isApplied ? 'Telah Diterapkan' : (item['btnText'] as String),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),

              // Footer Note
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.sync, size: 12, color: Color(0xFF94A3B8)),
                      SizedBox(width: 5),
                      Text(
                        'Rekomendasi diperbarui otomatis setiap ada transaksi baru.',
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),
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
