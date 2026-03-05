import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
      home: const PlaceholderScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: const Center(
        child: Text(
          'Harbor — Phase 1 Complete',
          style: TextStyle(color: AppColors.text, fontSize: 16),
        ),
      ),
    );
  }
}
