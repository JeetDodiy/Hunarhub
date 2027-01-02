import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Shared brand, status, and paired Dark/Light tokens for the
/// "Urban Monochrome & Gold" design system.
class AppColors {
  const AppColors._();

  // Shared brand & status colors
  static const Color primary = Color(0xFF111827);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color secondary = Color(0xFF904D00);
  static const Color accent = Color(0xFFFBBF24);
  static const Color success = Color(0xFF10B981);
  static const Color error = Color(0xFFEF4444);
  static const Color neutral = Color(0xFFF8F9FA);

  // Dark mode palette tokens
  static const Color darkBg = Color(0xFF0F172A);
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color darkSurfaceContainer = Color(0xFF334155);
  static const Color darkBorder = Color(0xFF334155);
  static const Color darkBorderSubtle = Color(0xFF1E293B);
  static const Color darkTextMuted = Color(0xFF94A3B8);
  static const Color darkAccentSoft = Color(0xFF2E2410);

  // Light mode palette tokens
  static const Color lightBg = Color(0xFFF8F9FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceContainer = Color(0xFFF1F5F9);
  static const Color lightBorder = Color(0xFFCBD5E1);
  static const Color lightBorderSubtle = Color(0xFFE2E8F0);
  static const Color lightTextMuted = Color(0xFF64748B);
  static const Color lightAccentSoft = Color(0xFFFEF3C7);
}

/// Adaptive theme extension providing surface, border, muted text, and gold
/// contrast tokens for both Dark and Light modes.
@immutable
class HunarHubColors extends ThemeExtension<HunarHubColors> {
  final Color surfaceContainer;
  final Color border;
  final Color borderSubtle;
  final Color textMuted;
  final Color accent;
  final Color accentSoft;
  final Color goldText;
  final Color success;
  final Color error;

  const HunarHubColors({
    required this.surfaceContainer,
    required this.border,
    required this.borderSubtle,
    required this.textMuted,
    required this.accent,
    required this.accentSoft,
    required this.goldText,
    required this.success,
    required this.error,
  });

  static const HunarHubColors dark = HunarHubColors(
    surfaceContainer: AppColors.darkSurfaceContainer,
    border: AppColors.darkBorder,
    borderSubtle: AppColors.darkBorderSubtle,
    textMuted: AppColors.darkTextMuted,
    accent: AppColors.accent,
    accentSoft: AppColors.darkAccentSoft,
    goldText: AppColors.accent,
    success: AppColors.success,
    error: AppColors.error,
  );

  static const HunarHubColors light = HunarHubColors(
    surfaceContainer: AppColors.lightSurfaceContainer,
    border: AppColors.lightBorder,
    borderSubtle: AppColors.lightBorderSubtle,
    textMuted: AppColors.lightTextMuted,
    accent: AppColors.accent,
    accentSoft: AppColors.lightAccentSoft,
    goldText: AppColors.secondary,
    success: AppColors.success,
    error: AppColors.error,
  );

  @override
  HunarHubColors copyWith({
    Color? surfaceContainer,
    Color? border,
    Color? borderSubtle,
    Color? textMuted,
    Color? accent,
    Color? accentSoft,
    Color? goldText,
    Color? success,
    Color? error,
  }) {
    return HunarHubColors(
      surfaceContainer: surfaceContainer ?? this.surfaceContainer,
      border: border ?? this.border,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      goldText: goldText ?? this.goldText,
      success: success ?? this.success,
      error: error ?? this.error,
    );
  }

  @override
  HunarHubColors lerp(ThemeExtension<HunarHubColors>? other, double t) {
    if (other is! HunarHubColors) return this;
    return HunarHubColors(
      surfaceContainer: Color.lerp(
        surfaceContainer,
        other.surfaceContainer,
        t,
      )!,
      border: Color.lerp(border, other.border, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      goldText: Color.lerp(goldText, other.goldText, t)!,
      success: Color.lerp(success, other.success, t)!,
      error: Color.lerp(error, other.error, t)!,
    );
  }
}

extension HunarHubColorsX on BuildContext {
  HunarHubColors get hunarColors {
    final ext = Theme.of(this).extension<HunarHubColors>();
    if (ext != null) return ext;
    return Theme.of(this).brightness == Brightness.dark
        ? HunarHubColors.dark
        : HunarHubColors.light;
  }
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

