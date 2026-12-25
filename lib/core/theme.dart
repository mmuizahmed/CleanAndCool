import 'package:flutter/material.dart';

class AppColors {
  AppColors._();
  static const ink = Color(0xff061410);
  static const teal = Color(0xff006e37);
  static const mint = Color(0xffdef9eb);
  static const saffron = Color(0xffdaff00);
  static const paper = Color(0xfffbfdfc);
  static const alert = Color(0xffaa301e);
  static const muted = Color(0xff5b606c);
  static const line = Color(0xffe5e7eb);
  static const blue = Color(0xff0068c8);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.ink).copyWith(
    primary: AppColors.ink,
    onPrimary: Colors.white,
    primaryContainer: AppColors.mint,
    onPrimaryContainer: AppColors.ink,
    secondary: AppColors.saffron,
    onSecondary: AppColors.ink,
    secondaryContainer: AppColors.saffron,
    onSecondaryContainer: AppColors.ink,
    surface: Colors.white,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    error: AppColors.alert,
    outlineVariant: AppColors.line,
    surfaceTint: Colors.transparent,
  );
  final base =
      ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: 'Outfit');
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.paper,
    textTheme: base.textTheme
        .copyWith(
          headlineSmall: const TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w900,
              fontSize: 28,
              height: 1.2,
              letterSpacing: -.9),
          titleLarge: const TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w800,
              fontSize: 18,
              height: 1.28,
              letterSpacing: -.3),
          titleMedium: const TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
              fontSize: 16,
              height: 1.32),
          bodyMedium:
              const TextStyle(color: AppColors.ink, fontSize: 14, height: 1.4),
          bodySmall: const TextStyle(
              color: AppColors.muted, fontSize: 13, height: 1.35),
          labelLarge: const TextStyle(
              color: AppColors.ink, fontSize: 14, fontWeight: FontWeight.w700),
        )
        .apply(fontFamily: 'Outfit'),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.paper,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      constraints: BoxConstraints(maxWidth: 520),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.saffron,
      elevation: 0,
      height: 74,
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          size: 26,
          color: states.contains(WidgetState.selected)
              ? AppColors.ink
              : AppColors.muted)),
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? AppColors.ink
              : AppColors.muted)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        foregroundColor: AppColors.ink,
        backgroundColor: AppColors.saffron,
        minimumSize: const Size(48, 52),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
            fontFamily: 'Outfit', fontWeight: FontWeight.w900, fontSize: 18),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
      minimumSize: const Size(48, 48),
      side: const BorderSide(color: Color(0xffd6d9de)),
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
    )),
    textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48))),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xffcdd2da))),
    ),
  );
}
