import 'package:flutter/material.dart';

class ForgeTheme {
  static const Color bg = Color(0xFF0A0A0E);
  static const Color surface = Color(0xFF101018);
  static const Color surfaceAlt = Color(0xFF14141F);
  static const Color card = Color(0xFF161622);
  static const Color border = Color(0xFF262636);
  static const Color crimson = Color(0xFFFF1A2E);
  static const Color crimsonSoft = Color(0xFFE51930);
  static const Color textPrimary = Color(0xFFF3F4F8);
  static const Color textSecondary = Color(0xFF9EA3B8);
  static const Color textMuted = Color(0xFF6B7086);
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF38BDF8);

  // Syntax colors
  static const Color synKeyword = Color(0xFFFF4D6D);
  static const Color synString = Color(0xFF86EFAC);
  static const Color synNumber = Color(0xFFFBBF24);
  static const Color synComment = Color(0xFF64748B);
  static const Color synTag = Color(0xFF60A5FA);
  static const Color synAttr = Color(0xFFC084FC);
  static const Color synFunc = Color(0xFF38BDF8);

  static ThemeData buildTheme() {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      canvasColor: surface,
      colorScheme: const ColorScheme.dark(
        primary: crimson,
        secondary: crimsonSoft,
        surface: surface,
        onPrimary: Colors.white,
        onSurface: textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        foregroundColor: textPrimary,
        elevation: 0,
      ),
      dividerColor: border,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceAlt,
        contentTextStyle: const TextStyle(color: textPrimary, fontSize: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: crimson.withValues(alpha: 0.4)),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: border),
        ),
      ),
      useMaterial3: true,
    );
  }
}
