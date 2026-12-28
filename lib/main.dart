import 'package:flutter/material.dart';

import 'package:vigo/StartScreen/startScreen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Vigo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1769C2)),
      ),
      // Opens the dashboard or the login screen.
      home: const StartScreen(),
    );
  }
}