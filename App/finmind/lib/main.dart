import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:finmind/core/configs/theme/app_theme.dart';
import 'package:finmind/core/di/app_dependencies.dart';
import 'package:finmind/core/di/auth_session_binder.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/backend_connection_checker.dart';
import 'package:finmind/presentation/choses_mode/pages/root_gate.dart';
import 'package:finmind/presentation/choses_mode/pages/ui_preview_page.dart';
import 'package:finmind/presentation/choses_mode/pages/pola_konsumsi_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeIndonesianFormatting();
  _runDebugHealthCheck();
  runApp(const MyApp());
}

/// Menguji koneksi ke backend saat pengembangan tanpa menahan startup.
///
/// Sengaja **tidak** di-`await` dan seluruh kegagalannya ditelan: aplikasi
/// harus tetap terbuka meskipun backend belum berjalan. Hasilnya hanya
/// dicetak ke log debug sehingga mudah dibaca di konsol VS Code.
void _runDebugHealthCheck() {
  if (!kDebugMode) return;
  unawaited(
    BackendConnectionChecker()
        .check()
        .then((result) => debugPrint('[health] ${result.summary}'))
        .catchError((Object error) {
          debugPrint('[health] pemeriksaan koneksi dilewati: $error');
          return const ConnectionCheckResult(isConnected: false, baseUrl: '-');
        }),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  /// Penghubung `ApiClient.onUnauthorized` → `AuthCubit`.
  ///
  /// Dibuat lebih dulu daripada [ApiClient] karena callback tersebut bersifat
  /// `final`; `AppDependencies` akan mendaftarkan `AuthCubit`-nya ke sini
  /// setelah cubit dibuat. Pola ini memutus dependensi melingkar tanpa
  /// menulis ulang `ApiClient`.
  final AuthSessionBinder _authSessionBinder = AuthSessionBinder();

  /// Satu instance klien HTTP untuk seluruh aplikasi.
  late final ApiClient _apiClient = ApiClient(
    onUnauthorized: _authSessionBinder.notifySessionExpired,
  );

  @override
  Widget build(BuildContext context) {
    return AppDependencies(
      apiClient: _apiClient,
      authSessionBinder: _authSessionBinder,
      child: MaterialApp(
        title: 'FinMind',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        // `RootGate` memilih splash/login/dashboard berdasarkan sesi dan
        // peran pengguna, sehingga tidak ada lagi `home: SplashPage()`.
        home: const RootGate(),
        routes: {
          '/ui-preview': (context) => const UiPreviewPage(),
          '/pola-konsumsi': (context) => const PolaKonsumsiPage(),
        },
      ),
    );
  }
}
