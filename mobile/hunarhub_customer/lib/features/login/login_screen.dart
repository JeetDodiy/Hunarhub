import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../home/home_screen.dart';
import 'forgot_password_screen.dart';
import 'signup_card.dart';

/// HunarHub Customer Login & Sign Up screen with 3D flip card animation,
/// supporting both Dark Mode and Light Mode.
class LoginScreen extends StatefulWidget {
  final bool initialSignup;
  const LoginScreen({super.key, this.initialSignup = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _loginFormKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  late final AnimationController _flipController;
  late final Animation<double> _flipAnimation;

  bool _isSignup = false;
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _loginError;
  String? _signupError;

  @override
  void initState() {
    super.initState();
    _isSignup = widget.initialSignup;
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
      value: widget.initialSignup ? 1.0 : 0.0,
    );
    _flipAnimation = CurvedAnimation(
      parent: _flipController,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _toggleAuthCard() {
    if (_isLoading || _flipController.isAnimating) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loginError = null;
      _signupError = null;
      _isSignup = !_isSignup;
    });
    if (_isSignup) {
      _flipController.forward();
    } else {
      _flipController.reverse();
    }
  }

  Future<void> _saveAuthSession(Map<String, dynamic> data) async {
    final user = data['user'] is Map<String, dynamic>
        ? data['user'] as Map<String, dynamic>
        : <String, dynamic>{};

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('access_token', data['access'].toString());
    if (data['refresh'] != null) {
      await prefs.setString('refresh_token', data['refresh'].toString());
    }
    await prefs.setString(
      'user_name',
      (user['full_name'] ?? 'Customer').toString(),
    );
    if (user['username'] != null) {
      await prefs.setString('user_username', user['username'].toString());
    }
    await prefs.setString('user_city', (user['city'] ?? 'Rajkot').toString());
    if (user['phone'] != null) {
      await prefs.setString('user_phone', user['phone'].toString());
    }
    if (user['email'] != null) {
      await prefs.setString('user_email', user['email'].toString());
    }
    if (user['role'] != null) {
      await prefs.setString('user_role', user['role'].toString());
    }
  }

  Future<void> _submitLogin() async {
    if (_isLoading) return;
    if (!(_loginFormKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _loginError = null;
    });

    try {
      final dio = ApiClient.createDio();
      final response = await dio.post(
        '/auth/login/',
        data: {
          'username': _identifierController.text.trim(),
          'password': _passwordController.text,
        },
      );

      final data = response.data;
      if (data is! Map<String, dynamic> || data['access'] == null) {
        setState(() {
          _loginError = 'Unexpected server response. Please try again.';
        });
        return;
      }

      await _saveAuthSession(data);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() => _loginError = extractAuthError(e));
    } catch (_) {
      if (!mounted) return;
      setState(() => _loginError = 'Something went wrong. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _submitSignup({
    required String fullName,
    required String username,
    required String phone,
    required String email,
    required String city,
    required String password,
  }) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _signupError = null;
    });

    final nameParts = fullName
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    final firstName = nameParts.isNotEmpty ? nameParts.first : fullName;
    final lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';

    try {
      final dio = ApiClient.createDio();
      final payload = <String, dynamic>{
        'username': username,
        'first_name': firstName,
        'last_name': lastName,
        'phone': phone,
        'password': password,
        'role': 'customer',
        'city': city,
      };
      if (email.isNotEmpty) {
        payload['email'] = email;
      }

      final response = await dio.post('/auth/register/', data: payload);

      final data = response.data;
      if (data is! Map<String, dynamic> || data['access'] == null) {
        setState(() {
          _signupError = 'Unexpected server response. Please try again.';
        });
        return;
      }

      await _saveAuthSession(data);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() => _signupError = extractAuthError(e));
    } catch (_) {
      if (!mounted) return;
      setState(() => _signupError = 'Something went wrong. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _openForgotPassword() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: AppMotion.standard,
        pageBuilder: (context, animation, secondaryAnimation) =>
            const ForgotPasswordScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: AppMotion.standardCurve,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = theme.scaffoldBackgroundColor;
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Scaffold(
      backgroundColor: bgColor,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [AppColors.primary, bgColor, bgColor]
                : [colorScheme.surface, bgColor, bgColor],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: AppSpacing.md,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    width: 260,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.accent.withValues(
                            alpha: isDark ? 0.24 : 0.18,
                          ),
                          AppColors.secondary.withValues(
                            alpha: isDark ? 0.10 : 0.06,
                          ),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.45, 0.82],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Stack(
                children: [
                  Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenMargin,
                        vertical: AppSpacing.lg,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 400),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildBrandHeader(context, textTheme),
                            const SizedBox(height: AppSpacing.lg),
                            _buildTitleSection(textTheme),
                            const SizedBox(height: AppSpacing.xl),
                            _buildFlippingAuthCard(context, textTheme),
                            const SizedBox(height: AppSpacing.lg),
                            _buildFooterToggle(context, textTheme),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Positioned(
                    top: AppSpacing.xs,
                    right: AppSpacing.sm,
                    child: ThemeModeToggleButton(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBrandHeader(BuildContext context, TextTheme textTheme) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final hunarColors = context.hunarColors;
    final ringColor = isDark ? AppColors.accent : AppColors.secondary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Hero(
          tag: 'hunarhub_logo',
          child: Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary,
              border: Border.all(
                color: ringColor.withValues(alpha: isDark ? 0.75 : 0.90),
                width: 2.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.accent.withValues(
                    alpha: isDark ? 0.28 : 0.18,
                  ),
                  blurRadius: 30,
                  spreadRadius: 1,
                ),
                BoxShadow(
                  color: AppColors.primary.withValues(
                    alpha: isDark ? 0.60 : 0.16,
                  ),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipOval(
              child: Transform.scale(
                scale: 1.32,
                child: Image.asset(
                  'assets/midea/customer_logo.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm + 4),
        RichText(
          text: TextSpan(
            style: textTheme.titleLarge?.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
            children: [
              TextSpan(
                text: 'Hunar',
                style: TextStyle(color: colorScheme.onSurface),
              ),
              TextSpan(
                text: 'Hub',
                style: TextStyle(color: hunarColors.goldText),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTitleSection(TextTheme textTheme) {
    return AnimatedSwitcher(
      duration: AppMotion.standard,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: Column(
        key: ValueKey(_isSignup ? 'signup_title' : 'login_title'),
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _isSignup ? 'Create Account' : 'Welcome Back',
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            _isSignup
                ? 'Join HunarHub to book trusted pros near you'
                : 'Sign in to book verified local professionals',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(fontSize: 13.5),
          ),
        ],
      ),
    );
  }

  Widget _buildFlippingAuthCard(BuildContext context, TextTheme textTheme) {
    return AnimatedSize(
      duration: AppMotion.standard,
      curve: AppMotion.standardCurve,
      alignment: Alignment.topCenter,
      child: AnimatedBuilder(
        animation: _flipAnimation,
        builder: (context, child) {
          final angle = _flipAnimation.value * math.pi;
          final showingBack = angle >= math.pi / 2;
          final turnDepth = math.sin(angle).abs();
          final scale = 1.0 - (0.06 * turnDepth);

          final transform = Matrix4.identity()
            ..setEntry(3, 2, 0.0018)
            ..rotateY(angle);

          return AbsorbPointer(
            absorbing: _flipController.isAnimating,
            child: Transform.scale(
              scale: scale,
              child: Transform(
                alignment: Alignment.center,
                transform: transform,
                child: Opacity(
                  opacity: (1.0 - 0.18 * turnDepth).clamp(0.75, 1.0),
                  child: showingBack
                      ? Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.rotationY(math.pi),
                          child: SignupCard(
                            onSubmit: _submitSignup,
                            onSwitchToLogin: _toggleAuthCard,
                            isLoading: _isLoading,
                            errorMessage: _signupError,
                          ),
                        )
                      : _buildLoginCard(context, textTheme),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoginCard(BuildContext context, TextTheme textTheme) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final hunarColors = context.hunarColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: hunarColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: isDark ? 0.45 : 0.07),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Form(
        key: _loginFormKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_loginError != null) ...[
              _buildErrorBanner(context, textTheme, _loginError!),
              const SizedBox(height: AppSpacing.md),
            ],
            Text(
              'Username or Phone',
              style: textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _identifierController,
              textInputAction: TextInputAction.next,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
              cursorColor: hunarColors.goldText,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please enter your username or phone';
                }
                return null;
              },
              decoration: InputDecoration(
                hintText: '+91 98765 43210',
                prefixIcon: Icon(
                  Icons.person_outline_rounded,
                  size: 19,
                  color: hunarColors.textMuted,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Password',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                GestureDetector(
                  onTap: _openForgotPassword,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      'Forgot?',
                      style: textTheme.labelLarge?.copyWith(
                        fontSize: 13,
                        color: hunarColors.goldText,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submitLogin(),
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
              cursorColor: hunarColors.goldText,
              validator: (val) {
                if (val == null || val.isEmpty) {
                  return 'Please enter your password';
                }
                return null;
              },
              decoration: InputDecoration(
                hintText: '••••••••',
                prefixIcon: Icon(
                  Icons.lock_outline_rounded,
                  size: 19,
                  color: hunarColors.textMuted,
                ),
                suffixIcon: IconButton(
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 19,
                    color: hunarColors.textMuted,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                  colors: [
                    AppColors.accent,
                    Color.lerp(AppColors.accent, AppColors.secondary, 0.22)!,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.28),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _isLoading ? null : _submitLogin,
                  borderRadius: BorderRadius.circular(14),
                  child: Center(
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.primary,
                              ),
                            ),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Sign In',
                                style: textTheme.labelLarge?.copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooterToggle(BuildContext context, TextTheme textTheme) {
    final hunarColors = context.hunarColors;

    return AnimatedSwitcher(
      duration: AppMotion.fast,
      child: Wrap(
        key: ValueKey(_isSignup ? 'footer_signup' : 'footer_login'),
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            _isSignup ? 'Already have an account?' : "Don't have an account?",
            style: textTheme.bodyMedium?.copyWith(fontSize: 13.5),
          ),
          TextButton(
            onPressed: _toggleAuthCard,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs + 2,
                vertical: AppSpacing.xs,
              ),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              _isSignup ? 'Sign In' : 'Sign Up',
              style: textTheme.labelLarge?.copyWith(
                fontSize: 13.5,
                color: hunarColors.goldText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(
    BuildContext context,
    TextTheme textTheme,
    String message,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final hunarColors = context.hunarColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md - 4,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: hunarColors.error.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: hunarColors.error.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              Icons.error_outline_rounded,
              size: 17,
              color: hunarColors.error,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurface,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
