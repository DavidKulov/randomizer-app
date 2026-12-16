import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const RandomizerApp());
}

class RandomizerApp extends StatelessWidget {
  const RandomizerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Генератор жребия',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B0F1E),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFFC837),
          secondary: Color(0xFF6C63FF),
          surface: Color(0xFF161C33),
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
