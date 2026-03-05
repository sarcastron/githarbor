import 'package:flutter/material.dart';

class AppColors {
  static const bg = Color(0xFF0D1117);
  static const surface = Color(0xFF161B22);
  static const surface2 = Color(0xFF1C2128);
  static const surface3 = Color(0xFF21262D);

  static const border = Color(0xFF30363D);
  static const borderSubtle = Color(0xFF21262D);

  static const text = Color(0xFFE6EDF3);
  static const textMuted = Color(0xFF7D8590);
  static const textSubtle = Color(0xFF484F58);

  static const green = Color(0xFF3FB950);
  static const greenBg = Color(0x1F3FB950);
  static const red = Color(0xFFF85149);
  static const redBg = Color(0x1FF85149);
  static const amber = Color(0xFFD29922);
  static const amberBg = Color(0x1FD29922);
  static const gray = Color(0xFF7D8590);
  static const grayBg = Color(0x1F7D8590);
  static const purple = Color(0xFFBC8CFF);
  static const purpleBg = Color(0x1FBC8CFF);
  static const accentBlue = Color(0xFF1F6FEB);
  static const accentGreen = Color(0xFF238636);
}

class AppTextStyles {
  static const mono = TextStyle(fontFamily: 'JetBrainsMono');

  static const sectionLabel = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.8,
    color: AppColors.textSubtle,
  );

  static const prRepo = TextStyle(
    fontSize: 11,
    color: AppColors.textSubtle,
    fontFamily: 'JetBrainsMono',
  );

  static const prTitle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.text,
    height: 1.4,
  );

  static const prMeta = TextStyle(fontSize: 11, color: AppColors.textSubtle);

  static const badgeText = TextStyle(fontSize: 11, fontWeight: FontWeight.w600);

  static const timestamp = TextStyle(
    fontSize: 11,
    color: AppColors.textSubtle,
    fontFamily: 'JetBrainsMono',
  );
}

ThemeData buildTheme() => ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: AppColors.bg,
  colorScheme: const ColorScheme.dark(
    surface: AppColors.surface,
    primary: AppColors.accentBlue,
    secondary: AppColors.accentGreen,
  ),
  dividerColor: AppColors.border,
  cardTheme: CardThemeData(
    color: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
      side: const BorderSide(color: AppColors.border),
    ),
    elevation: 0,
    margin: EdgeInsets.zero,
  ),
  scrollbarTheme: ScrollbarThemeData(
    thickness: WidgetStateProperty.all(4),
    radius: const Radius.circular(2),
    thumbColor: WidgetStateProperty.all(AppColors.border),
  ),
);
