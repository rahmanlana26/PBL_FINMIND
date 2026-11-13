import 'package:flutter/material.dart';

class TambahPemasukanPage extends StatefulWidget {
  const TambahPemasukanPage({super.key});

  @override
  State<TambahPemasukanPage> createState() => _TambahPemasukanPageState();
}

class _TambahPemasukanPageState extends State<TambahPemasukanPage> {
  String _kategoriTerpilih = 'Uang Saku';
  
  // 1. Variabel penyimpan tanggal & controller untuk TextField nominal
  DateTime _tanggalTerpilih = DateTime.now();
  final TextEditingController _nominalController = TextEditingController();

  // Aman dari bug copy-paste
  final _daftarKategori = [
    {'icon': Icons.people_outline, 'title': 'Uang Saku', 'subtitle': 'Orang Tua'},
    {'icon': Icons.school_outlined, 'title': 'Beasiswa', 'subtitle': 'Kampus / Lembaga'},
    {'icon': Icons.work_outline, 'title': 'Gaji Magang', 'subtitle': 'Freelance / Kerja'},
    {'icon': Icons.menu_book_outlined, 'title': 'Jual Bekas', 'subtitle': 'Preloved Buku / Alat'},
    {'icon': Icons.emoji_events_outlined, 'title': 'Hadiah Lomba', 'subtitle': 'Prestasi & Bonus'},
    {'icon': Icons.more_horiz, 'title': 'Lainnya', 'subtitle': 'Pemasukan lain'},
  ];

  @override
  void dispose() {
    _nominalController.dispose();
    super.dispose();
  }

  // 2. Fungsi menambahkan nominal
  void _tambahNominal(int tambahan) {
    int nominalSaatIni = 0;
    if (_nominalController.text.isNotEmpty) {
      String teksBersih = _nominalController.text.replaceAll('.', '');
      nominalSaatIni = int.tryParse(teksBersih) ?? 0;
    }
    
    int total = nominalSaatIni + tambahan;
    _nominalController.text = total.toString();
    _nominalController.selection = TextSelection.fromPosition(
      TextPosition(offset: _nominalController.text.length),
    );
  }

  // 3. Fungsi reset nominal
  void _resetNominal() {
    _nominalController.clear();
  }

