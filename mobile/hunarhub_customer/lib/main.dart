import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'features/auth/splash_screen.dart';
import 'features/login/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ThemeController.init();
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('access_token');

  runApp(HunarHubCustomerApp(isLoggedIn: token != null && token.isNotEmpty));
}

class HunarHubCustomerApp extends StatelessWidget {
  final bool isLoggedIn;
  const HunarHubCustomerApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.themeMode,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'HunarHub',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: mode,
          home: isLoggedIn ? const SplashScreen() : const LoginScreen(),
        );
      },
    );
  }
}
