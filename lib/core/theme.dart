import 'package:flutter/material.dart';

/// LOLNYOL colors — Burgundy · White · Black · Orange
class LC {
  LC._();
  static const burgundy = Color(0xFF800020);
  static const burgundyDark = Color(0xFF5A0016);
  static const burgundySoft = Color(0xFFF7E6EA);
  static const orange = Color(0xFFFF6A00);
  static const orangeSoft = Color(0xFFFFF0E5);
  static const black = Color(0xFF111111);
  static const white = Colors.white;
  static const bg = Color(0xFFF6F6F7);
  static const line = Color(0xFFECECEE);
  static const muted = Color(0xFF7A7A80);
  static const green = Color(0xFF1E9E55);
  static const red = Color(0xFFD32F2F);
  static const blue = Color(0xFF1E6FD9);
  static const amber = Color(0xFFE59400);

  static const burgundyGrad = LinearGradient(
    colors: [Color(0xFF9A0A2C), burgundy, burgundyDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class LTheme {
  LTheme._();

  static OutlineInputBorder _b(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w),
      );

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: LC.burgundy,
      primary: LC.burgundy,
      secondary: LC.orange,
      surface: Colors.white,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: LC.bg,
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: ZoomPageTransitionsBuilder(),
      }),
      splashFactory: InkRipple.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: LC.black,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: true,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(color: LC.black, fontSize: 18, fontWeight: FontWeight.w800),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: const TextStyle(color: LC.muted),
        labelStyle: const TextStyle(color: LC.muted),
        border: _b(LC.line),
        enabledBorder: _b(LC.line),
        focusedBorder: _b(LC.burgundy, 1.6),
        errorBorder: _b(LC.red),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: LC.burgundy,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: LC.burgundy,
          minimumSize: const Size(64, 52),
          side: const BorderSide(color: LC.burgundy),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: LC.burgundy),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: LC.burgundy,
        side: const BorderSide(color: LC.line),
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, color: LC.black),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      dividerTheme: const DividerThemeData(color: LC.line, space: 1, thickness: 1),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Colors.white : null),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? LC.orange : null),
      ),
    );
  }
}
