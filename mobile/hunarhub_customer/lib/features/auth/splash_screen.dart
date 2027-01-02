import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../home/home_screen.dart';
import '../login/login_screen.dart';

/// Fully animated HunarHub Splash & Welcome screen supporting both Dark Mode
/// and Light Mode via the "Urban Monochrome & Gold" design system.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;

  late final AnimationController _ambientController;

  late final AnimationController _welcomeController;
  late final Animation<double> _sheetSlide;
  late final Animation<double> _sheetFade;
  late final Animation<double> _pillFade;

  bool _showWelcome = false;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _logoFade = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.0, 0.75, curve: Curves.easeOutCubic),
    );
    _logoScale = Tween<double>(begin: 0.78, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 1.0, curve: Curves.easeOutBack),
      ),
    );

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat();

    _welcomeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _pillFade = CurvedAnimation(
      parent: _welcomeController,
      curve: const Interval(0.08, 0.55, curve: Curves.easeOutCubic),
    );
    _sheetFade = CurvedAnimation(
      parent: _welcomeController,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
    );
    _sheetSlide = Tween<double>(begin: 64.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _welcomeController,
        curve: const Interval(0.0, 0.78, curve: Curves.easeOutCubic),
      ),
    );

    _introController.forward();
    _checkSession();
  }

  @override
  void dispose() {
    _introController.dispose();
    _ambientController.dispose();
    _welcomeController.dispose();
    super.dispose();
  }

  Future<void> _checkSession() async {
    final results = await Future.wait<Object?>([
      SharedPreferences.getInstance(),
      Future<void>.delayed(const Duration(milliseconds: 1250)),
    ]);

    if (!mounted) return;
    final prefs = results.first as SharedPreferences;
    final token = prefs.getString('access_token');
    final isLoggedIn = token != null && token.trim().isNotEmpty;

    if (isLoggedIn) {
      _goTo(const HomeScreen(), duration: AppMotion.standard);
    } else {
      setState(() => _showWelcome = true);
      _welcomeController.forward();
    }
  }

  void _goTo(
    Widget destination, {
    Duration duration = const Duration(milliseconds: 420),
  }) {
    if (_navigating) return;
    _navigating = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: duration,
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: AppMotion.standardCurve,
          );
          return FadeTransition(opacity: curved, child: child);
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
    final hunarColors = context.hunarColors;

    final overlayStyle =
        (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: bgColor,
              systemNavigationBarIconBrightness: isDark
                  ? Brightness.light
                  : Brightness.dark,
            );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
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
              stops: const [0.0, 0.55, 1.0],
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _ambientController,
                    builder: (context, _) {
                      return CustomPaint(
                        painter: _AmbientParticlesPainter(
                          progress: _ambientController.value,
                          color: isDark ? hunarColors.accent : AppColors.secondary,
                        ),
                      );
                    },
                  ),
                ),
              ),
              SafeArea(
                child: Stack(
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return SingleChildScrollView(
                              physics: const ClampingScrollPhysics(),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: constraints.maxHeight,
                                ),
                                child: Column(
                                  mainAxisAlignment: _showWelcome
                                      ? MainAxisAlignment.spaceBetween
                                      : MainAxisAlignment.center,
                                  children: [
                                    _buildAnimatedLogoCenterpiece(context),
                                    if (_showWelcome)
                                      _buildAnimatedWelcomeSheet(context),
                                  ],
                                ),
                              ),
                            );
                          },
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
      ),
    );
  }

  Widget _buildAnimatedLogoCenterpiece(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final hunarColors = context.hunarColors;
    final textTheme = theme.textTheme;
    final double logoSize = _showWelcome ? 148 : 168;
    final ringColor = isDark ? AppColors.accent : AppColors.secondary;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 620),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        _showWelcome ? AppSpacing.xl + AppSpacing.sm : AppSpacing.lg,
        AppSpacing.screenMargin,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FadeTransition(
            opacity: _logoFade,
            child: ScaleTransition(
              scale: _logoScale,
              child: AnimatedBuilder(
                animation: _ambientController,
                builder: (context, child) {
                  final pulse =
                      0.88 +
                      0.12 * math.sin(_ambientController.value * math.pi * 2);
                  return SizedBox(
                    width: logoSize + 72,
                    height: logoSize + 72,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: (logoSize + 68) * pulse,
                          height: (logoSize + 68) * pulse,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AppColors.accent.withValues(
                                  alpha: (isDark ? 0.28 : 0.20) * pulse,
                                ),
                                AppColors.secondary.withValues(
                                  alpha: (isDark ? 0.14 : 0.08) * pulse,
                                ),
                                Colors.transparent,
                              ],
                              stops: const [0.0, 0.45, 0.80],
                            ),
                          ),
                        ),
                        CustomPaint(
                          size: Size(logoSize + 36, logoSize + 36),
                          painter: _OrbitingGoldArcsPainter(
                            progress: _ambientController.value,
                            accentColor: ringColor,
                          ),
                        ),
                        child!,
                      ],
                    ),
                  );
                },
                child: Hero(
                  tag: 'hunarhub_logo',
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 520),
                    curve: Curves.easeOutCubic,
                    width: logoSize,
                    height: logoSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary,
                      border: Border.all(
                        color: ringColor.withValues(alpha: isDark ? 0.75 : 0.9),
                        width: 2.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accent.withValues(
                            alpha: isDark ? 0.30 : 0.18,
                          ),
                          blurRadius: 34,
                          spreadRadius: 1,
                        ),
                        BoxShadow(
                          color: AppColors.primary.withValues(
                            alpha: isDark ? 0.70 : 0.18,
                          ),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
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
              ),
            ),
          ),
          if (_showWelcome) ...[
            const SizedBox(height: AppSpacing.md),
            FadeTransition(
              opacity: _pillFade,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.35),
                  end: Offset.zero,
                ).animate(_pillFade),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm - 1,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surface.withValues(
                      alpha: isDark ? 0.75 : 0.95,
                    ),
                    borderRadius: BorderRadius.circular(AppRadii.full),
                    border: Border.all(
                      color: ringColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedBuilder(
                        animation: _ambientController,
                        builder: (context, _) {
                          final glow =
                              0.6 +
                              0.4 *
                                  math.sin(
                                    _ambientController.value * math.pi * 4,
                                  );
                          return Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.accent,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.accent.withValues(
                                    alpha: glow,
                                  ),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Text(
                          'HYPERLOCAL HOME SERVICES',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.35,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
            FadeTransition(
              opacity: _logoFade,
              child: RichText(
                text: TextSpan(
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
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
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAnimatedWelcomeSheet(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final hunarColors = context.hunarColors;
    final textTheme = theme.textTheme;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return AnimatedBuilder(
      animation: _welcomeController,
      builder: (context, child) {
        return Opacity(
          opacity: _sheetFade.value,
          child: Transform.translate(
            offset: Offset(0, _sheetSlide.value),
            child: child,
          ),
        );
      },
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenMargin,
          AppSpacing.md - 2,
          AppSpacing.screenMargin,
          AppSpacing.lg + bottomInset,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colorScheme.surface,
              Color.lerp(
                colorScheme.surface,
                theme.scaffoldBackgroundColor,
                isDark ? 0.55 : 0.25,
              )!,
            ],
          ),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadii.xl * 2),
          ),
          border: Border.all(color: hunarColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: isDark ? 0.65 : 0.08),
              blurRadius: 34,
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
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: hunarColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(AppRadii.full),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _stagger(
              start: 0.16,
              end: 0.58,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 3,
                  vertical: AppSpacing.xs + 2,
                ),
                decoration: BoxDecoration(
                  color: hunarColors.accentSoft,
                  borderRadius: BorderRadius.circular(AppRadii.full),
                  border: Border.all(
                    color: hunarColors.goldText.withValues(alpha: 0.40),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_rounded,
                      size: 14,
                      color: hunarColors.goldText,
                    ),
                    const SizedBox(width: AppSpacing.xs + 2),
                    Text(
                      '100% VERIFIED EXPERTS',
                      style: textTheme.labelSmall?.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: hunarColors.goldText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _stagger(
              start: 0.24,
              end: 0.68,
              child: Text(
                'Skilled Hands.\nTrusted Work.',
                style: textTheme.headlineLarge?.copyWith(
                  height: 1.15,
                  letterSpacing: -0.6,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
            _stagger(
              start: 0.34,
              end: 0.78,
              child: Text(
                'Find verified plumbers, electricians, and local pros in your city with upfront price quotes.',
                style: textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _stagger(
              start: 0.44,
              end: 0.86,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 4,
                  vertical: AppSpacing.sm + 4,
                ),
                decoration: BoxDecoration(
                  color: hunarColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(AppRadii.xl),
                  border: Border.all(color: hunarColors.border),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildTrustItem(
                        context,
                        Icons.bolt_rounded,
                        '15-Min Arrival',
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _buildDot(hunarColors),
                      const SizedBox(width: AppSpacing.sm),
                      _buildTrustItem(
                        context,
                        Icons.shield_rounded,
                        'Upfront Quotes',
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _buildDot(hunarColors),
                      const SizedBox(width: AppSpacing.sm),
                      _buildTrustItem(context, Icons.star_rounded, '4.8+ Rated'),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _stagger(
              start: 0.54,
              end: 1.0,
              child: _buildShimmerGoldButton(
                textTheme: textTheme,
                label: 'Get Started',
                onTap: () => _goTo(const LoginScreen(initialSignup: false)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stagger({
    required double start,
    required double end,
    required Widget child,
  }) {
    final curve = CurvedAnimation(
      parent: _welcomeController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.22),
          end: Offset.zero,
        ).animate(curve),
        child: child,
      ),
    );
  }

  Widget _buildTrustItem(BuildContext context, IconData icon, String label) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hunarColors = context.hunarColors;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: hunarColors.goldText),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _buildDot(HunarHubColors hunarColors) {
    return Container(
      width: 3,
      height: 3,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: hunarColors.textMuted.withValues(alpha: 0.7),
      ),
    );
  }

  Widget _buildShimmerGoldButton({
    required TextTheme textTheme,
    required String label,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      height: 54,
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
            color: AppColors.accent.withValues(alpha: 0.30),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedBuilder(
                  animation: _ambientController,
                  builder: (context, _) {
                    final sweep = (_ambientController.value * 2.2) - 0.6;
                    return Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment(sweep - 0.45, -0.5),
                              end: Alignment(sweep + 0.45, 0.5),
                              colors: [
                                AppColors.onPrimary.withValues(alpha: 0.0),
                                AppColors.onPrimary.withValues(alpha: 0.22),
                                AppColors.onPrimary.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: textTheme.labelLarge?.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 19,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrbitingGoldArcsPainter extends CustomPainter {
  final double progress;
  final Color accentColor;
  const _OrbitingGoldArcsPainter({
    required this.progress,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = (size.width / 2) - 2;
    final innerRadius = outerRadius - 9;
    final angle = progress * math.pi * 2;

    final outerRect = Rect.fromCircle(center: center, radius: outerRadius);
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        transform: GradientRotation(angle),
        colors: [
          Colors.transparent,
          AppColors.secondary.withValues(alpha: 0.15),
          accentColor.withValues(alpha: 0.90),
          Colors.transparent,
        ],
        stops: const [0.0, 0.55, 0.86, 1.0],
      ).createShader(outerRect);
    canvas.drawArc(outerRect, angle, math.pi * 1.15, false, outerPaint);

    final innerRect = Rect.fromCircle(center: center, radius: innerRadius);
    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = accentColor.withValues(alpha: 0.28);
    canvas.drawArc(innerRect, -angle * 1.3, math.pi * 0.55, false, innerPaint);
    canvas.drawArc(
      innerRect,
      -angle * 1.3 + math.pi,
      math.pi * 0.42,
      false,
      innerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _OrbitingGoldArcsPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor;
  }
}

class _AmbientParticlesPainter extends CustomPainter {
  final double progress;
  final Color color;
  const _AmbientParticlesPainter({required this.progress, required this.color});

  static const List<_ParticleSpec> _particles = [
    _ParticleSpec(0.14, 0.18, 2.2, 0.20),
    _ParticleSpec(0.84, 0.12, 1.8, 0.18),
    _ParticleSpec(0.28, 0.36, 1.5, 0.14),
    _ParticleSpec(0.76, 0.30, 2.4, 0.22),
    _ParticleSpec(0.12, 0.52, 1.6, 0.12),
    _ParticleSpec(0.88, 0.46, 2.0, 0.16),
    _ParticleSpec(0.45, 0.10, 1.7, 0.15),
    _ParticleSpec(0.62, 0.24, 1.4, 0.13),
    _ParticleSpec(0.32, 0.08, 2.0, 0.17),
    _ParticleSpec(0.68, 0.42, 1.6, 0.14),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < _particles.length; i++) {
      final p = _particles[i];
      final phase = (progress + i * 0.13) % 1.0;
      final driftY = math.sin(phase * math.pi * 2) * 14;
      final driftX = math.cos(phase * math.pi * 2) * 6;
      final twinkle = 0.45 + 0.55 * math.sin(phase * math.pi * 2);

      final offset = Offset(
        p.x * size.width + driftX,
        p.y * size.height + driftY,
      );
      final paint = Paint()
        ..color = color.withValues(alpha: p.opacity * twinkle)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
      canvas.drawCircle(offset, p.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AmbientParticlesPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}

class _ParticleSpec {
  final double x;
  final double y;
  final double radius;
  final double opacity;
  const _ParticleSpec(this.x, this.y, this.radius, this.opacity);
}
