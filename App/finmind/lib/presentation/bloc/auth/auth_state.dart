import 'package:equatable/equatable.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/user.dart';
import 'package:finmind/presentation/bloc/common/cubit_error.dart';

/// Status sesi pengguna yang dipakai untuk menentukan halaman awal aplikasi.
enum AuthStatus {
  /// Sesi belum diperiksa (aplikasi baru dibuka).
  unknown,

  /// Pengguna sudah terautentikasi dan profilnya tersedia.
  authenticated,

  /// Pengguna belum login atau sesinya sudah berakhir.
  unauthenticated,
}

/// State [AuthCubit].
///
/// [user] dan [role] hanya terisi saat [status] bernilai
/// [AuthStatus.authenticated]. Navigasi **wajib** memakai [role], bukan
/// `redirect_url` dari backend (nilai itu path web, bukan route Flutter).
class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.isSubmitting = false,
    this.error,
  });

  /// State awal saat aplikasi dibuka: sesi belum diperiksa.
  const AuthState.initial() : this();

  final AuthStatus status;

  /// Profil pengguna aktif; `null` bila belum login.
  final User? user;

  /// `true` selama login/logout berjalan agar UI dapat menonaktifkan tombol.
  final bool isSubmitting;

  /// Kegagalan terakhir; `null` bila tidak ada.
  final CubitError? error;

  /// Peran pengguna; `null` bila belum login.
  UserRole? get role => user?.role;

  /// `true` bila pengguna boleh membuka tampilan admin.
  bool get isAdmin => user?.isAdmin ?? false;

  /// `true` selama sesi masih diperiksa (splash screen).
  bool get isChecking => status == AuthStatus.unknown;

  /// `true` bila pengguna sudah login.
  bool get isAuthenticated => status == AuthStatus.authenticated;

  /// `true` bila pengguna belum login atau sesinya berakhir.
  bool get isUnauthenticated => status == AuthStatus.unauthenticated;

  AuthState copyWith({
    AuthStatus? status,
    User? user,
    bool? isSubmitting,
    CubitError? error,
    bool clearError = false,
    bool clearUser = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [status, user, isSubmitting, error];

  @override
  String toString() =>
      'AuthState(status: ${status.name}, '
      'role: ${role?.apiValue}, submitting: $isSubmitting, error: $error)';
}