  /// Builds the typography scale safely using fontFamily strings (avoids
  /// duplicate-SDK analyzer issues with `GoogleFonts.*TextTheme(base)` on NTFS
  /// mounts).
  static TextTheme _buildTextTheme(
    TextTheme base, {
    required Color primaryText,
    required Color mutedText,
  }) {
    final jakartaFamily = GoogleFonts.plusJakartaSans().fontFamily;
    final interFamily = GoogleFonts.inter().fontFamily;

    final applied = base.apply(
      fontFamily: jakartaFamily,
      bodyColor: primaryText,
      displayColor: primaryText,
    );

    return applied.copyWith(
      displayLarge: applied.displayLarge?.copyWith(
        fontFamily: jakartaFamily,
        fontSize: 48,
        fontWeight: FontWeight.w700,
        height: 1.2,
        color: primaryText,
      ),
      displayMedium: applied.displayMedium?.copyWith(
        fontFamily: jakartaFamily,
        fontSize: 36,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: primaryText,
      ),
      headlineLarge: applied.headlineLarge?.copyWith(
        fontFamily: jakartaFamily,
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.25,
        color: primaryText,
      ),
      headlineMedium: applied.headlineMedium?.copyWith(
        fontFamily: jakartaFamily,
        fontSize: 28,
        fontWeight: FontWeight.w600,
        height: 1.25,
        color: primaryText,
      ),
      headlineSmall: applied.headlineSmall?.copyWith(
        fontFamily: jakartaFamily,
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: primaryText,
      ),
      titleLarge: applied.titleLarge?.copyWith(
        fontFamily: jakartaFamily,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: primaryText,
      ),
      titleMedium: applied.titleMedium?.copyWith(
        fontFamily: jakartaFamily,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: primaryText,
      ),
      bodyLarge: applied.bodyLarge?.copyWith(
        fontFamily: jakartaFamily,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.5,
        color: primaryText,
      ),
      bodyMedium: applied.bodyMedium?.copyWith(
        fontFamily: jakartaFamily,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: mutedText,
      ),
      bodySmall: applied.bodySmall?.copyWith(
        fontFamily: jakartaFamily,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: mutedText,
      ),
      labelLarge: applied.labelLarge?.copyWith(
        fontFamily: jakartaFamily,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.4,
        color: primaryText,
      ),
      labelMedium: applied.labelMedium?.copyWith(
        fontFamily: interFamily,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.5,
        color: mutedText,
      ),
      labelSmall: applied.labelSmall?.copyWith(
        fontFamily: interFamily,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.5,
        color: mutedText,
      ),
    );
  }

