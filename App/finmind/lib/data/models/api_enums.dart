/// Enum dan konversi nilai enum milik backend FinMind.
///
/// Backend mengirim teks berbahasa Indonesia pada beberapa field (`jenis`,
/// `risk_status`, `prediction_state`, `model_status`). Semua penerjemahan teks
/// ke enum dilakukan **di sini saja**, supaya lapisan UI tidak pernah
/// membandingkan string mentah dari API.
///
/// Sumber kebenaran: `app/schemas/*.py` pada repositori backend.
library;

/// Jenis transaksi.
///
/// Dipetakan dari field `jenis` pada `TransactionOut`:
/// - `pemasukan` → [TransactionType.income]
/// - `pengeluaran` → [TransactionType.expense]
///
/// Pengiriman ke backend wajib lewat [apiValue], bukan `name`.
enum TransactionType {
  /// Uang masuk (`pemasukan`).
  income('pemasukan', 'Pemasukan'),

  /// Uang keluar (`pengeluaran`).
  expense('pengeluaran', 'Pengeluaran');

  const TransactionType(this.apiValue, this.label);

  /// Nilai yang dikirim/diterima backend (`pemasukan` | `pengeluaran`).
  final String apiValue;

  /// Label tampilan berbahasa Indonesia.
  final String label;

  /// `true` bila jenis ini menambah saldo.
  bool get isIncome => this == TransactionType.income;

  /// `true` bila jenis ini mengurangi saldo.
  bool get isExpense => this == TransactionType.expense;

  /// Menerjemahkan `jenis` dari backend.
  ///
  /// Tidak peka huruf besar/kecil dan spasi tepi, karena backend sendiri
  /// menormalkan input dengan `strip().lower()`. Nilai tak dikenal
  /// **melempar** [ArgumentError] alih-alih diam-diam menjadi pemasukan —
  /// kesalahan pemetaan harus terlihat saat pengembangan.
  static TransactionType fromApi(String value) {
    final normalized = value.trim().toLowerCase();
    for (final type in TransactionType.values) {
      if (type.apiValue == normalized) {
        return type;
      }
    }
    throw ArgumentError.value(
      value,
      'jenis',
      'Jenis transaksi tidak dikenal. Nilai yang sah: pemasukan, pengeluaran.',
    );
  }

  /// Varian [fromApi] yang mengembalikan `null` untuk nilai tak dikenal.
  static TransactionType? tryFromApi(String? value) {
    if (value == null) return null;
    try {
      return fromApi(value);
    } on ArgumentError {
      return null;
    }
  }
}

/// Tingkat risiko anggaran (`risk_status`, `predicted_risk_status`,
/// `real_risk_status`).
enum RiskStatus {
  /// Masih aman.
  safe('safe', 'Aman'),

  /// Mendekati batas anggaran.
  warning('warning', 'Waspada'),

  /// Anggaran terlampaui.
  overbudget('overbudget', 'Melebihi Anggaran');

  const RiskStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  /// `true` bila perlu peringatan kuat di UI.
  bool get needsAttention => this != RiskStatus.safe;

  /// Menerjemahkan `risk_status`; `null` bila nilai kosong/tak dikenal.
  ///
  /// Sengaja tidak melempar: field ini juga dipakai pada kolom opsional
  /// (`real_risk_status`), dan `null` di sana berarti "tidak dapat dihitung".
  static RiskStatus? tryParse(String? value) {
    if (value == null) return null;
    final normalized = value.trim().toLowerCase();
    for (final status in RiskStatus.values) {
      if (status.apiValue == normalized) {
        return status;
      }
    }
    return null;
  }
}

/// Kesegaran snapshot prediksi (`prediction_state`).
///
/// Snapshot `stale` berarti transaksi atau anggaran berubah setelah prediksi
/// disimpan, sehingga angka proyeksi **tidak lagi** mencerminkan kondisi
/// terbaru. UI wajib menampilkan penanda bila bernilai [stale].
enum PredictionState {
  /// Belum pernah ada prediksi.
  never('never', 'Belum ada prediksi'),

  /// Snapshot sesuai kondisi terbaru.
  fresh('fresh', 'Terbaru'),

  /// Snapshot usang karena data berubah setelah prediksi dibuat.
  stale('stale', 'Perlu diperbarui');

  const PredictionState(this.apiValue, this.label);

  final String apiValue;
  final String label;

  /// `true` bila angka proyeksi boleh dianggap mencerminkan kondisi saat ini.
  bool get isTrustworthy => this == PredictionState.fresh;

  /// `true` bila sebaiknya pengguna diminta menjalankan ulang prediksi.
  bool get recommendsRefresh => this == PredictionState.stale;

  /// Menerjemahkan `prediction_state`; nilai kosong/tak dikenal menjadi
  /// [never] (perilaku default backend).
  static PredictionState parse(String? value) {
    if (value == null) return PredictionState.never;
    final normalized = value.trim().toLowerCase();
    for (final state in PredictionState.values) {
      if (state.apiValue == normalized) {
        return state;
      }
    }
    return PredictionState.never;
  }
}

