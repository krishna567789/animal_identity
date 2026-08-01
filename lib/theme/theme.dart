import 'package:flutter/material.dart';

class AppTheme {
  // Brand HSL-tailored colors
  static const Color primaryGreen = Color(0xFF1B5E20); // HSL 120, 55%, 24%
  static const Color accentGreen = Color(0xFF4CAF50);  // HSL 120, 39%, 49%
  static const Color soilClay = Color(0xFF8D6E63);     // Earthy clay tone
  static const Color darkBg = Color(0xFF0F172A);       // HSL 222, 47%, 11% - Deep Slate
  static const Color darkCard = Color(0xFF1E293B);     // HSL 215, 28%, 17% - Slate Card
  static const Color lightBg = Color(0xFFF8FAFC);      // Off-white slate
  static const Color lightCard = Colors.white;

  // Status colors
  static const Color healthyGreen = Color(0xFF10B981);  // Vibrant emerald
  static const Color warningOrange = Color(0xFFF59E0B);  // Warm amber
  static const Color dangerRed = Color(0xFFEF4444);      // Deep crimson

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: primaryGreen,
        secondary: accentGreen,
        tertiary: soilClay,
        surface: lightBg,
        error: dangerRed,
      ),
      scaffoldBackgroundColor: lightBg,
      cardTheme: CardTheme(
        color: lightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey.withOpacity(0.1), width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true, // centered for animal app
        titleTextStyle: TextStyle(
          color: Colors.black87,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        titleMedium: TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: accentGreen,
        secondary: primaryGreen,
        tertiary: soilClay,
        surface: darkBg,
        error: dangerRed,
      ),
      scaffoldBackgroundColor: darkBg,
      cardTheme: CardTheme(
        color: darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.white.withOpacity(0.05), width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 0.5),
        titleMedium: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
      ),
    );
  }
}
