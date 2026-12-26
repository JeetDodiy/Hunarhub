import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../home/home_screen.dart';
import '../login/login_screen.dart';

/// Fully animated HunarHub Splash & Welcome screen.
///
/// Flow:
/// 1. Plays a smooth logo bloom with orbiting gold arcs and drifting ambient
///    particles while checking `SharedPreferences` for an existing session.
/// 2. If `access_token` is already saved, transitions smoothly straight to
///    [HomeScreen].
/// 3. If not logged in, transitions smoothly into the Welcome showcase card
///    matching the HunarHub Urban Monochrome & Gold design.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const Color _bgTop = Color(0xFF111827);
  static const Color _bgMid = Color(0xFF0E131F);
  static const Color _bgBottom = Color(0xFF0B0F17);
  static const Color _sheetTop = Color(0xFF151C2A);
  static const Color _sheetBottom = Color(0xFF101622);
  static const Color _goldLight = Color(0xFFFDE68A);
  static const Color _goldBright = Color(0xFFFBBF24);
  static const Color _goldWarm = Color(0xFFF59E0B);
  static const Color _goldRich = Color(0xFFD97706);
  static const Color _textPrimary = Color(0xFFF8FAFC);
  static const Color _textSecondary = Color(0xFF94A3B8);

  // One-shot logo entrance
  late final AnimationController _introController;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;

  // Continuous ambient loop (orbiting gold arcs, pulsing aura, drifting dust)
  late final AnimationController _ambientController;

  // One-shot reveal of Welcome sheet (only triggered when logged out)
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
      _goTo(const HomeScreen(), durationMs: 460);
    } else {
      setState(() => _showWelcome = true);
      _welcomeController.forward();
    }
  }

  void _goTo(Widget destination, {int durationMs = 520}) {
    if (_navigating) return;
    _navigating = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: Duration(milliseconds: durationMs),
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(opacity: curved, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _bgBottom,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _bgBottom,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_bgTop, _bgMid, _bgBottom],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
          child: Stack(
            children: [
              // Ambient drifting gold dust particles
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _ambientController,
                    builder: (context, _) {
                      return CustomPaint(
                        painter: _AmbientParticlesPainter(
                          progress: _ambientController.value,
                        ),
                      );
                    },
                  ),
                ),
              ),
              SafeArea(
                child: Center(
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
                                _buildAnimatedLogoCenterpiece(),
                                if (_showWelcome) _buildAnimatedWelcomeSheet(),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedLogoCenterpiece() {
    final double logoSize = _showWelcome ? 148 : 168;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 620),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.fromLTRB(
        24,
        _showWelcome ? 42 : 24,
        24,
        _showWelcome ? 24 : 24,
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
                        // Breathing radial amber aura
                        Container(
                          width: (logoSize + 68) * pulse,
                          height: (logoSize + 68) * pulse,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                _goldRich.withValues(alpha: 0.30 * pulse),
                                _goldWarm.withValues(alpha: 0.11 * pulse),
                                Colors.transparent,
                              ],
                              stops: const [0.0, 0.45, 0.80],
                            ),
                          ),
                        ),
                        // Dual orbiting gold shimmer arcs
                        CustomPaint(
                          size: Size(logoSize + 36, logoSize + 36),
                          painter: _OrbitingGoldArcsPainter(
                            progress: _ambientController.value,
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
                      color: Colors.black,
                      border: Border.all(
                        color: _goldWarm.withValues(alpha: 0.65),
                        width: 1.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _goldWarm.withValues(alpha: 0.32),
                          blurRadius: 34,
                          spreadRadius: 1,
                        ),
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.55),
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
            const SizedBox(height: 18),
            FadeTransition(
              opacity: _pillFade,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.35),
                  end: Offset.zero,
                ).animate(_pillFade),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: _goldWarm.withValues(alpha: 0.30),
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
                              gradient: const LinearGradient(
                                colors: [_goldBright, _goldWarm],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _goldBright.withValues(alpha: glow),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'HYPERLOCAL HOME SERVICES',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.35,
                          color: _goldLight.withValues(alpha: 0.92),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            FadeTransition(
              opacity: _logoFade,
              child: RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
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
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAnimatedWelcomeSheet() {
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
        padding: EdgeInsets.fromLTRB(24, 14, 24, 24 + bottomInset),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_sheetTop.withValues(alpha: 0.96), _sheetBottom],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.58),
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
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 22),
            _stagger(
              start: 0.16,
              end: 0.58,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _goldWarm.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _goldWarm.withValues(alpha: 0.34)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified_rounded, size: 14, color: _goldBright),
                    SizedBox(width: 6),
                    Text(
                      '100% VERIFIED EXPERTS',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: _goldBright,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _stagger(
              start: 0.24,
              end: 0.68,
              child: const Text(
                'Skilled Hands.\nTrusted Work.',
                style: TextStyle(
                  fontSize: 31,
                  fontWeight: FontWeight.w800,
                  color: _textPrimary,
                  height: 1.15,
                  letterSpacing: -0.6,
                ),
              ),
            ),
            const SizedBox(height: 12),
            _stagger(
              start: 0.34,
              end: 0.78,
              child: const Text(
                'Find verified plumbers, electricians, and local pros in your city with upfront price quotes.',
                style: TextStyle(
                  fontSize: 14,
                  color: _textSecondary,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 20),
            _stagger(
              start: 0.44,
              end: 0.86,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.07),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildTrustItem(Icons.bolt_rounded, '15-Min Arrival'),
                    _buildDot(),
                    _buildTrustItem(Icons.shield_rounded, 'Upfront Quotes'),
                    _buildDot(),
                    _buildTrustItem(Icons.star_rounded, '4.8+ Rated'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            _stagger(
              start: 0.54,
              end: 0.96,
              child: _buildShimmerGoldButton(
                label: 'Get Started',
                onTap: () => _goTo(const LoginScreen(initialSignup: true)),
              ),
            ),
            const SizedBox(height: 16),
            _stagger(
              start: 0.62,
              end: 1.0,
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Already have an account?',
                      style: TextStyle(fontSize: 13, color: _textSecondary),
                    ),
                    TextButton(
                      onPressed: () =>
                          _goTo(const LoginScreen(initialSignup: false)),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Log In',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _goldBright,
                        ),
                      ),
                    ),
                  ],
                ),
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

  Widget _buildTrustItem(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: _goldBright),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: _textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildDot() {
    return Container(
      width: 3,
      height: 3,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _textSecondary.withValues(alpha: 0.45),
      ),
    );
  }

  Widget _buildShimmerGoldButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      height: 54,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          colors: [_goldBright, _goldWarm],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        boxShadow: [
          BoxShadow(
            color: _goldWarm.withValues(alpha: 0.34),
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
                // Periodic soft light sweep across the button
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
                                Colors.white.withValues(alpha: 0.0),
                                Colors.white.withValues(alpha: 0.24),
                                Colors.white.withValues(alpha: 0.0),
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
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F141F),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 19,
                      color: Color(0xFF0F141F),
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

/// Paints dual counter-rotating brushed-gold sweep arcs around the logo.
class _OrbitingGoldArcsPainter extends CustomPainter {
  final double progress;
  const _OrbitingGoldArcsPainter({required this.progress});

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
          const Color(0xFFF59E0B).withValues(alpha: 0.05),
          const Color(0xFFFBBF24).withValues(alpha: 0.85),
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
      ..color = const Color(0xFFFDE68A).withValues(alpha: 0.24);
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
    return oldDelegate.progress != progress;
  }
}

/// Paints subtle drifting golden dust particles in the background.
class _AmbientParticlesPainter extends CustomPainter {
  final double progress;
  const _AmbientParticlesPainter({required this.progress});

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

      final offset = Offset(p.x * size.width + driftX, p.y * size.height + driftY);
      final paint = Paint()
        ..color = const Color(0xFFFBBF24).withValues(alpha: p.opacity * twinkle)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
      canvas.drawCircle(offset, p.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AmbientParticlesPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _ParticleSpec {
  final double x;
  final double y;
  final double radius;
  final double opacity;
  const _ParticleSpec(this.x, this.y, this.radius, this.opacity);
}
