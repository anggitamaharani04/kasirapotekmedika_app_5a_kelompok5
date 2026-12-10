import 'package:flutter/material.dart';

import 'pages/splash_screen_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KasirApotekApp());
}

class KasirApotekApp extends StatelessWidget {
  const KasirApotekApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kasir Apotek',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E3A8A)),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color.fromARGB(255, 243, 7, 156),
          foregroundColor: Colors.white,
          centerTitle: false,
        ),
      ),
      home: const SplashScreenPage(),
    );
  }
}