  // 4. Fungsi memunculkan kalender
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
              primary: Color(0xFF2C4A6F),
              onPrimary: Colors.white,
              onSurface: Color(0xFF1D3557),
            ),
          ),
          child: child!,
        );
      },
    );
    if (tanggalBaru != null && tanggalBaru != _tanggalTerpilih) {
      setState(() {
        _tanggalTerpilih = tanggalBaru;
      });
    }
  }

  // Fungsi merapikan format tanggal
  String _formatTanggalRapi(DateTime date) {
    List<String> namaBulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agt', 'Sep', 'Okt', 'Nov', 'Des'];
    final sekarang = DateTime.now();
    String awalan = '';
    
    if (date.year == sekarang.year && date.month == sekarang.month && date.day == sekarang.day) {
      awalan = 'Hari Ini, ';
    }
    return '$awalan${date.day} ${namaBulan[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1D3557)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Catat Pemasukan',
          style: TextStyle(color: Color(0xFF1D3557), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Container(
              decoration: const BoxDecoration(color: Color(0xFF1D3557), shape: BoxShape.circle),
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
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: ListView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
            children: [
              // Badge Aliran Dana Baru
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.account_balance_wallet_outlined, size: 12, color: Color(0xFF3B82F6)),
                        SizedBox(width: 4),
                        Text('ALIRAN DANA BARU', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF3B82F6))),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              const Text(
                'Catat Pemasukan Baru',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1D3557)),
              ),
              const SizedBox(height: 4),
              const Text(
                'Tambahkan sumber dana mahasiswa agar alokasi anggaran mingguanmu selalu akurat dan teratur.',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
              ),
              const SizedBox(height: 24),

              // Card Nominal Pemasukan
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
                        const Text('NOMINAL PEMASUKAN •', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                        GestureDetector(
                          onTap: _resetNominal,
                          child: Row(
                            children: const [
                              Icon(Icons.refresh, size: 12, color: Color(0xFF64748B)),
                              SizedBox(width: 4),
                              Text('Reset', style: TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Text('Rp ', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF3B82F6))),
                        Expanded(
                          child: TextField(
                            controller: _nominalController, // Terhubung ke controller
                            keyboardType: TextInputType.number,
                            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF1D3557)),
                            decoration: const InputDecoration(
                              hintText: '0',
                              hintStyle: TextStyle(color: Color(0xFF94A3B8)),
                              border: InputBorder.none,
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
                          _buildNominalCepat('+Rp 50.000', 50000),
                          const SizedBox(width: 8),
                          _buildNominalCepat('+Rp 100.000', 100000),
                          const SizedBox(width: 8),
                          _buildNominalCepat('+Rp 500.000', 500000),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Kategori Pemasukan
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text('Kategori Pemasukan', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1D3557))),
                  Text('Pilih satu', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                ],
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 2.5,
                ),
                itemCount: _daftarKategori.length,
                itemBuilder: (context, index) {
                  final kategori = _daftarKategori[index];
                  final title = kategori['title'].toString();
                  final subtitle = kategori['subtitle'].toString();
                  final icon = kategori['icon'] as IconData;
                  final isSelected = _kategoriTerpilih == title;
                  
                  return GestureDetector(
                    onTap: () => setState(() => _kategoriTerpilih = title),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF2C4A6F) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isSelected ? const Color(0xFF2C4A6F) : const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Icon(icon, color: isSelected ? Colors.white : const Color(0xFF64748B), size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title, 
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : const Color(0xFF1D3557)),
                                ),
                                Text(
                                  subtitle, 
                                  style: TextStyle(fontSize: 9, color: isSelected ? Colors.white70 : const Color(0xFF94A3B8)), 
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),

              // Detail Transaksi (Disamakan dengan halaman Pengeluaran)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tanggal Penerimaan', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                    const SizedBox(height: 8),
                    // Tanggal Terhubung dengan Kalender
                    GestureDetector(
                      onTap: () => _pilihTanggal(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today_outlined, color: Color(0xFF64748B), size: 18),
                            const SizedBox(width: 12),
                            Expanded(child: Text(_formatTanggalRapi(_tanggalTerpilih), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1D3557)))),
                            const Icon(Icons.keyboard_arrow_down, color: Color(0xFF64748B)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    const Text('Masuk ke Rekening / E-Wallet', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: const [
                          Icon(Icons.account_balance, color: Color(0xFF64748B), size: 18),
                          SizedBox(width: 12),
                          Expanded(child: Text('Bank Mandiri • 4209', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1D3557)))),
                          Icon(Icons.unfold_more, color: Color(0xFF64748B)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    const Text('Catatan / Keterangan', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9), 
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const TextField(
                        decoration: InputDecoration(
                          hintText: 'Contoh: Uang saku bulanan dari Ibu',
                          hintStyle: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                          border: InputBorder.none,
                          icon: Icon(Icons.edit_note, color: Color(0xFF64748B), size: 18),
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
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.savings_outlined, color: Color(0xFF3B82F6)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('Tips Hemat Mahasiswa', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1D3557))),
                          Text('Sisihkan minimal 10% dari uang saku ini ke pos dana darurat sebelum dipakai jajan!', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Tombol Simpan Pemasukan
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2C4A6F),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
                      SizedBox(width: 8),
                      Text('Simpan Pemasukan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // Fungsi builder tombol ditambahkan parameter nilai
  Widget _buildNominalCepat(String text, int amount) {
    return GestureDetector(
      onTap: () => _tambahNominal(amount),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
      ),
    );
  }
}