# Uji Integrasi Fase 5 — FinMind

Direktori ini berisi uji integrasi yang menjalankan jalur kode **asli**
(`ApiClient`, repositori, dan cubit) terhadap backend FastAPI yang benar-benar
berjalan. Berbeda dari uji unit di `test/*_test.dart` yang memakai
`FakeResponseAdapter`, uji di sini tidak memalsukan HTTP.

## Prasyarat

1. Backend FinMind berjalan dan dapat dijangkau:

   ```powershell
   curl http://127.0.0.1:8000/api/health
   # {"status":"ok","app":"FinMind","env":"local"}
   ```

2. Akun mahasiswa untuk pengujian tersedia. **Login memakai email**, bukan NIM.
   Bila belum ada, buat lewat admin:

   ```powershell
   $login = Invoke-RestMethod -Uri 'http://127.0.0.1:8000/api/auth/login' `
     -Method POST -ContentType 'application/json' `
     -Body '{"email":"admin@finmind.app","password":"Admin123"}'
   $h = @{ Authorization = "Bearer $($login.access_token)" }
   Invoke-RestMethod -Uri 'http://127.0.0.1:8000/api/dashboard/admin/users' `
     -Method POST -Headers $h -ContentType 'application/json' `
     -Body '{"email":"uji5601@finmind.app","password":"Test1234","nama":"Mahasiswa Uji Integrasi","role":"mahasiswa"}'
   ```

   `nim` bersifat opsional pada `UserCreate`; login tetap memakai `email`.

## Menjalankan

```powershell
flutter test test/integration
```

Nilai bawaan sudah menunjuk `127.0.0.1:8000` dan akun
`244107029999@finmind.app`. Untuk lingkungan lain, timpa lewat `--dart-define`:

```powershell
flutter test test/integration `
  --dart-define=API_BASE_URL=http://192.168.100.122:8000 `
  --dart-define=FINMIND_TEST_EMAIL=uji5601@finmind.app `
  --dart-define=FINMIND_TEST_PASSWORD=Test1234 `
  --dart-define=FINMIND_TEST_ADMIN_EMAIL=admin@finmind.app `
  --dart-define=FINMIND_TEST_ADMIN_PASSWORD=Admin123
```

## Perilaku saat backend mati

Keterjangkauan backend diperiksa sekali lewat `LiveBackend.probe()`, yang
dipanggil sebagai `setUpAll` teratas pada setiap berkas. Bila backend tidak
hidup, tes **dilewati** dengan pesan yang menjelaskan cara menyalakannya —
bukan dilaporkan gagal, karena kegagalan lingkungan bukan cacat aplikasi.

Perhatikan bahwa `skip:` pada `test()` dievaluasi saat deklarasi, sehingga
`LiveBackend.skipOrRun` hanya membaca hasil `probe()`; ia tidak melakukan
pemeriksaan jaringan sendiri.

## Kebersihan data dan isolasi akun

Setiap berkas uji menandai catatan transaksi dengan `[uji-integrasi-5.x]` dan
menghapusnya pada `setUp`.

**Penting:** `flutter test` menjalankan beberapa berkas secara paralel, sementara
dashboard, anggaran, dan prediksi dihitung backend dari **seluruh** transaksi
milik satu akun. Bila semua berkas berbagi satu akun, penulisan yang bersamaan
akan saling menggeser agregat sehingga asersi selisih gagal — bukan karena cacat
aplikasi. Karena itu berkas yang memeriksa agregat memakai akun sendiri lewat
`LiveBackend.ensureStudentAccount('<suffix>')`, yang membuat akun via admin dan
memakainya ulang bila sudah ada.

## Temuan kontrak yang memengaruhi asersi

`GET /api/dashboard/summary` mengisi `total_income` dari **transaksi** bila ada,
tetapi jatuh ke `monthly_budget` bila belum ada transaksi sama sekali
(`income_source` bernilai `anggaran`). Karena itu uji yang mengukur pertumbuhan
pemasukan harus memakai `raw_transaction_income`, bukan `total_income`.

`daily_trend` disusun backend dengan menyebar realisasi bulanan secara linear,
sehingga `daily_expense` bernilai sama setiap hari. Nilai itu **tidak** dirender
klien; grafik memakai `cumulative_actual` dan `cumulative_projected`.

`transaction_count` pada ringkasan dashboard adalah **jumlah transaksi
pengeluaran pengguna pada periode itu** (dihitung dari tabel transaksi), bukan
jumlah baris yang dikirim ke FinMind-ML. Sebelumnya nilainya berasal dari audit
payload ML sehingga menjadi `0` saat ML nonaktif, riwayat < 28 hari, atau layanan
ML mati — padahal `current_expense` tetap terisi.

## Berkas

| Berkas | Cakupan |
|---|---|
| `auth_integration_test.dart` | 5.2 — login, JWT, auto-login, logout, 401, jaringan, timeout |
| `transaction_integration_test.dart` | 5.3 — kategori, CRUD transaksi, filter, konsistensi |
| `dashboard_budget_integration_test.dart` | 5.4 — ringkasan, tren, anggaran, sinkronisasi |
| `ml_integration_test.dart` | 5.5 — status model, larangan angka prediksi palsu |
| `e2e_flow_integration_test.dart` | 5.6 — alur utuh login sampai logout |
| `support/live_backend.dart` | konfigurasi + pembuat repositori |

## Catatan lingkungan

- `flutter_secure_storage` memakai platform channel yang tidak tersedia pada
  `flutter test`, sehingga uji memakai `FakeTokenStorage` berbasis memori.
  Penyimpanan token yang sesungguhnya sudah diverifikasi pada perangkat fisik
  (Fase 5.7): nilainya tersimpan terenkripsi Tink AES-GCM di
  `shared_prefs/FlutterSecureStorage.xml`.
- `POST /api/ml/predict` meneruskan permintaan ke layanan ML dan dapat memakan
  waktu hingga ~5 detik ketika layanan tersebut mati. Uji ML karena itu memakai
  `receiveTimeout` bawaan (30 detik).
