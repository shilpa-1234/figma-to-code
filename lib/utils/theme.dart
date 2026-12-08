import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ── Color System ──────────────────────────────────────────────────────────────
const kBg       = Color(0xFF080810);
const kSurface  = Color(0xFF10101C);
const kSurface2 = Color(0xFF181828);
const kBorder   = Color(0xFF1F1F35);
const kBorder2  = Color(0xFF2A2A45);

const kGold     = Color(0xFFD4AF37);
const kGoldDim  = Color(0xFFAA8C2A);
const kGoldGlow = Color(0xFFFFD86B);

const kFg       = Color(0xFFF1F1F8);
const kFgDim    = Color(0xFFB0B0C8);
const kMuted    = Color(0xFF6060A0);

const kSuccess  = Color(0xFF22C55E);
const kError    = Color(0xFFEF4444);
const kWarning  = Color(0xFFF59E0B);
const kInfo     = Color(0xFF6366F1);

// Gradient helpers
const kGoldGrad = LinearGradient(
  colors: [Color(0xFFD4AF37), Color(0xFFFFD86B), Color(0xFFD4AF37)],
  stops: [0, 0.5, 1],
);

ThemeData buildGuestTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: kBg,
    colorScheme: const ColorScheme.dark(
      surface: kSurface,
      primary: kGold,
      onPrimary: kBg,
      secondary: kInfo,
      error: kError,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: kFg,
      elevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    ),
    cardTheme: CardThemeData(
      color: kSurface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: kBorder),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kSurface2,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kGold, width: 1.5),
      ),
      labelStyle: const TextStyle(color: kMuted),
      hintStyle: const TextStyle(color: kMuted),
      floatingLabelStyle: const TextStyle(color: kGold, fontSize: 12),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: kGold,
        foregroundColor: kBg,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
            fontWeight: FontWeight.w700, fontSize: 15, letterSpacing: 0.3),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kFg,
        minimumSize: const Size(double.infinity, 52),
        side: const BorderSide(color: kBorder2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: kSurface,
      selectedItemColor: kGold,
      unselectedItemColor: kMuted,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
      selectedLabelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
      unselectedLabelStyle: TextStyle(fontSize: 10),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: kSurface2,
      selectedColor: kGold.withOpacity(0.15),
      side: const BorderSide(color: kBorder),
      labelStyle: const TextStyle(fontSize: 12, color: kFgDim),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    ),
    dividerTheme: const DividerThemeData(color: kBorder, space: 1),
    textTheme: const TextTheme(
      displaySmall: TextStyle(color: kFg, fontWeight: FontWeight.w700, fontSize: 28),
      headlineMedium: TextStyle(color: kFg, fontWeight: FontWeight.w700, fontSize: 22),
      headlineSmall: TextStyle(color: kFg, fontWeight: FontWeight.w600, fontSize: 18),
      titleLarge: TextStyle(color: kFg, fontWeight: FontWeight.w600, fontSize: 16),
      titleMedium: TextStyle(color: kFg, fontWeight: FontWeight.w500, fontSize: 14),
      bodyLarge: TextStyle(color: kFgDim, fontSize: 15),
      bodyMedium: TextStyle(color: kFgDim, fontSize: 13),
      bodySmall: TextStyle(color: kMuted, fontSize: 12),
      labelSmall: TextStyle(
          color: kMuted, fontSize: 10, letterSpacing: 1.0, fontWeight: FontWeight.w600),
    ),
  );
}
