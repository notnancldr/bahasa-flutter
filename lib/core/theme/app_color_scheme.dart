import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Builds Material 3 ColorSchemes from AppColors.
abstract class AppColorScheme {
  static ColorScheme get light => ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    onPrimary: AppColors.darkOnPrimary,
    secondary: AppColors.secondary,
    onSecondary: AppColors.darkOnPrimary,
    secondaryContainer: AppColors.lightAmberContainer,
    onSecondaryContainer: AppColors.lightOnAmberContainer,
    tertiary: AppColors.tertiary,
    onTertiary: AppColors.darkOnPrimary,
    tertiaryContainer: AppColors.lightGreenContainer,
    onTertiaryContainer: AppColors.lightOnGreenContainer,

    primaryContainer: AppColors.primaryBackground,
    onPrimaryContainer: AppColors.onPrimaryBackground,

    error: AppColors.error,
    onError: AppColors.darkOnPrimary,
    surface: AppColors.lightSurface,
    surfaceContainerLow: AppColors.lightSurface,
    surfaceContainer: AppColors.lightBackground,
    surfaceContainerHigh: AppColors.lightSurface,
    surfaceContainerHighest: AppColors.lightSurface,
    onSurface: AppColors.lightOnSurface,
    outline: AppColors.lightOutline,
    outlineVariant: AppColors.lightOutline,

    brightness: Brightness.light,
  );

  static ColorScheme get dark => ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    onPrimary: AppColors.darkOnPrimary,
    secondary: AppColors.secondary,
    onSecondary: AppColors.darkOnPrimary,
    secondaryContainer: AppColors.darkAmberContainer,
    onSecondaryContainer: AppColors.darkOnAmberContainer,
    tertiary: AppColors.tertiary,
    onTertiary: AppColors.darkOnPrimary,
    tertiaryContainer: AppColors.darkGreenContainer,
    onTertiaryContainer: AppColors.tertiary,
    onError: AppColors.darkOnPrimary,

    primaryContainer: AppColors.darkPrimaryContainer,
    onPrimaryContainer: AppColors.darkOnSurface,

    error: AppColors.error,
    surface: AppColors.darkBackground,
    onSurface: AppColors.darkOnSurface,
    onSurfaceVariant: AppColors.darkOnSurfaceMuted,
    surfaceDim: AppColors.darkBackground,
    surfaceBright: AppColors.darkSurfaceElevated,
    surfaceContainerLowest: AppColors.darkBackground,
    surfaceContainerLow: AppColors.darkSurface,
    surfaceContainer: AppColors.darkSurface,
    surfaceContainerHigh: AppColors.darkSurfaceElevated,
    surfaceContainerHighest: AppColors.darkSurfaceElevated,
    outline: AppColors.darkOutline,
    outlineVariant: AppColors.darkOutline,

    brightness: Brightness.dark,
  );
}
