import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/repositories/auth_repository.dart';
import 'package:finmind/presentation/bloc/auth/auth_state.dart';
import 'package:finmind/presentation/bloc/common/cubit_error.dart';

/// Mengelola sesi pengguna FinMind: pemeriksaan awal, login, dan logout.
///
/// Cubit ini **tidak** menyimpan token; token tetap di `TokenStorage` melalui
/// [AuthRepository]. Tugasnya hanya menyediakan [AuthState] yang dapat dipakai
/// lapisan navigasi untuk memilih halaman awal berdasarkan [AuthState.role].
class AuthCubit extends Cubit<AuthState> {
  AuthCubit({required AuthRepository authRepository}) : this._(authRepository);

  AuthCubit._(this._authRepository) : super(const AuthState.initial());

  final AuthRepository _authRepository;

  /// Memeriksa sesi tersimpan saat aplikasi dibuka.
  ///
  /// Alur:
  /// 1. Tidak ada token → [AuthStatus.unauthenticated] (tanpa request).
  /// 2. Token ada dan `GET /api/auth/me` berhasil → [AuthStatus.authenticated].
  /// 3. Token ada tetapi server membalas 401 → token sudah dihapus
  ///    `ApiClient`, state menjadi [AuthStatus.unauthenticated].
  /// 4. Gagal karena jaringan/timeout/5xx → sesi dianggap **tidak** diketahui
  ///    ([AuthStatus.unauthenticated] + [AuthState.error]) agar pengguna tidak
  ///    terjebak di layar kosong; token sengaja **tidak** dihapus supaya
  ///    percobaan berikutnya masih bisa memulihkan sesi.
  Future<void> checkSession() async {
    emit(state.copyWith(clearError: true));

    final hasToken = await _authRepository.hasSession();
    if (!hasToken) {
      emit(const AuthState(status: AuthStatus.unauthenticated));
      return;
    }

    try {
      final user = await _authRepository.me();
      emit(AuthState(status: AuthStatus.authenticated, user: user));
    } on ApiException catch (error) {
      emit(
        AuthState(
          status: AuthStatus.unauthenticated,
          error: CubitError.fromException(error),
        ),
      );
    }
  }

  /// Login dengan email dan password.
  ///
  /// Setelah berhasil, state langsung memuat [AuthState.user] sehingga UI dapat
  /// mengarahkan sesuai [AuthState.role] tanpa memanggil `me()` lagi.
  Future<void> login({required String email, required String password}) async {
    if (state.isSubmitting) return;
    emit(state.copyWith(isSubmitting: true, clearError: true));

    try {
      final response = await _authRepository.login(
        email: email,
        password: password,
      );
      emit(AuthState(status: AuthStatus.authenticated, user: response.user));
    } on ApiException catch (error) {
      emit(
        AuthState(
          status: AuthStatus.unauthenticated,
          isSubmitting: false,
          error: CubitError.fromException(error),
        ),
      );
    }
  }

  /// Mengambil ulang profil pengguna aktif, mis. setelah data diubah.
  Future<void> refreshProfile() async {
    if (!state.isAuthenticated) return;
    try {
      final user = await _authRepository.me();
      emit(state.copyWith(user: user, clearError: true));
    } on ApiException catch (error) {
      if (error.requiresReauthentication) {
        emit(
          AuthState(
            status: AuthStatus.unauthenticated,
            error: CubitError.fromException(error),
          ),
        );
        return;
      }
      emit(state.copyWith(error: CubitError.fromException(error)));
    }
  }

  /// Logout: token lokal selalu dihapus oleh [AuthRepository] meskipun server
  /// gagal dihubungi, sehingga state tetap menjadi
  /// [AuthStatus.unauthenticated].
  Future<void> logout() async {
    if (state.isSubmitting) return;
    emit(state.copyWith(isSubmitting: true, clearError: true));

    try {
      await _authRepository.logout();
    } on ApiException catch (error) {
      // Token sudah terhapus di `finally` repository; pengguna tetap keluar.
      emit(
        const AuthState(status: AuthStatus.unauthenticated)
            .copyWith(error: CubitError.fromException(error)),
      );
      return;
    }

    emit(const AuthState(status: AuthStatus.unauthenticated));
  }

  /// Dipanggil oleh lapisan navigasi ketika `ApiClient.onUnauthorized` terpicu
  /// (HTTP 401 pada request mana pun). Token sudah dihapus klien.
  void handleSessionExpired() {
    if (!state.isAuthenticated) return;
    emit(
      const AuthState(
        status: AuthStatus.unauthenticated,
        error: CubitError(
          message: 'Sesi Anda sudah berakhir. Silakan login kembali.',
          type: ApiErrorType.unauthorized,
          statusCode: 401,
          sessionExpired: true,
        ),
      ),
    );
  }
}
