import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/data/models/user.dart';
import 'package:finmind/presentation/bloc/auth/auth_state.dart';

/// Penerjemah [AuthState] menjadi teks siap tampil untuk halaman profil.
///
/// Seluruh nilai di sini berasal dari `GET /api/auth/me` (lihat [User]):
///
/// | Backend | Dipakai untuk |
/// |---|---|
/// | `id` | identitas internal (tidak ditampilkan) |
/// | `email` | baris "Email" + label kartu identitas |
/// | `nim` | baris "NIM" (hanya bila akun memilikinya) |
/// | `nama` | judul kartu identitas + inisial avatar |
/// | `role` | label peran |
/// | `created_at` | baris "Bergabung sejak" |
///
/// **Email adalah kredensial login**, sehingga ia yang ditampilkan sebagai
/// identitas utama. Backend **belum** menyediakan semester, nomor telepon,
/// maupun foto profil. Karena itu kelas ini sengaja tidak punya getter untuk
/// field tersebut: nilai yang tidak ada tidak boleh dikarang di lapisan UI.
///
/// Semua getter aman dipanggil saat [AuthState.user] masih `null` (sesi
/// sedang diperiksa atau sudah berakhir) sehingga halaman tidak perlu
/// memeriksa null sendiri.
class ProfileView {
  const ProfileView._();

  /// Placeholder untuk data yang tidak tersedia dari backend.
  ///
  /// Dipakai alih-alih angka/teks karangan supaya pengguna tahu bahwa
  /// informasinya memang belum ada.
  static const String unavailable = '—';

  /// Nama tampilan; `null` bila profil belum tersedia.
  static String? displayName(AuthState state) {
    final nama = state.user?.nama.trim() ?? '';
    return nama.isEmpty ? null : nama;
  }

  /// Inisial avatar dari [User.initials] (mis. `Arya Ramadhan` → `AR`).
  ///
  /// Mengembalikan [unavailable] bila belum ada pengguna, bukan huruf karangan.
  static String initials(AuthState state) =>
      state.user?.initials ?? unavailable;

  /// Email login pengguna; [unavailable] bila kosong/belum tersedia.
  static String email(AuthState state) {
    final email = state.user?.email.trim() ?? '';
    return email.isEmpty ? unavailable : email;
  }

  /// NIM pengguna; [unavailable] bila akun tidak memilikinya.
  ///
  /// Sejak login memakai email, NIM bersifat opsional — akun admin biasanya
  /// tidak punya NIM, dan itu bukan kesalahan data.
  static String nim(AuthState state) {
    final nim = state.user?.nim?.trim() ?? '';
    return nim.isEmpty ? unavailable : nim;
  }

  /// `true` bila pengguna benar-benar memiliki NIM untuk ditampilkan.
  static bool hasNim(AuthState state) => (state.user?.nim ?? '').trim().isNotEmpty;

  /// Label peran dari [User.role] (`Mahasiswa` / `Administrator`).
  static String roleLabel(AuthState state) =>
      state.user?.role.label ?? unavailable;

  /// Tanggal bergabung hasil `formatTanggal`, atau `null` bila `created_at`
  /// tidak ada/tidak valid sehingga barisnya disembunyikan.
  static String? joinedAt(AuthState state) {
    final createdAt = state.user?.createdAt;
    if (createdAt == null) return null;
    return formatTanggal(createdAt, pattern: 'd MMMM yyyy');
  }

  /// Subjudul kartu identitas: peran saja.
  ///
  /// Semester tidak disertakan karena backend belum mengirimnya.
  static String subtitle(AuthState state) {
    final role = state.user?.role.label;
    return role == null ? 'Profil belum tersedia' : '$role FinMind';
  }

  /// `true` bila profil pengguna sudah dapat ditampilkan.
  static bool hasProfile(AuthState state) => state.user != null;

  /// `true` bila profil sedang diperiksa/diambil.
  static bool isLoading(AuthState state) =>
      state.isChecking || (state.isAuthenticated && state.user == null);

  /// `true` bila halaman perlu menawarkan tombol "Coba lagi".
  static bool canRetry(AuthState state) => state.error != null;

  /// Pesan galat terakhir yang layak ditampilkan; `null` bila tidak ada.
  static String? errorMessage(AuthState state) => state.error?.message;
}
