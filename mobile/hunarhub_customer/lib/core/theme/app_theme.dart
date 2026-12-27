import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Deterministic color tokens matching `design_system.md`
/// (Urban Monochrome & Gold v1.0.0).
class AppColors {
  const AppColors._();

  // Core brand tokens
  static const Color primary = Color(0xFF111827);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryHover = Color(0xFF141C2D);
  static const Color secondary = Color(0xFF904D00);
  static const Color accent = Color(0xFFFBBF24);
  static const Color neutral = Color(0xFFF8F9FA);

  // Surface & canvas tokens
  static const Color surface = Color(0xFF1E293B);
  static const Color onSurface = Color(0xFFF8FAFC);
  static const Color onSurfaceVariant = Color(0xFF94A3B8);
  static const Color surfaceDim = Color(0xFF0F172A);
  static const Color surfaceContainer = Color(0xFF334155);
  static const Color background = Color(0xFF0F172A);

  // Typography tokens
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  // Borders & outlines
  static const Color border = Color(0xFF334155);
  static const Color outline = Color(0xFF334155);
  static const Color borderSubtle = Color(0xFF1E293B);

  // Semantic feedback tokens
  static const Color error = Color(0xFFEF4444);
  static const Color success = Color(0xFF10B981);
}

/// 8px baseline spacing tokens matching `design_system.md`.
class AppSpacing {
  const AppSpacing._();

  static const double unit = 8;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double screenMargin = 24;
}

/// Border radius tokens matching `design_system.md`.
class AppRadii {
  const AppRadii._();

  static const double sm = 2;
  static const double base = 4;
  static const double md = 6;
  static const double lg = 8;
  static const double xl = 12;
  static const double full = 9999;
}

/// Motion tokens matching `design_system.md`.
class AppMotion {
  const AppMotion._();

  static const Duration fast = Duration(milliseconds: 150);
  static const Curve fastCurve = Curves.easeOut;

  static const Duration standard = Duration(milliseconds: 250);
  static const Curve standardCurve = Curves.easeInOut;
}

class AppTheme {
  const AppTheme._();

  /// Builds the typography scale from `design_system.md`:
  /// - Display / Headline / Title: Plus Jakarta Sans
  /// - Body / Label / Caption: Inter
  static TextTheme _buildTextTheme({
    required Color primaryText,
    required Color secondaryText,
    required Color mutedText,
  }) {
    final displayFamily = GoogleFonts.plusJakartaSans().fontFamily;
    final bodyFamily = GoogleFonts.inter().fontFamily;

    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: displayFamily,
        fontSize: 48,
        fontWeight: FontWeight.w700,
        height: 1.2,
        color: primaryText,
      ),
      displayMedium: TextStyle(
        fontFamily: displayFamily,
        fontSize: 36,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: primaryText,
      ),
      headlineLarge: TextStyle(
        fontFamily: displayFamily,
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: primaryText,
      ),
      headlineMedium: TextStyle(
        fontFamily: displayFamily,
        fontSize: 28,
        fontWeight: FontWeight.w600,
        height: 1.25,
        color: primaryText,
      ),
      headlineSmall: TextStyle(
        fontFamily: displayFamily,
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: primaryText,
      ),
      titleLarge: TextStyle(
        fontFamily: displayFamily,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: primaryText,
      ),
      titleMedium: TextStyle(
        fontFamily: displayFamily,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: primaryText,
      ),
      bodyLarge: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: primaryText,
      ),
      bodyMedium: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: secondaryText,
      ),
      bodySmall: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: mutedText,
      ),
      labelLarge: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.4,
        color: primaryText,
      ),
      labelMedium: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.5,
        color: secondaryText,
      ),
      labelSmall: TextStyle(
        fontFamily: bodyFamily,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.5,
        color: mutedText,
      ),
    );
  }

  /// Primary viewport theme matching `design_system.md`
  /// (`background: #0f172a`, `surface: #1e293b`, `accent: #fbbf24`).
  static ThemeData get darkTheme {
    final textTheme = _buildTextTheme(
      primaryText: AppColors.textPrimary,
      secondaryText: AppColors.textSecondary,
      mutedText: AppColors.textMuted,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      dividerColor: AppColors.border,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        secondary: AppColors.secondary,
        onSecondary: AppColors.onPrimary,
        tertiary: AppColors.accent,
        onTertiary: AppColors.primary,
        surface: AppColors.surface,
        onSurface: AppColors.onSurface,
        onSurfaceVariant: AppColors.onSurfaceVariant,
        surfaceContainerLowest: AppColors.surfaceDim,
        surfaceContainer: AppColors.surfaceContainer,
        outline: AppColors.outline,
        outlineVariant: AppColors.borderSubtle,
        error: AppColors.error,
        onError: AppColors.onPrimary,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surfaceDim,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.xl),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          minimumSize: const Size(double.infinity, 48),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            side: const BorderSide(color: AppColors.border),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accent,
          textStyle: textTheme.labelLarge?.copyWith(color: AppColors.accent),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceDim,
        hintStyle: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.xl),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.xl),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.xl),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.xl),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.xl),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
        errorStyle: textTheme.labelSmall?.copyWith(color: AppColors.error),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceContainer,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.textPrimary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          side: const BorderSide(color: AppColors.border),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.accent,
        labelStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.textPrimary,
        ),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.primary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.full),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
    );
  }

  /// Optional light surface variant using the same `design_system.md` tokens.
  static ThemeData get lightTheme {
    final textTheme = _buildTextTheme(
      primaryText: AppColors.primary,
      secondaryText: AppColors.surfaceContainer,
      mutedText: AppColors.textMuted,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.neutral,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        secondary: AppColors.secondary,
        tertiary: AppColors.accent,
        surface: AppColors.onPrimary,
        onSurface: AppColors.primary,
        error: AppColors.error,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.neutral,
        foregroundColor: AppColors.primary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: AppColors.onPrimary,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.xl),
          side: BorderSide(color: AppColors.border.withValues(alpha: 0.2)),
        ),
      ),
    );
  }
}
