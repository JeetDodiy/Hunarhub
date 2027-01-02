import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_controller.dart';

/// Dedicated Forgot Password screen supporting both Dark Mode and Light Mode.
///
/// NOTE: The backend (`backend/core/urls.py`) currently exposes only
/// `/api/auth/login/` and `/api/auth/register/`. When you add a password-reset
/// endpoint (e.g., `POST /api/auth/forgot-password/`), uncomment the Dio call
/// in [_submitReset].
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();

  bool _isLoading = false;
  String? _infoMessage;

  @override
  void dispose() {
    _identifierController.dispose();
    super.dispose();
  }

  Future<void> _submitReset() async {
    if (_isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _infoMessage = null;
    });

    await Future<void>.delayed(AppMotion.standard);
    if (!mounted) return;

    setState(() {
      _isLoading = false;
      _infoMessage =
          'Password reset API (/api/auth/forgot-password/) is not configured on the backend yet. Add that endpoint to send live reset links or OTPs.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = theme.scaffoldBackgroundColor;
    final colorScheme = theme.colorScheme;
    final hunarColors = context.hunarColors;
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
              top: AppSpacing.lg,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    width: 240,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.accent.withValues(
                            alpha: isDark ? 0.22 : 0.16,
                          ),
                          AppColors.secondary.withValues(
                            alpha: isDark ? 0.08 : 0.05,
                          ),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.45, 0.85],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                      left: AppSpacing.sm + 4,
                      right: AppSpacing.sm,
                      top: AppSpacing.sm,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(
                            Icons.arrow_back_rounded,
                            color: colorScheme.onSurface,
                          ),
                          tooltip: 'Back to Sign In',
                        ),
                        const ThemeModeToggleButton(),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.screenMargin,
                          vertical: AppSpacing.md,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 400),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildLogoBadge(context),
                              const SizedBox(height: AppSpacing.lg),
                              Text(
                                'Reset Password',
                                style: textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                'Enter your registered phone, username, or email to receive reset instructions',
                                textAlign: TextAlign.center,
                                style: textTheme.bodyMedium,
                              ),
                              const SizedBox(height: AppSpacing.lg + 4),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                decoration: BoxDecoration(
                                  color: colorScheme.surface,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: hunarColors.border),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary.withValues(
                                        alpha: isDark ? 0.45 : 0.07,
                                      ),
                                      blurRadius: 28,
                                      offset: const Offset(0, 14),
                                    ),
                                  ],
                                ),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (_infoMessage != null) ...[
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.md - 4,
                                            vertical: AppSpacing.sm + 2,
                                          ),
                                          margin: const EdgeInsets.only(
                                            bottom: AppSpacing.md,
                                          ),
                                          decoration: BoxDecoration(
                                            color: hunarColors.accentSoft,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: hunarColors.goldText
                                                  .withValues(alpha: 0.45),
                                            ),
                                          ),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 1,
                                                ),
                                                child: Icon(
                                                  Icons.info_outline_rounded,
                                                  size: 17,
                                                  color: hunarColors.goldText,
                                                ),
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.sm,
                                              ),
                                              Expanded(
                                                child: Text(
                                                  _infoMessage!,
                                                  style: textTheme.labelMedium
                                                      ?.copyWith(
                                                        color: colorScheme
                                                            .onSurface,
                                                        height: 1.4,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                      Text(
                                        'Username, Phone or Email',
                                        style: textTheme.labelMedium?.copyWith(
                                          color: colorScheme.onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                      TextFormField(
                                        controller: _identifierController,
                                        textInputAction: TextInputAction.done,
                                        onFieldSubmitted: (_) => _submitReset(),
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: colorScheme.onSurface,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        cursorColor: hunarColors.goldText,
                                        validator: (val) {
                                          if (val == null ||
                                              val.trim().isEmpty) {
                                            return 'Enter your username, phone, or email';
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
                                      const SizedBox(height: AppSpacing.lg),
                                      _buildGoldButton(textTheme),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Remember your password?',
                                    style: textTheme.bodyMedium?.copyWith(
                                      fontSize: 13,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(context).pop(),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.xs + 2,
                                        vertical: AppSpacing.xs,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: Text(
                                      'Sign In',
                                      style: textTheme.labelLarge?.copyWith(
                                        color: hunarColors.goldText,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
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
          ],
        ),
      ),
    );
  }

  Widget _buildGoldButton(TextTheme textTheme) {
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
          onTap: _isLoading ? null : _submitReset,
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
                        'Send Reset Link',
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.primary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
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

  Widget _buildLogoBadge(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ringColor = isDark ? AppColors.accent : AppColors.secondary;

    return Container(
      width: 78,
      height: 78,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primary,
        border: Border.all(
          color: ringColor.withValues(alpha: 0.75),
          width: 1.8,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withValues(alpha: isDark ? 0.28 : 0.16),
            blurRadius: 28,
            spreadRadius: 1,
          ),
        ],
      ),
      child: const Icon(
        Icons.lock_reset_rounded,
        size: 36,
        color: AppColors.accent,
      ),
    );
  }
}
