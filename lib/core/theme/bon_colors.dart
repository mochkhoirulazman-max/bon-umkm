import 'package:flutter/material.dart';

class BonColors {
  BonColors._();

  // Fresh Mint & Daylight Clean (Light Theme)
  static const Color canvasLight = Color(0xFFF6F9F8);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFE2ECE8);
  static const Color textPrimaryLight = Color(0xFF0F172A);
  static const Color textSecondaryLight = Color(0xFF64748B);

  // Midnight Emerald (Dark Theme)
  static const Color canvasDark = Color(0xFF0B111E);
  static const Color cardDark = Color(0xFF131C2E);
  static Color get borderDark => Colors.white.withValues(alpha: 0.08);
  static const Color textPrimaryDark = Color(0xFFF1F5F9);
  static const Color textSecondaryDark = Color(0xFF94A3B8);

  // Brand & Semantic Colors
  static const Color emeraldStart = Color(0xFF059669);
  static const Color emeraldEnd = Color(0xFF10B981);

  static const Color income = Color(0xFF10B981);
  static const Color expense = Color(0xFFF43F5E);
  static const Color receivable = Color(0xFFF59E0B);
  static const Color payable = Color(0xFF6366F1);
  static const Color bankQris = Color(0xFF0EA5E9);
  static const Color prive = Color(0xFF8B5CF6);
  static const Color modal = Color(0xFF0D9488);

  static const Color proCrownStart = Color(0xFFF59E0B);
  static const Color proCrownEnd = Color(0xFFD97706);

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[emeraldStart, emeraldEnd],
  );

  static const LinearGradient crownGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[proCrownStart, proCrownEnd],
  );

  static Color canvasOf(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? canvasDark
        : canvasLight;
  }

  static Color cardOf(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? cardDark
        : cardLight;
  }

  static Color borderOf(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? borderDark
        : borderLight;
  }

  static Color textPrimaryOf(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? textPrimaryDark
        : textPrimaryLight;
  }

  static Color textSecondaryOf(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? textSecondaryDark
        : textSecondaryLight;
  }

  static Color parseHex(String hex, {Color fallback = income}) {
    final cleaned = hex.replaceFirst('#', '').trim();
    if (cleaned.length == 6) {
      final parsed = int.tryParse('FF$cleaned', radix: 16);
      if (parsed != null) return Color(parsed);
    } else if (cleaned.length == 8) {
      final parsed = int.tryParse(cleaned, radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return fallback;
  }
}
