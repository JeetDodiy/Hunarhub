import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';

/// Lightweight app-wide theme mode controller persisted via
/// [SharedPreferences] under `'theme_mode'`.
class ThemeController {
  const ThemeController._();

  static const String _prefKey = 'theme_mode';

  static final ValueNotifier<ThemeMode> themeMode = ValueNotifier<ThemeMode>(
    ThemeMode.system,
  );

  /// Loads the persisted theme mode (`'light'`, `'dark'`, or `'system'`).
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKey);
    themeMode.value = switch (saved) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  /// Toggles between dark and light mode based on [currentBrightness] and
  /// persists the selection.
  static Future<void> toggle(Brightness currentBrightness) async {
    final nextMode = currentBrightness == Brightness.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    themeMode.value = nextMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefKey,
      nextMode == ThemeMode.dark ? 'dark' : 'light',
    );
  }
}

/// Reusable icon button that switches between Dark Mode and Light Mode.
class ThemeModeToggleButton extends StatelessWidget {
  const ThemeModeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final hunarColors = context.hunarColors;

    return IconButton(
      onPressed: () => ThemeController.toggle(brightness),
      tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
      icon: Icon(
        isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
        color: hunarColors.goldText,
      ),
    );
  }
}
