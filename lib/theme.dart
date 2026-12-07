import 'package:flutter/material.dart';

abstract final class DemoColors {
  static const blue = Color(0xFF175CD3);
  static const text = Color(0xFF172B4D);
  static const muted = Color(0xFF667085);
  static const background = Color(0xFFF5F8FC);
  static const border = Color(0xFFD0D5DD);
  static const ticketBlue = Color(0xFF4098F7);
  static const ticketOrange = Color(0xFFFF8A1F);
  static const ticketGreen = Color(0xFF24B47E);
  static const ticketSurface = Color(0xFFF3F5F7);
  static const performanceNavy = Color(0xFF102A56);
  static const performanceBlueSoft = Color(0xFFEAF2FF);
  static const performanceGreen = Color(0xFF067647);
  static const performanceGreenSoft = Color(0xFFECFDF3);
}

ThemeData buildDemoTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: DemoColors.blue,
        brightness: Brightness.light,
      ).copyWith(
        primary: DemoColors.blue,
        surface: Colors.white,
        onSurface: DemoColors.text,
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: DemoColors.background,
    fontFamily: 'sans',
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: DemoColors.blue,
      selectionColor: Color(0x553B82F6),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      hintStyle: const TextStyle(color: DemoColors.muted, fontSize: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: DemoColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: DemoColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: DemoColors.blue, width: 1.5),
      ),
    ),
  );
}
