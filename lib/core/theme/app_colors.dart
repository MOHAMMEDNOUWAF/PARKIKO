import 'package:flutter/material.dart';

/// Core Parkiko Brand Color Schema & Logo Gradients
/// Derived directly from the Parkiko P-key emblem palette.
class AppColors {
  AppColors._();

  // ─── Brand Solid Colors (Logo Palette) ─────────────────────────────────────
  static const Color emeraldLight = Color(0xFF2EB87B); // rgb(46, 184, 123)
  static const Color emeraldMid = Color(0xFF19875A);   // rgb(25, 135, 90)
  static const Color emeraldBase = Color(0xFF167A53);  // rgb(22, 122, 83)
  static const Color emeraldDeep = Color(0xFF0D573B);  // rgb(13, 87, 59)
  static const Color forestDark = Color(0xFF083B28);   // rgb(8, 59, 40)
  static const Color forestDeeper = Color(0xFF073322); // rgb(7, 51, 34)
  static const Color bladeShadowSolid = Color(0xFF062B1D);
  static const Color bladeShadow = Color(0x59062B1D);  // rgba(6, 43, 29, 0.35)
  static const Color nightGreen = Color(0xFF052418);   // rgb(5, 36, 24)
  static const Color ivoryTop = Color(0xFFFFFFFF);     // rgb(255, 255, 255)
  static const Color ivoryBottom = Color(0xFFE6ECE8);  // rgb(230, 236, 232)

  // ─── Logo Gradients ────────────────────────────────────────────────────────
  /// Bevel Highlight (pk-bevel): #2EB87B → #19875A → #0D573B
  static const LinearGradient pkBevelGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [emeraldLight, emeraldMid, emeraldDeep],
    stops: [0.0, 0.55, 1.0],
  );

  /// Key Base (pk-base): #167A53 → #0D573B → #073322
  static const LinearGradient pkBaseGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [emeraldBase, emeraldDeep, forestDeeper],
    stops: [0.0, 0.48, 1.0],
  );

  /// Inner Counter (pk-counter): #083B28 → #052418
  static const LinearGradient pkCounterGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [forestDark, nightGreen],
  );

  /// Car & Groove (pk-ivory): #FFFFFF → #E6ECE8
  static const LinearGradient pkIvoryGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [ivoryTop, ivoryBottom],
  );

  // ─── Canvas & Surfaces (Ivory / Soft Emerald Light Theme) ──────────────────
  static const Color background = Color(0xFFF4F8F5);
  static const Color surface = Color(0xFFF4F8F5);
  static const Color surfaceDim = Color(0xFFC8D3CC);
  static const Color surfaceBright = ivoryTop;
  static const Color surfaceContainerLowest = ivoryTop;
  static const Color surfaceContainerLow = Color(0xFFF0F4F1);
  static const Color surfaceContainer = ivoryBottom;
  static const Color surfaceContainerHigh = Color(0xFFDCE4DF);
  static const Color surfaceContainerHighest = Color(0xFFD2DCD6);
  static const Color surfaceVariant = ivoryBottom;

  // ─── Structural Tiers ──────────────────────────────────────────────────────
  static const Color groundZero = Color(0xFFF0F4F1);
  static const Color cardModule = ivoryTop;
  static const Color elevatedControl = ivoryBottom;
  static const Color hudOverlay = ivoryTop;

  // ─── Borders & Delimiters ──────────────────────────────────────────────────
  static const Color outline = Color(0xFF5D7066);
  static const Color outlineVariant = Color(0xFFBDCAC3);
  static const Color borderSubtle = Color(0xFFBDCAC3);
  static const Color borderFocused = emeraldDeep;

  // ─── Primary (Emerald Deep / Emerald Base) ─────────────────────────────────
  static const Color primary = emeraldDeep;
  static const Color onPrimary = ivoryTop;
  static const Color primaryContainer = emeraldBase;
  static const Color onPrimaryContainer = ivoryTop;
  static const Color primaryFixed = Color(0xFFB7EDD5);
  static const Color primaryFixedDim = emeraldLight;
  static const Color onPrimaryFixed = nightGreen;
  static const Color onPrimaryFixedVariant = emeraldDeep;

  // ─── Secondary (Emerald Mid / Soft Emerald Container) ──────────────────────
  static const Color secondary = emeraldMid;
  static const Color onSecondary = ivoryTop;
  static const Color secondaryContainer = Color(0xFFD2F2E3);
  static const Color onSecondaryContainer = forestDark;
  static const Color secondaryFixed = Color(0xFFC5EEDB);
  static const Color secondaryFixedDim = emeraldLight;

  // ─── Tertiary (Forest Dark / Forest Deeper) ────────────────────────────────
  static const Color tertiary = forestDark;
  static const Color onTertiary = ivoryTop;
  static const Color tertiaryContainer = forestDeeper;
  static const Color onTertiaryContainer = emeraldLight;

  // ─── Errors & High Alerts ──────────────────────────────────────────────────
  static const Color error = Color(0xFFBA1A1A);
  static const Color onError = ivoryTop;
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);

  // ─── Operational Status Matrix ─────────────────────────────────────────────
  static const Color statusAvailable = emeraldMid;     // #19875A Available / Active
  static const Color statusOccupied = Color(0xFFBA1A1A); // Deep Red / Occupied
  static const Color statusQueue = Color(0xFFD97706);  // Amber / Queue
  static const Color statusOffline = Color(0xFF5D7066); // Muted Forest Slate
  static const Color statusWhatsApp = emeraldLight;    // #2EB87B Emerald Light

  // ─── Text & Foregrounds ────────────────────────────────────────────────────
  static const Color onSurface = nightGreen;
  static const Color onSurfaceVariant = forestDark;
  static const Color onBackground = nightGreen;
  static const Color textHighLuminance = nightGreen;
  static const Color textMuted = Color(0xFF5D7066);

  // ─── Inverse Surfaces ──────────────────────────────────────────────────────
  static const Color inverseSurface = forestDeeper;
  static const Color inverseOnSurface = ivoryBottom;
  static const Color inversePrimary = emeraldLight;
}
