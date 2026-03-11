import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:harbor/screens/main_screen.dart';
import 'package:harbor/theme/app_theme.dart';

void main() {
  runApp(const ProviderScope(child: HarborApp()));
}

class HarborApp extends StatelessWidget {
  const HarborApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Harbor',
      theme: buildTheme(),
      home: const MainScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
