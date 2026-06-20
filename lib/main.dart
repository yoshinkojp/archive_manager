import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() {
  runApp(const ArchiveManagerApp());
}

class ArchiveManagerApp extends StatelessWidget {
  const ArchiveManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'アーカイブマネージャー',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
