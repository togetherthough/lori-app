import 'package:flutter/material.dart';
import 'package:lori/app/presentation/core/theme/app_colors.dart';

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      primaryColor: AppColors.primary,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        error: AppColors.emergency,
        surface: AppColors.buttonBackground,
        onSurface: AppColors.mainText,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.mainText,
        elevation: 0,
        centerTitle: true,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: AppColors.mainText),
        displayMedium: TextStyle(color: AppColors.mainText),
        displaySmall: TextStyle(color: AppColors.mainText),
        headlineLarge: TextStyle(color: AppColors.mainText),
        headlineMedium: TextStyle(color: AppColors.mainText),
        headlineSmall: TextStyle(color: AppColors.mainText),
        titleLarge: TextStyle(color: AppColors.mainText),
        titleMedium: TextStyle(color: AppColors.mainText),
        titleSmall: TextStyle(color: AppColors.mainText),
        bodyLarge: TextStyle(color: AppColors.mainText),
        bodyMedium: TextStyle(color: AppColors.mainText),
        bodySmall: TextStyle(color: AppColors.secondaryText),
        labelLarge: TextStyle(color: AppColors.mainText),
        labelMedium: TextStyle(color: AppColors.mainText),
        labelSmall: TextStyle(color: AppColors.secondaryText),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.buttonBackground,
          foregroundColor: AppColors.mainText,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.buttonBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: const TextStyle(color: AppColors.secondaryText),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.cardBackground,
        headerBackgroundColor: AppColors.background,
        headerForegroundColor: AppColors.mainText,
        dayStyle: const TextStyle(color: AppColors.mainText),
        weekdayStyle: const TextStyle(color: AppColors.secondaryText),
        yearStyle: const TextStyle(color: AppColors.mainText),
        todayForegroundColor: MaterialStateProperty.all(AppColors.mainText),
        todayBorder: const BorderSide(color: AppColors.primary),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: AppColors.cardBackground,
        hourMinuteTextColor: AppColors.mainText,
        hourMinuteColor: AppColors.buttonBackground,
        dialHandColor: AppColors.primary,
        dialBackgroundColor: AppColors.buttonBackground,
        dayPeriodTextColor: AppColors.mainText,
        dayPeriodColor: AppColors.buttonBackground,
        helpTextStyle: const TextStyle(color: AppColors.mainText),
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: AppColors.background,
      ),
    );
  }
}
