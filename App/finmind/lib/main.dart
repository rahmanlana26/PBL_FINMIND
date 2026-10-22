import 'package:flutter/material.dart';
import 'package:finmind/presentation/choses_mode/splash/pages/splash.dart'; 

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FinMind',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: const Color(0xFFF0F3FA),
      ),
      home: const SplashPage(),
    );
  }
}