import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/app_colors.dart';

class AppTheme {
  static ThemeData get dark {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.bg1,
      canvasColor: AppColors.bg1,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.orange,
        secondary: AppColors.blue,
        surface: AppColors.bg2,
        error: AppColors.red,
        onPrimary: Colors.white,
        onSurface: AppColors.t1,
      ),
      textTheme: base.textTheme
          .apply(
            bodyColor: AppColors.t1,
            displayColor: AppColors.t1,
          )
          .copyWith(
            displayLarge: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.t1,
              letterSpacing: 0.5,
            ),
            titleLarge: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.t1,
            ),
            titleMedium: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.t1,
            ),
            bodyLarge: const TextStyle(fontSize: 14, color: AppColors.t1),
            bodyMedium: const TextStyle(fontSize: 13, color: AppColors.t1),
            labelSmall: const TextStyle(
              fontSize: 11,
              color: AppColors.t3,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bg1,
        foregroundColor: AppColors.t1,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.t1,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.bg2,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: AppColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bg3,
        labelStyle: const TextStyle(color: AppColors.t2),
        floatingLabelStyle: const TextStyle(color: AppColors.orange),
        hintStyle: const TextStyle(color: AppColors.t3),
        prefixIconColor: AppColors.t3,
        suffixIconColor: AppColors.t3,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.orange, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.red),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.orange,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.t1,
          side: const BorderSide(color: AppColors.border),
          backgroundColor: AppColors.bg3,
          minimumSize: const Size.fromHeight(44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.blue),
      ),
      dividerColor: AppColors.border,
      iconTheme: const IconThemeData(color: AppColors.t2),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: AppColors.orange),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? AppColors.green.withValues(alpha: 0.4)
                : AppColors.bg4),
        trackOutlineColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? AppColors.green
                : AppColors.border),
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? AppColors.green : Colors.white),
      ),
    );
  }
}
