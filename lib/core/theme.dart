import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const ink = Color(0xFF102F32);
  static const teal = Color(0xFF006B54);
  static const mint = Color(0xFFE0F5EA);
  static const saffron = Color(0xFFFFBD48);
  static const paper = Color(0xFFF6F8F5);
  static const alert = Color(0xFFA33720);
  static const muted = Color(0xFF536963);
  static const line = Color(0xFFDDE6E1);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.teal).copyWith(
    primary: AppColors.teal,
    onPrimary: Colors.white,
    primaryContainer: AppColors.mint,
    onPrimaryContainer: AppColors.ink,
    secondary: AppColors.saffron,
    onSecondary: AppColors.ink,
    secondaryContainer: AppColors.mint,
    onSecondaryContainer: AppColors.teal,
    surface: Colors.white,
    onSurface: AppColors.ink,
    error: AppColors.alert,
    outlineVariant: AppColors.line,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.paper,
      foregroundColor: AppColors.ink,
      elevation: 0,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.mint,
      elevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
