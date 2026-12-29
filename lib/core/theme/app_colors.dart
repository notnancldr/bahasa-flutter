import 'package:flutter/material.dart';

/// Raw brand/base colors — the single source of truth for hex values.
/// Nothing else in the app should hardcode a Color(0x...) value.
abstract class AppColors {
  // Brand
  static const primary = Color(0xFF38C9B5);
  static const secondary = Color(0xFFFF9F43);
  static const tertiary = Color(0xFF76E69C);
  static const tealEdge = Color(0xFF208E80);
  static const cardBorder = Color(0xFF243648);
  static const stackBorder = Color(0xFF2A4054);

  static const primaryDark = Color(0xFF208E80);
  static const darkPrimaryDark = Color(0xFF208E80);

  static const primaryBackground = Color(0xFFA9D6E5);
  static const onPrimaryBackground = Color(0xFF2F3A3F);

  static const mainText = Color(0xFF2F3A3F);
  static const secodaryText = Color(0xFF7D8A8F);

  static const streakLight = Color(0xFFFFB86B);
  static const streakDark = Color(0xFFFF9F43);
  static const streakShadow = Color(0xFFAF855A);

  // Progress rings and calendar highlights
  static const accuracyMint = primary;
  static const accuracyBlue = primary;
  static const accuracyIndigo = tealEdge;
  static const accuracyTeal = Color(0xFF146D63);

  static const darkAmberContainer = Color(0xFF392A1D);
  static const darkOnAmberContainer = Color(0xFFFFD0A0);
  static const darkGreenContainer = Color(0xFF1B392C);
  static const lightAmberContainer = Color(0xFFFFE4C8);
  static const lightOnAmberContainer = Color(0xFF56320E);
  static const lightGreenContainer = Color(0xFFDAF6E1);
  static const lightOnGreenContainer = Color(0xFF154629);

  // Semantic
  static const success = Color(0xFF76E69C);
  static const warning = Color(0xFFFFD59E);
  static const error = Color(0xFFF4A6A6);
  static const info = Color(0xFFA8D8EA);

  // Neutrals — light theme
  static const lightBackground = Color(0xFFFAFAF8);
  static const lightSurface = Color(0xFFF4F4F2);
  static const lightOnSurface = Color(0xFF2F3A3F);
  static const lightOutline = Color(0x66CCCCCC);

  // Neutrals — dark theme (same blue-gray hue as mainText, hue ~200°)
  static const darkBackground = Color(0xFF0B1520);
  static const darkSurface = Color(0xFF142230);
  static const darkSurfaceElevated = Color(0xFF162636);
  static const darkOnSurface = Color(0xFFF4FAFF);
  static const darkOnSurfaceMuted = Color(0xFFB5CAD8);
  static const darkOutline = cardBorder;

  // Dark theme brand accents
  // Pastels already have strong contrast on dark, so primary/secondary/
  // tertiary can be used as-is. Only containers need a deeper tone.
  static const darkPrimaryContainer = Color(0xFF183E40);
  static const darkOnPrimary = Color(0xFF082521);
}
