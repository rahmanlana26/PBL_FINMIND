import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:finmind/common/widgets/button/basic_app_button.dart';
import 'package:finmind/common/widgets/cards/metric_card.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/common/widgets/scaffold_with_navbar.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/di/app_dependencies.dart';
import 'package:finmind/presentation/bloc/auth/auth_cubit.dart';
import 'package:finmind/presentation/bloc/auth/auth_state.dart';
import 'package:finmind/presentation/helpers/profile_view.dart';

/// Halaman profil pengguna.
///
/// Seluruh data identitas berasal dari [AuthState.user] yang diisi
/// `GET /api/auth/me` (lihat `AuthCubit.checkSession` dan
/// `AuthCubit.refreshProfile`). Tidak ada nilai contoh yang ditulis langsung di
/// widget ini: field yang belum tersedia di backend ditampilkan lewat
/// [ProfileView.unavailable].
///
/// Logout **tidak** menavigasi sendiri. `AuthCubit.logout()` mengubah
/// [AuthState] menjadi [AuthStatus.unauthenticated], lalu `RootGate`
/// menampilkan `LoginPage`. Dengan begitu tidak ada dua jalur navigasi yang
/// bisa saling menutupi.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  /// Tombol utama "Keluar Akun".
  static const Key logoutButtonKey = Key('profile-logout-button');

  /// Tombol konfirmasi di dalam dialog logout.
  static const Key confirmLogoutKey = Key('profile-confirm-logout');

  /// Tombol batal di dalam dialog logout.
  static const Key cancelLogoutKey = Key('profile-cancel-logout');

  /// Tombol "Coba lagi" saat profil gagal dimuat.
  static const Key retryButtonKey = Key('profile-retry-button');

  /// Indikator proses logout sedang berjalan.
  static const Key logoutProgressKey = Key('profile-logout-progress');

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const int _inactiveTabIndex = -1;

  /// Mencegah `refreshProfile()` dipanggil berulang saat widget di-rebuild.
  bool _profileRequested = false;

  /// Status sesi terakhir yang terlihat, dipakai mendeteksi akhir sesi.
  AuthStatus? _lastStatus;

  @override
  void initState() {
    super.initState();
    // Profil dimuat sekali setelah frame pertama. `RootGate` sudah memanggil
    // `checkSession()` untuk aplikasi, tetapi halaman ini tetap meminta data
    // terbaru supaya perubahan dari perangkat lain ikut terlihat ketika
    // pengguna membuka profil.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshProfile();
    });
  }

  /// Menutup halaman ini bila sesi berakhir.
  ///
  /// `ProfilePage` dibuka lewat `Navigator.push` dari tombol profil pada app
  /// bar, jadi halaman ini berada **di atas** `RootGate`. Ketika logout
  /// mengubah [AuthState] menjadi [AuthStatus.unauthenticated], `RootGate`
  /// hanya mengganti halaman di bawah route ini; tanpa `pop` pengguna akan
  /// tetap melihat profil yang sudah tidak berlaku.
  ///
  /// `pop` di sini bukan navigasi ke halaman tujuan (itu tetap tugas
  /// `RootGate`), melainkan pembersihan route milik halaman ini sendiri.
  void _tutupJikaSesiBerakhir(AuthState state) {
    final status = state.status;
    final sebelumnya = _lastStatus;
    _lastStatus = status;

    // Hanya bereaksi pada perubahan authenticated â†’ unauthenticated, dan hanya
    // bila halaman ini memang dapat ditutup.
    final sesiBerakhir =
        sebelumnya == AuthStatus.authenticated &&
        status == AuthStatus.unauthenticated;
    if (!sesiBerakhir || !mounted) return;

    final navigator = Navigator.of(context);
    if (!navigator.canPop()) return;

    // Dijadwalkan setelah frame agar tidak mengubah tree saat `build` berjalan.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      navigator.pop();
    });
  }

  /// Meminta profil terbaru; aman dipanggil walau sesi belum siap.
  void _refreshProfile() {
    if (_profileRequested) return;
    _profileRequested = true;
    AppDependencies.authOf(context).refreshProfile();
  }

  /// Menampilkan dialog konfirmasi lalu menjalankan logout bila disetujui.
  ///
  /// Batal â†’ tidak ada request apa pun. Setuju â†’ `AuthCubit.logout()`; token
  /// lokal selalu dihapus `AuthRepository` meskipun server gagal dihubungi,
  /// sehingga pengguna tetap keluar.
  Future<void> _konfirmasiLogout() async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar Akun?'),
        content: const Text(
          'Anda akan keluar dari FinMind. Data transaksi dan anggaran tetap '
          'tersimpan di akun Anda.',
        ),
        actions: [
          TextButton(
            key: ProfilePage.cancelLogoutKey,
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            key: ProfilePage.confirmLogoutKey,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Keluar',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );

    if (!mounted || setuju != true) return;

    // Navigasi ke halaman login ditangani `RootGate` setelah state berubah.
    await AppDependencies.authOf(context).logout();
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppConstants.responsiveHorizontalPadding(
      MediaQuery.sizeOf(context).width,
    );

    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        // Tutup halaman ini bila logout/sesi berakhir terjadi saat terbuka.
        _tutupJikaSesiBerakhir(state);

        return ScaffoldWithNavBar(
          currentIndex: _inactiveTabIndex,
          backgroundColor: AppColors.background,
          appBar: FinMindAppBar.subPage(
            title: 'Profil Saya',
            pageIcon: Icons.person_outline_rounded,
            showProfileButton: false,
          ),
          body: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              scrollbars: false,
              dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse},
            ),
            child: ListView(
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                horizontalPad,
                12.0,
                horizontalPad,
                AppConstants.bottomScrollPadding,
              ),
              children: [
                // 1. Kartu identitas dari `GET /api/auth/me`.
                _buildIdentityCard(state),
                const SizedBox(height: 18),

                // 2. Ringkasan peran akun (bukan angka karangan).
                _buildAccountSummary(state),
                const SizedBox(height: 22),

                // 3. Logout melalui `AuthCubit`.
                _buildLogoutButton(state),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Kartu identitas: avatar inisial, nama, peran, email, NIM (bila ada), dan
  /// tanggal bergabung.
  ///
  /// Semua nilai berasal dari [AuthState.user]. Bila profil belum tersedia,
  /// kartu menampilkan placeholder dan tombol "Coba lagi" alih-alih nama
  /// contoh.
  Widget _buildIdentityCard(AuthState state) {
    final nama = ProfileView.displayName(state);
    final joinedAt = ProfileView.joinedAt(state);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: const BoxDecoration(
                  color: AppColors.primaryDark,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    ProfileView.initials(state),
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nama ?? 'Profil belum tersedia',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ProfileView.subtitle(state),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Email adalah kredensial login, jadi ia yang ditampilkan
                    // sebagai identitas utama.
                    PillTag(
                      label: ProfileView.email(state),
                      variant: PillTagVariant.info,
                      fontSize: 10,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                    ),
                    // NIM hanya muncul bila akun benar-benar memilikinya; akun
                    // admin biasanya tidak punya, dan itu bukan data hilang.
                    if (ProfileView.hasNim(state)) ...[
                      const SizedBox(height: 4),
                      PillTag(
                        label: 'NIM ${ProfileView.nim(state)}',
                        variant: PillTagVariant.info,
                        fontSize: 10,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          // Tanggal bergabung hanya muncul bila backend mengirim `created_at`.
          if (joinedAt != null) ...[
            const SizedBox(height: 16),
            const Divider(height: 1, thickness: 1, color: AppColors.divider),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.event_available_outlined,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Bergabung sejak $joinedAt',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (ProfileView.canRetry(state)) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: ProfilePage.retryButtonKey,
                onPressed: () {
                  _profileRequested = false;
                  _refreshProfile();
                },
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Coba lagi'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Ringkasan akun.
  ///
  /// Sebelumnya berisi "Status Akun: Aktif / Pro" dan "Target Menabung" yang
  /// merupakan angka karangan. Backend tidak menyediakan keduanya, jadi yang
  /// ditampilkan sekarang hanya nilai yang benar-benar dikirim `me()`:
  /// peran dan ada/tidaknya `created_at`.
  Widget _buildAccountSummary(AuthState state) {
    final joinedAt = ProfileView.joinedAt(state);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: MetricCard(
            compact: true,
            label: 'Peran Akun',
            value: ProfileView.roleLabel(state),
            icon: Icons.badge_outlined,
            iconColor: AppColors.accentBlue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: MetricCard(
            compact: true,
            label: 'Terdaftar Sejak',
            value: joinedAt ?? ProfileView.unavailable,
            icon: Icons.event_available_outlined,
            iconColor: AppColors.accentBlue,
          ),
        ),
      ],
    );
  }

  /// Tombol logout beserta status prosesnya.
  ///
  /// Saat [AuthState.isSubmitting] bernilai `true`, tombol dinonaktifkan dan
  /// indikator progres ditampilkan supaya pengguna tidak menekan dua kali.
  Widget _buildLogoutButton(AuthState state) {
    final sedangKeluar = state.isSubmitting;

    return Column(
      children: [
        BasicAppButton(
          key: ProfilePage.logoutButtonKey,
          title: 'Keluar Akun (Logout)',
          isOutlined: true,
          icon: Icons.logout,
          iconSize: 18,
          backgroundColor: AppColors.dangerSoft,
          foregroundColor: AppColors.danger,
          borderColor: const Color(0xFFFCA5A5),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.danger,
          ),
          onPressed: sedangKeluar ? null : _konfirmasiLogout,
        ),
        if (sedangKeluar) ...[
          const SizedBox(height: 12),
          const SizedBox(
            key: ProfilePage.logoutProgressKey,
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ],
      ],
    );
  }
}
