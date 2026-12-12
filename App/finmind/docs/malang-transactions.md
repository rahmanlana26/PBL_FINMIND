# Catatan estimasi kehidupan mahasiswa di Malang

Periode: 1 November sampai 11 Desember 2026 (tanggal permintaan).
Ini rekonstruksi berdasarkan batas biaya pengguna, bukan transaksi yang dibuktikan
dengan kuitansi. Setiap catatan yang diimpor ditandai `Estimasi` agar asalnya jelas.
Tidak ada data transaksi yang ditanam ke widget Flutter.

- Kiriman orang tua Rp2.000.000 pada tanggal 1 November dan 1 Desember.
- Kos Rp500.000 pada tanggal 1 setiap bulan.
- Makan Rp12.000–15.000 per pembelian; Jumat satu kali, Selasa/Sabtu tiga kali,
  hari lain dua kali. Jadwal tiga kali merupakan asumsi untuk variasi konsumsi.
- Ngopi 10 kunjungan untuk seluruh periode, Rp7.000–25.000 per kunjungan.
- Kebutuhan akademik total Rp50.000 untuk seluruh periode.
- Perjalanan 2 km/hari, asumsi efisiensi motor 45 km/liter dan bensin
  Rp10.000/liter. Pembelian 1 liter pada 1 dan 23 November: kapasitas perjalanan
  sekitar 90 km untuk kebutuhan 82 km selama 41 hari. Sisa bensin November
  menjelaskan tidak adanya pembelian baru sampai 11 Desember.
- Tidak menambahkan pengeluaran lain yang belum disebut pengguna.

| Periode | Pemasukan | Pengeluaran | Selisih periode |
| --- | ---: | ---: | ---: |
| November | Rp2.000.000 | Rp1.510.000 | Rp490.000 |
| Desember sampai tanggal 11 | Rp2.000.000 | Rp868.000 | Rp1.132.000 |

Total 107 transaksi. Saldo kumulatif estimasi Rp1.622.000 dari saldo awal nol.
Ini berbeda dari selisih Desember karena sisa November dibawa secara aritmetis.

Jalankan `python -B scripts/import_malang_transactions.py` untuk memeriksa jadwal.
Tambahkan `--email EMAIL --inspect` untuk memeriksa akun, atau `--email EMAIL --apply`
untuk menyimpan ke database backend yang dikonfigurasi. Skrip tidak membuat akun,
tidak menghapus riwayat, menolak transaksi lain yang berpotensi tumpang tindih,
dan memeriksa ulang nominal yang tersimpan. Impor identik dapat dijalankan ulang.
Semua perubahan disimpan dalam satu transaksi database, termasuk sinkronisasi
realisasi bulanan. Prediksi ML tidak dibuat atau direkayasa oleh impor.

Dependensi backend dapat ditempatkan di `build/finmind-data-tools`; skrip
menggunakan model dan konfigurasi dari `../../../backend/finmind-BE`.
Pratinjau JSON dan audit sebelum impor berada di `build/malang-import`.
