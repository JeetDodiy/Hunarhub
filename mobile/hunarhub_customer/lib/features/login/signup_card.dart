import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';

/// Dedicated Sign Up / Create Account card rendered on the back face of the
/// 3D flip animation inside [LoginScreen].
class SignupCard extends StatefulWidget {
  final Future<void> Function({
    required String fullName,
    required String username,
    required String phone,
    required String email,
    required String city,
    required String password,
  })
  onSubmit;
  final VoidCallback onSwitchToLogin;
  final bool isLoading;
  final String? errorMessage;

  const SignupCard({
    super.key,
    required this.onSubmit,
    required this.onSwitchToLogin,
    required this.isLoading,
    required this.errorMessage,
  });

  @override
  State<SignupCard> createState() => _SignupCardState();
}

class _SignupCardState extends State<SignupCard> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _cityController = TextEditingController(text: 'Rajkot');
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _cityController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (widget.isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    widget.onSubmit(
      fullName: _nameController.text.trim(),
      username: _usernameController.text.trim(),
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim(),
      city: _cityController.text.trim().isEmpty
          ? 'Rajkot'
          : _cityController.text.trim(),
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final hunarColors = context.hunarColors;
    final textTheme = theme.textTheme;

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
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.errorMessage != null) ...[
              _buildErrorBanner(context, textTheme, widget.errorMessage!),
              const SizedBox(height: AppSpacing.md),
            ],
            _buildLabel(context, textTheme, 'Full Name'),
            const SizedBox(height: AppSpacing.sm),
            _buildField(
              context: context,
              textTheme: textTheme,
              controller: _nameController,
              hint: 'e.g. Rakesh Patel',
              icon: Icons.badge_outlined,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please enter your full name';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md - 2),
            _buildLabel(context, textTheme, 'Username'),
            const SizedBox(height: AppSpacing.sm),
            _buildField(
              context: context,
              textTheme: textTheme,
              controller: _usernameController,
              hint: 'e.g. rakesh_patel',
              icon: Icons.alternate_email_rounded,
              textInputAction: TextInputAction.next,
              validator: (val) {
                final trimmed = (val ?? '').trim();
                if (trimmed.isEmpty) {
                  return 'Please choose a username';
                }
                if (trimmed.length < 3) {
                  return 'Username must be at least 3 characters';
                }
                if (trimmed.contains(' ')) {
                  return 'Username cannot contain spaces';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md - 2),
            _buildLabel(context, textTheme, 'Phone Number'),
            const SizedBox(height: AppSpacing.sm),
            _buildField(
              context: context,
              textTheme: textTheme,
              controller: _phoneController,
              hint: '+91 98765 43210',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              validator: (val) {
                final trimmed = (val ?? '').trim();
                if (trimmed.isEmpty) {
                  return 'Please enter your phone number';
                }
                if (trimmed.length < 8) {
                  return 'Enter a valid phone number';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md - 2),
            _buildLabel(context, textTheme, 'Email (Optional)'),
            const SizedBox(height: AppSpacing.sm),
            _buildField(
              context: context,
              textTheme: textTheme,
              controller: _emailController,
              hint: 'you@example.com',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: (val) {
                final trimmed = (val ?? '').trim();
                if (trimmed.isNotEmpty && !trimmed.contains('@')) {
                  return 'Enter a valid email address';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md - 2),
            _buildLabel(context, textTheme, 'City'),
            const SizedBox(height: AppSpacing.sm),
            _buildField(
              context: context,
              textTheme: textTheme,
              controller: _cityController,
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
            const SizedBox(height: AppSpacing.md - 2),
            _buildLabel(context, textTheme, 'Password'),
            const SizedBox(height: AppSpacing.sm),
            _buildField(
              context: context,
              textTheme: textTheme,
              controller: _passwordController,
              hint: 'Minimum 4 characters',
              icon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.next,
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
              validator: (val) {
                final text = val ?? '';
                if (text.isEmpty) {
                  return 'Please create a password';
                }
                if (text.length < 4) {
                  return 'Password must be at least 4 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md - 2),
            _buildLabel(context, textTheme, 'Confirm Password'),
            const SizedBox(height: AppSpacing.sm),
            _buildField(
              context: context,
              textTheme: textTheme,
              controller: _confirmPasswordController,
              hint: 'Re-enter your password',
              icon: Icons.lock_outline_rounded,
              obscureText: _obscureConfirm,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _handleSubmit(),
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 19,
                  color: hunarColors.textMuted,
                ),
              ),
              validator: (val) {
                if (val != _passwordController.text) {
                  return 'Passwords do not match';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildPrimaryButton(
              textTheme: textTheme,
              label: 'Create Account',
              isLoading: widget.isLoading,
              onPressed: _handleSubmit,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(BuildContext context, TextTheme textTheme, String text) {
    final colorScheme = Theme.of(context).colorScheme;
    return Text(
      text,
      style: textTheme.labelMedium?.copyWith(color: colorScheme.onSurface),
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

  Widget _buildField({
    required BuildContext context,
    required TextTheme textTheme,
    required TextEditingController controller,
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
    final colorScheme = Theme.of(context).colorScheme;
    final hunarColors = context.hunarColors;

    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted,
      validator: validator,
      style: textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.w500,
      ),
      cursorColor: hunarColors.goldText,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, size: 19, color: hunarColors.textMuted),
        suffixIcon: suffixIcon,
      ),
    );
  }

  Widget _buildPrimaryButton({
    required TextTheme textTheme,
    required String label,
    required bool isLoading,
    required VoidCallback onPressed,
  }) {
    return Container(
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
          onTap: isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Center(
            child: isLoading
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
                        label,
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
    );
  }
}

/// Utility helper for extracting readable API error strings from [DioException].
String extractAuthError(DioException e) {
  if (e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.receiveTimeout ||
      e.type == DioExceptionType.sendTimeout ||
      e.type == DioExceptionType.connectionError) {
    return 'Unable to reach server at ${ApiClient.baseUrl}. Make sure the backend API is running.';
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

  return 'Request failed. Please check your details and try again.';
}
