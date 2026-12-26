import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_client.dart';
import '../home/home_screen.dart';
import 'forgot_password_screen.dart';
import 'signup_card.dart';

class LoginScreen extends StatefulWidget {
  final bool initialSignup;
  const LoginScreen({super.key, this.initialSignup = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  // Urban Monochrome & Gold palette matching the HunarHub Login design
  static const Color _bgTop = Color(0xFF111827);
  static const Color _bgMid = Color(0xFF0E131F);
  static const Color _bgBottom = Color(0xFF0B0F17);
  static const Color _cardBg = Color(0xFF151B28);
  static const Color _cardBorder = Color(0x14FFFFFF);
  static const Color _inputFill = Color(0xFF1E2534);
  static const Color _inputBorder = Color(0xFF2A3346);
  static const Color _labelColor = Color(0xFFCBD5E1);
  static const Color _hintColor = Color(0xFF64748B);
  static const Color _textPrimary = Color(0xFFF8FAFC);
  static const Color _textSecondary = Color(0xFF94A3B8);
  static const Color _goldBright = Color(0xFFFBBF24);
  static const Color _goldWarm = Color(0xFFF59E0B);
  static const Color _errorRed = Color(0xFFEF4444);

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
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const ForgotPasswordScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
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
    return Scaffold(
      backgroundColor: _bgBottom,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_bgTop, _bgMid, _bgBottom],
          ),
        ),
        child: Stack(
          children: [
            // Soft amber radial glow behind the circular logo
            Positioned(
              top: 12,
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
                          _goldWarm.withValues(alpha: 0.24),
                          _goldWarm.withValues(alpha: 0.07),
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
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 28,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildBrandHeader(),
                        const SizedBox(height: 22),
                        _buildTitleSection(),
                        const SizedBox(height: 30),
                        _buildFlippingAuthCard(),
                        const SizedBox(height: 28),
                        _buildFooterToggle(),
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

  Widget _buildBrandHeader() {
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
              color: Colors.black,
              border: Border.all(
                color: _goldWarm.withValues(alpha: 0.55),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: _goldWarm.withValues(alpha: 0.30),
                  blurRadius: 30,
                  spreadRadius: 1,
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.55),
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
        const SizedBox(height: 14),
        RichText(
          text: const TextSpan(
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
            children: [
              TextSpan(
                text: 'Hunar',
                style: TextStyle(color: _textPrimary),
              ),
              TextSpan(
                text: 'Hub',
                style: TextStyle(color: _goldWarm),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTitleSection() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: Column(
        key: ValueKey(_isSignup ? 'signup_title' : 'login_title'),
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _isSignup ? 'Create Account' : 'Welcome Back',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: _textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _isSignup
                ? 'Join HunarHub to book trusted pros near you'
                : 'Sign in to book verified local professionals',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13.5, color: _textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildFlippingAuthCard() {
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOutCubic,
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
                      : _buildLoginCard(),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoginCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.40),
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
              _buildErrorBanner(_loginError!),
              const SizedBox(height: 16),
            ],
            const Text(
              'Username or Phone',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: _labelColor,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _identifierController,
              textInputAction: TextInputAction.next,
              style: const TextStyle(
                color: _textPrimary,
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
              ),
              cursorColor: _goldWarm,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please enter your username or phone';
                }
                return null;
              },
              decoration: _inputDecoration(
                hint: '+91 98765 43210',
                prefixIcon: Icons.person_outline_rounded,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Password',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: _labelColor,
                  ),
                ),
                GestureDetector(
                  onTap: _openForgotPassword,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      'Forgot?',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _goldWarm,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submitLogin(),
              style: const TextStyle(
                color: _textPrimary,
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
              ),
              cursorColor: _goldWarm,
              validator: (val) {
                if (val == null || val.isEmpty) {
                  return 'Please enter your password';
                }
                return null;
              },
              decoration: _inputDecoration(
                hint: '••••••••',
                prefixIcon: Icons.lock_outline_rounded,
                suffixIcon: IconButton(
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 19,
                    color: _textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              height: 50,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(
                  colors: [_goldBright, _goldWarm],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _goldWarm.withValues(alpha: 0.28),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _isLoading ? null : _submitLogin,
                  borderRadius: BorderRadius.circular(12),
                  child: Center(
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFF0F141F),
                              ),
                            ),
                          )
                        : const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Sign In',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F141F),
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 18,
                                color: Color(0xFF0F141F),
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

  Widget _buildFooterToggle() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      child: Row(
        key: ValueKey(_isSignup ? 'footer_signup' : 'footer_login'),
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _isSignup ? 'Already have an account?' : "Don't have an account?",
            style: const TextStyle(fontSize: 13.5, color: _textSecondary),
          ),
          TextButton(
            onPressed: _toggleAuthCard,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              _isSignup ? 'Sign In' : 'Sign Up',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: _goldWarm,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _errorRed.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _errorRed.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.error_outline_rounded,
              size: 17,
              color: _errorRed,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFFFCA5A5),
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: _inputFill,
      hintStyle: const TextStyle(color: _hintColor, fontSize: 14),
      prefixIcon: Icon(prefixIcon, size: 19, color: _textSecondary),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _goldWarm, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _errorRed),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _errorRed, width: 1.4),
      ),
      errorStyle: const TextStyle(fontSize: 11.5, color: Color(0xFFFCA5A5)),
    );
  }
}
