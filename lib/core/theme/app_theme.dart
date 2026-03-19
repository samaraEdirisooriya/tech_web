import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get light {
    return ThemeData(
      colorScheme: ColorScheme.light(
        primary: AppColors.primary,
        surface: AppColors.surface,
        error: AppColors.error,
      ),
      scaffoldBackgroundColor: AppColors.background,
      textTheme: GoogleFonts.notoSansKrTextTheme().copyWith(
        displayLarge: GoogleFonts.notoSansKr(
          fontSize: 56, fontWeight: FontWeight.w900, color: AppColors.textMain,
        ),
        displayMedium: GoogleFonts.notoSansKr(
          fontSize: 40, fontWeight: FontWeight.w900, color: AppColors.textMain,
        ),
        headlineMedium: GoogleFonts.notoSansKr(
          fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textMain,
        ),
        titleLarge: GoogleFonts.notoSansKr(
          fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textMain,
        ),
        titleMedium: GoogleFonts.notoSansKr(
          fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textMain,
        ),
        bodyLarge: GoogleFonts.notoSansKr(
          fontSize: 16, fontWeight: FontWeight.w400, color: AppColors.textMain,
        ),
        bodyMedium: GoogleFonts.notoSansKr(
          fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.textSub,
        ),
        labelLarge: GoogleFonts.notoSansKr(
          fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textMain,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceGray,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.borderFocus, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: GoogleFonts.notoSansKr(
          fontSize: 15, color: AppColors.textSub,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textOnPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: GoogleFonts.notoSansKr(
            fontSize: 16, fontWeight: FontWeight.w700,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 0,
      ),
      useMaterial3: true,
    );
  }
}
