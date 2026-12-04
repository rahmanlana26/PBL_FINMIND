import 'package:flutter/material.dart';
import 'package:finmind/core/configs/theme/app_theme.dart';
import 'package:finmind/core/utils/formatters.dart';
import 'package:finmind/presentation/choses_mode/pages/splash.dart';
import 'package:finmind/presentation/choses_mode/pages/ui_preview_page.dart';
import 'package:finmind/presentation/choses_mode/pages/pola_konsumsi_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeIndonesianFormatting();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FinMind',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashPage(),
      routes: {
        '/ui-preview': (context) => const UiPreviewPage(),
        '/pola-konsumsi': (context) => const PolaKonsumsiPage(),
      },
    );
  }
}