/// Status artefak model ML (`model_status`).
///
/// Prediksi **tidak selalu** tersedia. Nilai [ok] berarti angka prediksi sah;
/// selain itu UI harus menampilkan alasan ([message]) dan tidak menyajikan
/// angka proyeksi seolah-olah hasil model.
enum ModelStatus {
  /// Model menjawab normal.
  ok('OK', 'Model aktif', 'Prediksi dihasilkan oleh model.'),

  /// Riwayat transaksi belum cukup (butuh ±28 hari).
  insufficientHistory(
    'INSUFFICIENT_HISTORY',
    'Riwayat belum cukup',
    'Riwayat transaksi belum mencapai 28 hari, sehingga proyeksi 7 hari '
        'belum dapat dihitung.',
  ),

  /// Layanan ML tidak dapat dihubungi.
  unavailable(
    'ML_UNAVAILABLE',
    'Model tidak tersedia',
    'Layanan prediksi tidak dapat dihubungi. Angka proyeksi belum tersedia.',
  ),

  /// Fitur ML dimatikan lewat konfigurasi backend.
  disabled(
    'ML_DISABLED',
    'Model dinonaktifkan',
    'Fitur prediksi sedang dinonaktifkan oleh administrator.',
  ),

  /// Input yang dikirim ke ML tidak valid.
  invalidInput(
    'ML_INVALID_INPUT',
    'Data belum valid',
    'Data transaksi belum memenuhi syarat untuk diprediksi.',
  ),

  notGenerated(
    'NOT_GENERATED',
    'Belum ada prediksi',
    'Belum ada snapshot tersimpan. Jalankan prediksi untuk bulan berjalan.',
  ),

  /// Status yang belum dikenal klien.
  unknown(
    'UNKNOWN',
    'Status tidak dikenal',
    'Status model tidak dikenali aplikasi.',
  );

  const ModelStatus(this.apiValue, this.label, this.message);

  final String apiValue;

  /// Label singkat untuk chip/badge.
  final String label;

  /// Penjelasan lengkap yang layak ditampilkan ke pengguna.
  final String message;

  /// `true` hanya bila angka prediksi berasal dari model yang benar-benar jalan.
  bool get isAvailable => this == ModelStatus.ok;

  /// `true` bila pengguna perlu tahu mengapa prediksi tidak muncul.
  bool get shouldExplainToUser => this != ModelStatus.ok;

  /// Menerjemahkan `model_status` dari backend.
  static ModelStatus parse(String? value) {
    if (value == null) return ModelStatus.unknown;
    final normalized = value.trim().toUpperCase();
    for (final status in ModelStatus.values) {
      if (status.apiValue == normalized) {
        return status;
      }
    }
    return ModelStatus.unknown;
  }
}

/// Sumber angka pemasukan pada dashboard (`income_source`).
///
/// Backend memakai anggaran bulanan sebagai pengganti pemasukan ketika bulan
/// tersebut belum punya transaksi pemasukan. UI **wajib** menandai kondisi ini
/// agar pengguna tidak mengira uangnya benar-benar masuk.
enum IncomeSource {
  /// Dihitung dari transaksi pemasukan (akurat).
  transaksi('transaksi', 'Dari transaksi'),

  /// Estimasi dari anggaran bulanan, bukan pemasukan nyata.
  anggaran('anggaran', 'Estimasi dari anggaran'),

  /// Tidak ada data sama sekali.
  kosong('kosong', 'Belum ada data');

  const IncomeSource(this.apiValue, this.label);

  final String apiValue;
  final String label;

  /// `true` bila angka pemasukan bukan realisasi transaksi.
  bool get isEstimated => this != IncomeSource.transaksi;

  /// Menerjemahkan `income_source`; nilai tak dikenal menjadi [transaksi]
  /// karena itu default backend.
  static IncomeSource parse(String? value) {
    if (value == null) return IncomeSource.transaksi;
    final normalized = value.trim().toLowerCase();
    for (final source in IncomeSource.values) {
      if (source.apiValue == normalized) {
        return source;
      }
    }
    return IncomeSource.transaksi;
  }
}

/// Peran pengguna (`UserOut.role`).
///
/// Dipakai untuk menentukan tujuan navigasi Flutter. **Jangan** memakai
/// `redirect_url` dari respons login: nilainya path web backend
/// (`/mahasiswa/dashboard`), bukan route aplikasi.
enum UserRole {
  /// Mahasiswa (pengguna utama aplikasi mobile).
  mahasiswa('mahasiswa', 'Mahasiswa'),

  /// Administrator.
  admin('admin', 'Administrator');

  const UserRole(this.apiValue, this.label);

  final String apiValue;
  final String label;

  /// `true` bila pengguna berhak membuka ringkasan agregat platform.
  bool get isAdmin => this == UserRole.admin;

  /// Menerjemahkan `role`; nilai tak dikenal menjadi [mahasiswa] agar
  /// aplikasi tetap dapat dibuka (sesuai default `UserCreate`).
  static UserRole parse(String? value) {
    if (value == null) return UserRole.mahasiswa;
    final normalized = value.trim().toLowerCase();
    for (final role in UserRole.values) {
      if (role.apiValue == normalized) {
        return role;
      }
    }
    return UserRole.mahasiswa;
  }
}
