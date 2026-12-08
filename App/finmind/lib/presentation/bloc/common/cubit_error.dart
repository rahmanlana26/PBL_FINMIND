import 'package:equatable/equatable.dart';

import 'package:finmind/data/api_exception.dart';

/// Ringkasan kegagalan yang siap ditampilkan cubit ke UI.
///
/// Seluruh cubit FinMind menerjemahkan [ApiException] lewat [fromException]
/// agar pesan, jenis kesalahan, dan penanda sesi berakhir konsisten di semua
/// fitur. Kelas ini **tidak** menyimpan exception aslinya supaya state tetap
/// `Equatable` dan aman dibandingkan pada tes.
class CubitError extends Equatable {
  const CubitError({
    required this.message,
    this.type = ApiErrorType.unknown,
    this.statusCode,
    this.sessionExpired = false,
  });

  /// Menerjemahkan [ApiException] menjadi state yang layak tampil.
  ///
  /// Memakai [ApiException.userFacingMessage] sehingga pesan sudah memuat
  /// petunjuk tindakan (mis. "Periksa koneksi internet Anda"). HTTP 401 diberi
  /// [sessionExpired] `true` karena `ApiClient` sudah menghapus token dan
  /// pengguna perlu login ulang.
  factory CubitError.fromException(ApiException exception) {
    return CubitError(
      message: exception.userFacingMessage,
      type: exception.type,
      statusCode: exception.statusCode,
      sessionExpired: exception.requiresReauthentication,
    );
  }

  /// Pesan berbahasa Indonesia yang siap ditampilkan ke pengguna.
  final String message;

  /// Klasifikasi kesalahan dari lapisan data.
  final ApiErrorType type;

  /// Kode status HTTP bila respons berasal dari server.
  final int? statusCode;

  /// `true` bila sesi pengguna berakhir sehingga UI harus mengarahkan ke login.
  final bool sessionExpired;

  @override
  List<Object?> get props => [message, type, statusCode, sessionExpired];

  @override
  String toString() => 'CubitError(${type.name}, $statusCode): $message';
}
