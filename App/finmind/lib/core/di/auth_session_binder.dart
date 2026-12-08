import 'package:finmind/presentation/bloc/auth/auth_cubit.dart';

/// Penghubung antara [ApiClient] dan [AuthCubit] tanpa saling bergantung.
///
/// `ApiClient.onUnauthorized` bersifat `final` sehingga harus diberikan saat
/// klien dibuat, sedangkan `AuthCubit` baru ada setelah `AppDependencies`
/// membangun provider-nya. Bila `ApiClient` dibuat dengan referensi langsung
/// ke cubit, urutan pembuatan menjadi melingkar: klien butuh cubit, cubit
/// butuh repository, repository butuh klien.
///
/// Objek ini memutus lingkaran tersebut:
///
/// ```text
/// AuthSessionBinder ──> ApiClient.onUnauthorized   (dibuat lebih dulu)
///        ^
///        └──────────── AppDependencies.bind(cubit) (didaftarkan kemudian)
/// ```
///
/// Dengan begitu `ApiClient` tetap satu instance dan tidak perlu ditulis
/// ulang, sementara setiap HTTP 401 yang diterima klien tetap dapat
/// diteruskan ke [AuthCubit.handleSessionExpired].
class AuthSessionBinder {
  AuthCubit? _cubit;

  /// `true` bila sudah ada cubit yang terdaftar.
  bool get isBound => _cubit != null;

  /// Mendaftarkan cubit yang akan menerima notifikasi sesi berakhir.
  ///
  /// Dipanggil sekali oleh `AppDependencies.initState`.
  void bind(AuthCubit cubit) {
    _cubit = cubit;
  }

  /// Melepas cubit, dipanggil oleh `AppDependencies.dispose` agar callback
  /// yang tertinggal tidak menyentuh cubit yang sudah ditutup.
  void unbind() {
    _cubit = null;
  }

  /// Callback yang dipasang sebagai `ApiClient.onUnauthorized`.
  ///
  /// Aman dipanggil kapan pun: bila belum ada cubit terdaftar (mis. 401
  /// terjadi sebelum `AppDependencies` terbangun) atau cubit sudah ditutup,
  /// notifikasi diabaikan tanpa melempar galat.
  void notifySessionExpired() {
    final cubit = _cubit;
    if (cubit == null || cubit.isClosed) return;
    cubit.handleSessionExpired();
  }
}
