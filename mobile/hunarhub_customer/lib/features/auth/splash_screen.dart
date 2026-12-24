import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_client.dart';
import '../home/home_screen.dart';

enum _AuthMode { welcome, login, register }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Palette aligned with HunarHub Urban Monochrome & Gold design system
  static const Color _bgTop = Color(0xFF111827);
  static const Color _bgMid = Color(0xFF0F141F);
  static const Color _bgBottom = Color(0xFF0B0F17);
  static const Color _cardTop = Color(0xFF161D2A);
  static const Color _cardMid = Color(0xFF101520);
  static const Color _cardBottom = Color(0xFF0A0D14);
  static const Color _goldLight = Color(0xFFFDE68A);
  static const Color _goldBright = Color(0xFFFBBF24);
  static const Color _goldWarm = Color(0xFFF59E0B);
  static const Color _goldRich = Color(0xFFD97706);
  static const Color _inputFill = Color(0xFF161E2E);
  static const Color _inputBorder = Color(0xFF2B3548);
  static const Color _textPrimary = Color(0xFFF8FAFC);
  static const Color _textSecondary = Color(0xFF94A3B8);
  static const Color _errorRed = Color(0xFFEF4444);

  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController(text: 'Rajkot');

  _AuthMode _mode = _AuthMode.welcome;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _switchMode(_AuthMode newMode) {
    FocusScope.of(context).unfocus();
    setState(() {
      _mode = newMode;
      _errorMessage = null;
    });
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final dio = ApiClient.createDio();

    try {
      final Response<dynamic> response;
      if (_mode == _AuthMode.login) {
        response = await dio.post(
          '/auth/login/',
          data: {
            'username': _usernameController.text.trim(),
            'password': _passwordController.text,
          },
        );
      } else {
        final fullName = _nameController.text.trim();
        final nameParts = fullName
            .split(RegExp(r'\s+'))
            .where((part) => part.isNotEmpty)
            .toList();
        final firstName = nameParts.isNotEmpty ? nameParts.first : fullName;
        final lastName =
            nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';
        final phone = _phoneController.text.trim();
        final city = _cityController.text.trim();

        response = await dio.post(
          '/auth/register/',
          data: {
            'username': phone,
            'first_name': firstName,
            'last_name': lastName,
            'phone': phone,
            'password': _passwordController.text,
            'role': 'customer',
            'city': city.isEmpty ? 'Rajkot' : city,
          },
        );
      }

      final data = response.data;
      if (data is! Map<String, dynamic> || data['access'] == null) {
        setState(() {
          _errorMessage = 'Unexpected server response. Please try again.';
        });
        return;
      }

      final user = (data['user'] is Map<String, dynamic>)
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
      await prefs.setString(
        'user_city',
        (user['city'] ?? 'Rajkot').toString(),
      );
      if (user['phone'] != null) {
        await prefs.setString('user_phone', user['phone'].toString());
      }
      if (user['role'] != null) {
        await prefs.setString('user_role', user['role'].toString());
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _extractDioError(e);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Something went wrong. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _extractDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.connectionError) {
      return 'Unable to reach server at ${ApiClient.baseUrl}. Ensure the Python REST API is running.';
    }

    final data = e.response?.data;
    if (data is Map) {
      if (data['detail'] != null) {
        return data['detail'].toString();
      }
      final messages = <String>[];
      data.forEach((key, value) {
        if (value is List && value.isNotEmpty) {
          messages.add('$key: ${value.first}');
        } else if (value != null) {
          messages.add('$key: $value');
        }
      });
      if (messages.isNotEmpty) {
        return messages.join('\n');
      }
    }

    return 'Authentication failed. Please check your credentials and try again.';
  }

  @override
  Widget build(BuildContext context) {
    final isWelcome = _mode == _AuthMode.welcome;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _cardBottom,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: PopScope(
        canPop: isWelcome,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !isWelcome) {
            _switchMode(_AuthMode.welcome);
          }
        },
        child: Scaffold(
          backgroundColor: _bgBottom,
          resizeToAvoidBottomInset: true,
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_bgTop, _bgMid, _bgBottom],
                stops: [0.0, 0.52, 1.0],
              ),
            ),
            child: Stack(
              children: [
                // Ambient gold radial backlight aura behind the brand centerpiece
                Positioned(
                  top: isWelcome ? 54 : 8,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        width: isWelcome ? 300 : 220,
                        height: isWelcome ? 300 : 180,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              _goldRich.withValues(alpha: 0.24),
                              _goldWarm.withValues(alpha: 0.09),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.45, 0.78],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildBrandShowcase(isWelcome: isWelcome),
                              _buildBottomGlassCard(context),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrandShowcase({required bool isWelcome}) {
    return AnimatedPadding(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.fromLTRB(
        24,
        isWelcome ? 34 : 16,
        24,
        isWelcome ? 24 : 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            width: isWelcome ? 172 : 104,
            height: isWelcome ? 172 : 104,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF0A0D13).withValues(alpha: 0.85),
              boxShadow: [
                BoxShadow(
                  color: _goldWarm.withValues(alpha: 0.22),
                  blurRadius: isWelcome ? 36 : 22,
                  spreadRadius: 2,
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: _HunarHubEmblem(compact: !isWelcome),
          ),
          if (isWelcome) ...[
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: _goldWarm.withValues(alpha: 0.28),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [_goldBright, _goldWarm],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _goldBright.withValues(alpha: 0.7),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'HYPERLOCAL HOME SERVICES',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.3,
                      color: _goldLight.withValues(alpha: 0.92),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomGlassCard(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, 16, 24, 20 + bottomInset),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _cardTop.withValues(alpha: 0.96),
            _cardMid.withValues(alpha: 0.98),
            _cardBottom,
          ],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.60),
            blurRadius: 32,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: _mode == _AuthMode.welcome
                ? _buildWelcomeContent()
                : _buildAuthFormContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeContent() {
    return Column(
      key: const ValueKey('welcome_view'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildGoldBadge(
          icon: Icons.verified_rounded,
          label: '100% VERIFIED EXPERTS',
        ),
        const SizedBox(height: 14),
        const Text(
          'Skilled Hands.\nTrusted Work.',
          style: TextStyle(
            fontSize: 29,
            fontWeight: FontWeight.w800,
            color: _textPrimary,
            height: 1.18,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Find verified plumbers, electricians, and local pros in your city with upfront price quotes.',
          style: TextStyle(
            fontSize: 13.5,
            color: _textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildTrustItem(Icons.bolt_rounded, '15-Min Arrival'),
              _buildTrustDivider(),
              _buildTrustItem(Icons.shield_rounded, 'Upfront Quotes'),
              _buildTrustDivider(),
              _buildTrustItem(Icons.star_rounded, '4.8+ Rated'),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _buildGoldCtaButton(
          label: 'Get Started',
          showArrow: true,
          isLoading: false,
          onTap: () => _switchMode(_AuthMode.register),
        ),

        const SizedBox(height: 14),
        Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Already have an account?',
                style: TextStyle(
                  fontSize: 12.5,
                  color: _textSecondary,
                ),
              ),
              TextButton(
                onPressed: () => _switchMode(_AuthMode.login),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Log In',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _goldBright,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAuthFormContent() {
    final isLogin = _mode == _AuthMode.login;

    return Form(
      key: _formKey,
      child: Column(
        key: ValueKey(isLogin ? 'login_form' : 'register_form'),
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              InkWell(
                onTap: _isLoading ? null : () => _switchMode(_AuthMode.welcome),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    size: 18,
                    color: _textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _buildGoldBadge(
                icon: isLogin
                    ? Icons.lock_open_rounded
                    : Icons.person_add_alt_1_rounded,
                label: isLogin ? 'CUSTOMER SIGN IN' : 'CREATE ACCOUNT',
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            isLogin ? 'Welcome Back' : 'Join HunarHub',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: _textPrimary,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isLogin
                ? 'Sign in with your username or phone to book verified pros.'
                : 'Create your customer account to get upfront quotes in minutes.',
            style: const TextStyle(
              fontSize: 13,
              color: _textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          if (_errorMessage != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              margin: const EdgeInsets.only(bottom: 14),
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
                      _errorMessage!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFFFCA5A5),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (!isLogin) ...[
            _buildDarkField(
              controller: _nameController,
              label: 'Full Name',
              hint: 'e.g. Aarav Patel',
              icon: Icons.person_outline_rounded,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please enter your full name';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            _buildDarkField(
              controller: _phoneController,
              label: 'Phone Number',
              hint: 'e.g. 9876543210',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              validator: (val) {
                final trimmed = val?.trim() ?? '';
                if (trimmed.isEmpty) {
                  return 'Please enter your phone number';
                }
                if (trimmed.length < 8) {
                  return 'Enter a valid phone number';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            _buildDarkField(
              controller: _cityController,
              label: 'City',
              hint: 'Rajkot',
              icon: Icons.location_city_outlined,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please enter your city';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
          ] else ...[
            _buildDarkField(
              controller: _usernameController,
              label: 'Username or Phone',
              hint: 'Enter username or registered phone',
              icon: Icons.person_outline_rounded,
              textInputAction: TextInputAction.next,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please enter your username or phone';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
          ],
          _buildDarkField(
            controller: _passwordController,
            label: 'Password',
            hint: isLogin ? 'Enter your password' : 'Minimum 4 characters',
            icon: Icons.lock_outline_rounded,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            suffixIcon: IconButton(
              onPressed: () {
                setState(() => _obscurePassword = !_obscurePassword);
              },
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
                color: _textSecondary,
              ),
            ),
            validator: (val) {
              final text = val ?? '';
              if (text.isEmpty) {
                return 'Please enter your password';
              }
              if (!isLogin && text.length < 4) {
                return 'Password must be at least 4 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 18),
          _buildGoldCtaButton(
            label: isLogin ? 'Sign In' : 'Create Customer Account',
            showArrow: true,
            isLoading: _isLoading,
            onTap: _isLoading ? null : _submit,
          ),
          const SizedBox(height: 14),
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isLogin
                      ? "Don't have an account?"
                      : 'Already have an account?',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: _textSecondary,
                  ),
                ),
                TextButton(
                  onPressed: _isLoading
                      ? null
                      : () => _switchMode(
                            isLogin ? _AuthMode.register : _AuthMode.login,
                          ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    isLogin ? 'Get Started' : 'Log In',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _goldBright,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDarkField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool obscureText = false,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    TextInputAction? textInputAction,
    Widget? suffixIcon,
    ValueChanged<String>? onFieldSubmitted,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted,
      validator: validator,
      style: const TextStyle(
        color: _textPrimary,
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
      ),
      cursorColor: _goldBright,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: _inputFill,
        labelStyle: const TextStyle(
          color: _textSecondary,
          fontSize: 13.5,
        ),
        floatingLabelStyle: const TextStyle(
          color: _goldBright,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(
          color: _textSecondary.withValues(alpha: 0.55),
          fontSize: 13.5,
        ),
        prefixIcon: Icon(icon, size: 20, color: _goldWarm),
        suffixIcon: suffixIcon,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _goldWarm, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _errorRed),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _errorRed, width: 1.5),
        ),
        errorStyle: const TextStyle(
          color: Color(0xFFFCA5A5),
          fontSize: 11.5,
        ),
      ),
    );
  }

  Widget _buildGoldBadge({
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _goldWarm.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _goldBright.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: _goldBright),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
              color: _goldBright,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrustItem(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: _goldBright),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Color(0xFFD1D5DB),
          ),
        ),
      ],
    );
  }

  Widget _buildTrustDivider() {
    return Text(
      '•',
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.22),
        fontSize: 12,
      ),
    );
  }

  Widget _buildGoldCtaButton({
    required String label,
    required bool showArrow,
    required bool isLoading,
    required VoidCallback? onTap,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_goldBright, _goldWarm, _goldRich],
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: _goldWarm.withValues(alpha: 0.36),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: _bgBottom,
                        strokeWidth: 2.3,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            color: Color(0xFF0B0F17),
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (showArrow) ...[
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: Color(0xFF0B0F17),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HunarHubEmblem extends StatelessWidget {
  final bool compact;

  const _HunarHubEmblem({required this.compact});

  @override
  Widget build(BuildContext context) {
    final fontSize = compact ? 17.5 : 26.5;

    return CustomPaint(
      painter: _GoldBrushRingPainter(compact: compact),
      child: Center(
        child: Padding(
          padding: EdgeInsets.only(bottom: compact ? 4 : 6),
          child: RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                fontStyle: FontStyle.italic,
                letterSpacing: -0.6,
              ),
              children: const [
                TextSpan(
                  text: 'Hunar',
                  style: TextStyle(color: Colors.white),
                ),
                TextSpan(
                  text: 'Hub',
                  style: TextStyle(color: Color(0xFFFBBF24)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GoldBrushRingPainter extends CustomPainter {
  final bool compact;

  _GoldBrushRingPainter({required this.compact});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - (compact ? 11 : 18);

    // Outer soft gold glow ring
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = compact ? 6 : 9
      ..color = const Color(0xFFF59E0B).withValues(alpha: 0.16)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(center, radius, glowPaint);

    // Primary textured gold brush arcs
    final primarySweep = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = compact ? 3.2 : 5.0
      ..shader = const SweepGradient(
        colors: [
          Color(0xFFB45309),
          Color(0xFFFBBF24),
          Color(0xFFFDE68A),
          Color(0xFFD97706),
          Color(0xFFF59E0B),
          Color(0xFFB45309),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi * 0.85,
      math.pi * 1.72,
      false,
      primarySweep,
    );

    // Secondary offset brush stroke for hand-painted ring feel
    final secondaryStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = compact ? 1.5 : 2.3
      ..color = const Color(0xFFFDE68A).withValues(alpha: 0.72);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius + (compact ? 2.5 : 4.2)),
      math.pi * 0.15,
      math.pi * 1.48,
      false,
      secondaryStroke,
    );

    final innerStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = compact ? 1.2 : 1.9
      ..color = const Color(0xFFD97706).withValues(alpha: 0.68);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - (compact ? 2.5 : 4.2)),
      -math.pi * 0.4,
      math.pi * 1.35,
      false,
      innerStroke,
    );

    // Subtle gold underline swoosh beneath "HunarHub"
    final swooshPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = compact ? 1.8 : 2.6
      ..shader = const LinearGradient(
        colors: [
          Color(0x00F59E0B),
          Color(0xFFFBBF24),
          Color(0xFFFDE68A),
          Color(0x00D97706),
        ],
      ).createShader(
        Rect.fromCenter(
          center: Offset(center.dx, center.dy + (compact ? 12 : 20)),
          width: radius * 1.35,
          height: 10,
        ),
      );

    final swooshPath = Path();
    final yBase = center.dy + (compact ? 13 : 21);
    final halfSpan = radius * 0.62;
    swooshPath.moveTo(center.dx - halfSpan, yBase + (compact ? 2 : 3));
    swooshPath.quadraticBezierTo(
      center.dx,
      yBase - (compact ? 4 : 6),
      center.dx + halfSpan,
      yBase - (compact ? 1 : 2),
    );
    canvas.drawPath(swooshPath, swooshPaint);
  }

  @override
  bool shouldRepaint(covariant _GoldBrushRingPainter oldDelegate) {
    return oldDelegate.compact != compact;
  }
}
