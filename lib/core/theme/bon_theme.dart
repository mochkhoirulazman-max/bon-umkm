import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'bon_colors.dart';

class BonAppearanceExtension extends ThemeExtension<BonAppearanceExtension> {
  const BonAppearanceExtension({this.cardOpacity = 1.0});

  final double cardOpacity;

  @override
  BonAppearanceExtension copyWith({double? cardOpacity}) {
    return BonAppearanceExtension(
      cardOpacity: cardOpacity ?? this.cardOpacity,
    );
  }

  @override
  BonAppearanceExtension lerp(
    covariant ThemeExtension<BonAppearanceExtension>? other,
    double t,
  ) {
    if (other is! BonAppearanceExtension) return this;
    return BonAppearanceExtension(
      cardOpacity: (cardOpacity + (other.cardOpacity - cardOpacity) * t)
          .clamp(0.75, 1.0),
    );
  }
}

class BonTheme {
  BonTheme._();

  static TextStyle moneyStyle(TextStyle base) {
    return base.copyWith(
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
  }

  static ThemeData light({double cardOpacity = 1.0}) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: BonColors.emeraldStart,
        brightness: Brightness.light,
        primary: BonColors.emeraldStart,
        secondary: BonColors.emeraldEnd,
        surface: BonColors.cardLight,
        error: BonColors.expense,
      ),
      scaffoldBackgroundColor: BonColors.canvasLight,
    );

    final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
      bodyColor: BonColors.textPrimaryLight,
      displayColor: BonColors.textPrimaryLight,
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: BonColors.canvasLight,
        foregroundColor: BonColors.textPrimaryLight,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: BonColors.textPrimaryLight,
        ),
      ),
      cardTheme: CardThemeData(
        color: BonColors.cardLight,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: BonColors.borderLight),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: BonColors.cardLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: BonColors.cardLight,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BonColors.canvasLight,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: BonColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: BonColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: BonColors.emeraldStart,
            width: 1.5,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: BonColors.emeraldStart,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      dividerColor: BonColors.borderLight,
      extensions: <ThemeExtension<dynamic>>[
        BonAppearanceExtension(cardOpacity: cardOpacity),
      ],
    );
  }

  static ThemeData dark({double cardOpacity = 1.0}) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: BonColors.emeraldEnd,
        brightness: Brightness.dark,
        primary: BonColors.emeraldEnd,
        secondary: BonColors.emeraldStart,
        surface: BonColors.cardDark,
        error: BonColors.expense,
      ),
      scaffoldBackgroundColor: BonColors.canvasDark,
    );

    final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
      bodyColor: BonColors.textPrimaryDark,
      displayColor: BonColors.textPrimaryDark,
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: BonColors.canvasDark,
        foregroundColor: BonColors.textPrimaryDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: BonColors.textPrimaryDark,
        ),
      ),
      cardTheme: CardThemeData(
        color: BonColors.cardDark,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: BonColors.borderDark),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: BonColors.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: BonColors.cardDark,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BonColors.canvasDark,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: BonColors.borderDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: BonColors.borderDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: BonColors.emeraldEnd,
            width: 1.5,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: BonColors.emeraldEnd,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      dividerColor: BonColors.borderDark,
      extensions: <ThemeExtension<dynamic>>[
        BonAppearanceExtension(cardOpacity: cardOpacity),
      ],
    );
  }
}
