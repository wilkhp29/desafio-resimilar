import 'package:flutter/material.dart';

import 'app_tokens.g.dart';

abstract final class AppTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.colorSurfaceRaised,
    colorScheme: const ColorScheme.light(
      primary: AppColors.colorBrandDefault,
      onPrimary: AppColors.colorContentOnBrand,
      secondary: AppColors.colorContentDefault,
      surface: AppColors.colorSurfaceRaised,
      onSurface: AppColors.colorContentDefault,
      error: AppColors.colorErrorDefault,
      onError: AppColors.colorContentInverse,
    ),
    textTheme: TextTheme(
      headlineLarge: AppType.styles['text-title-lg'],
      headlineMedium: AppType.styles['text-title-md'],
      titleLarge: AppType.styles['text-title-md'],
      titleMedium: AppType.styles['text-title-sm'],
      bodyLarge: AppType.styles['text-body'],
      bodyMedium: AppType.styles['text-body-sm'],
      bodySmall: AppType.styles['text-caption'],
      labelLarge: AppType.styles['text-body-strong'],
      labelMedium: AppType.styles['text-label'],
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.radiusControl),
          ),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.radiusControl),
          ),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.radiusControl),
          ),
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.colorSurfaceRaised,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.colorBorderSubtle),
        borderRadius: BorderRadius.circular(AppRadius.radiusCard),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpace.spaceMd,
        vertical: AppSpace.spaceSm,
      ),
      filled: true,
      fillColor: AppColors.colorSurfaceField,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.radiusControl),
        borderSide: const BorderSide(
          color: AppColors.colorBorderField,
          width: AppBorder.borderHairline,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.radiusControl),
        borderSide: const BorderSide(
          color: AppColors.colorBorderField,
          width: AppBorder.borderHairline,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.radiusControl),
        borderSide: BorderSide(
          color: AppColors.colorBorderStrong,
          width: AppBorder.borderEmphasis,
        ),
      ),
    ),
  );
}