  /// Dark Mode theme ("Urban Monochrome & Gold").
  static ThemeData get darkTheme {
    final base = ThemeData.dark(useMaterial3: true);
    const ext = HunarHubColors.dark;
    final textTheme = _buildTextTheme(
      base.textTheme,
      primaryText: AppColors.neutral,
      mutedText: ext.textMuted,
    );

    const colorScheme = ColorScheme.dark(
      primary: AppColors.accent,
      onPrimary: AppColors.primary,
      secondary: AppColors.secondary,
      onSecondary: AppColors.onPrimary,
      tertiary: AppColors.accent,
      onTertiary: AppColors.primary,
      surface: AppColors.darkSurface,
      onSurface: AppColors.neutral,
      onSurfaceVariant: AppColors.darkTextMuted,
      surfaceContainerLowest: AppColors.darkBg,
      surfaceContainer: AppColors.darkSurfaceContainer,
      outline: AppColors.darkBorder,
      outlineVariant: AppColors.darkBorderSubtle,
      error: AppColors.error,
      onError: AppColors.onPrimary,
    );

    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.darkBg,
      canvasColor: AppColors.darkBg,
      dividerColor: ext.border,
      colorScheme: colorScheme,
      extensions: const <ThemeExtension<dynamic>>[ext],
      textTheme: textTheme,
      dividerTheme: DividerThemeData(color: ext.border, thickness: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.darkBg,
        foregroundColor: AppColors.neutral,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        surfaceTintColor: Colors.transparent,
        iconTheme: const IconThemeData(color: AppColors.neutral),
        shape: const Border(
          bottom: BorderSide(color: AppColors.darkBorderSubtle, width: 1),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.darkBorder, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.darkBorder, width: 1),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.primary,
          minimumSize: const Size(double.infinity, 52),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.neutral,
          side: const BorderSide(color: AppColors.darkBorder),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ext.goldText,
          textStyle: textTheme.labelLarge?.copyWith(color: ext.goldText),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ext.surfaceContainer,
        hintStyle: textTheme.bodyMedium?.copyWith(color: ext.textMuted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: ext.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: ext.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
        errorStyle: textTheme.labelSmall?.copyWith(color: AppColors.error),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ext.surfaceContainer,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.neutral,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: ext.border),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: ext.surfaceContainer,
        selectedColor: AppColors.accent,
        labelStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.neutral,
        ),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.full),
          side: BorderSide(color: ext.border),
        ),
      ),
    );
  }

  /// Light Mode theme ("Urban Monochrome & Gold" paired white/alabaster).
  static ThemeData get lightTheme {
    final base = ThemeData.light(useMaterial3: true);
    const ext = HunarHubColors.light;
    final textTheme = _buildTextTheme(
      base.textTheme,
      primaryText: AppColors.primary,
      mutedText: ext.textMuted,
    );

    const colorScheme = ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.secondary,
      onSecondary: AppColors.onPrimary,
      tertiary: AppColors.accent,
      onTertiary: AppColors.primary,
      surface: AppColors.lightSurface,
      onSurface: AppColors.primary,
      onSurfaceVariant: AppColors.lightTextMuted,
      surfaceContainerLowest: AppColors.lightBg,
      surfaceContainer: AppColors.lightSurfaceContainer,
      outline: AppColors.lightBorder,
      outlineVariant: AppColors.lightBorderSubtle,
      error: AppColors.error,
      onError: AppColors.onPrimary,
    );

    return base.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.lightBg,
      canvasColor: AppColors.lightBg,
      dividerColor: ext.border,
      colorScheme: colorScheme,
      extensions: const <ThemeExtension<dynamic>>[ext],
      textTheme: textTheme,
      dividerTheme: DividerThemeData(color: ext.border, thickness: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.lightSurface,
        foregroundColor: AppColors.primary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        surfaceTintColor: Colors.transparent,
        iconTheme: const IconThemeData(color: AppColors.primary),
        shape: const Border(
          bottom: BorderSide(color: AppColors.lightBorderSubtle, width: 1),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.lightSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.lightBorder, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.lightSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.lightBorder, width: 1),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.lightSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          minimumSize: const Size(double.infinity, 52),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.onPrimary,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.lightBorder),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ext.goldText,
          textStyle: textTheme.labelLarge?.copyWith(color: ext.goldText),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ext.surfaceContainer,
        hintStyle: textTheme.bodyMedium?.copyWith(color: ext.textMuted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: ext.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: ext.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.secondary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
        errorStyle: textTheme.labelSmall?.copyWith(color: AppColors.error),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.primary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.onPrimary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: ext.surfaceContainer,
        selectedColor: AppColors.accent,
        labelStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.primary,
        ),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.full),
          side: BorderSide(color: ext.border),
        ),
      ),
    );
  }
}
