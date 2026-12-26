import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const Color obsidian = Color(0xFF111827);
  static const Color alabaster = Color(0xFFF8F9FA);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color richGold = Color(0xFFD97706);
  static const Color warmGold = Color(0xFFF59E0B);
  static const Color softGold = Color(0xFFFEF3C7);
  static const Color borderGray = Color(0xFFE5E7EB);
  static const Color mutedSlate = Color(0xFF6B7280);
  static const Color leafGreen = Color(0xFF16A34A);
  static const Color softGreen = Color(0xFFDCFCE7);
}

class AppTheme {
  static ThemeData get lightTheme {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.alabaster,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.obsidian,
        primary: AppColors.obsidian,
        secondary: AppColors.richGold,
        surface: AppColors.pureWhite,
      ),
      textTheme: base.textTheme.apply(
        fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
        bodyColor: AppColors.obsidian,
        displayColor: AppColors.obsidian,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.alabaster,
        foregroundColor: AppColors.obsidian,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.pureWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderGray, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.obsidian,
          foregroundColor: AppColors.pureWhite,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.pureWhite,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderGray),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderGray),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.obsidian, width: 1.5),
        ),
      ),
    );
  }
}
