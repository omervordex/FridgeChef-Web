import 'dart:math' as math;

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_strings.dart';
import '../router/app_router.dart';
import '../services/auth_service.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_illustrations.dart';

/// Opening screen: brand reveal + bootstrap, then auth routing.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _reveal;
  late final AnimationController _ambient;
  late final AnimationController _progressPulse;

  late final Animation<double> _markFade;
  late final Animation<double> _markScale;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _tagFade;
  late final Animation<double> _footerFade;

  bool _ready = false;
  bool _bootstrapping = true;
  String? _error;

  @override
  void initState() {
    super.initState();

    _reveal = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    );
    _progressPulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _markFade = CurvedAnimation(
      parent: _reveal,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );
    _markScale = Tween<double>(begin: 0.72, end: 1).animate(
      CurvedAnimation(
        parent: _reveal,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutBack),
      ),
    );
    _titleFade = CurvedAnimation(
      parent: _reveal,
      curve: const Interval(0.28, 0.7, curve: Curves.easeOut),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.28),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _reveal,
        curve: const Interval(0.28, 0.72, curve: Curves.easeOutCubic),
      ),
    );
    _tagFade = CurvedAnimation(
      parent: _reveal,
      curve: const Interval(0.48, 0.88, curve: Curves.easeOut),
    );
    _footerFade = CurvedAnimation(
      parent: _reveal,
      curve: const Interval(0.62, 1.0, curve: Curves.easeOut),
    );

    _bootstrap();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduce(context)) {
      _reveal.value = 1;
      _ambient.stop();
      _progressPulse.stop();
      _ambient.value = 0.5;
      _progressPulse.value = 0.5;
      return;
    }
    if (_reveal.status == AnimationStatus.dismissed) {
      _reveal.forward();
    }
    if (!_ambient.isAnimating) _ambient.repeat(reverse: true);
    if (!_progressPulse.isAnimating) _progressPulse.repeat(reverse: true);
  }

  Future<void> _bootstrap() async {
    setState(() {
      _bootstrapping = true;
      _error = null;
      _ready = false;
    });

    try {
      Firebase.app();
      // Let the brand animation breathe before navigating away.
      await Future.wait([
        Future<void>.delayed(const Duration(milliseconds: 1650)),
        AuthService.instance.ensureInitialized(),
      ]);

      if (!mounted) return;
      setState(() {
        _ready = true;
        _bootstrapping = false;
      });

      await Future<void>.delayed(const Duration(milliseconds: 280));
      if (!mounted) return;

      final loggedIn = AuthService.instance.currentAppUser != null;
      final from = GoRouterState.of(context).uri.queryParameters['from'];
      final next = await resolveStartLocation(loggedIn: loggedIn, from: from);
      if (!mounted) return;
      context.go(next, extra: loggedIn);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _bootstrapping = false;
        _ready = false;
        _error = e.toString();
      });
    }
  }

  @override
  void dispose() {
    _reveal.dispose();
    _ambient.dispose();
    _progressPulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final textTheme = Theme.of(context).textTheme;
    final bottom = MediaQuery.paddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedBuilder(
              animation: _ambient,
              builder: (context, _) {
                return CustomPaint(
                  painter: _SplashBackdropPainter(t: _ambient.value),
                );
              },
            ),
            SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(28, 24, 28, 28 + bottom * 0.2),
                child: Column(
                  children: [
                    const Spacer(flex: 3),
                    FadeTransition(
                      opacity: _markFade,
                      child: ScaleTransition(
                        scale: _markScale,
                        child: AnimatedBuilder(
                          animation: _ambient,
                          builder: (context, child) {
                            final lift = math.sin(_ambient.value * math.pi) * 6;
                            return Transform.translate(
                              offset: Offset(0, -lift),
                              child: child,
                            );
                          },
                          child: const _SplashMark(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 36),
                    FadeTransition(
                      opacity: _titleFade,
                      child: SlideTransition(
                        position: _titleSlide,
                        child: Text(
                          s.appName,
                          textAlign: TextAlign.center,
                          style: textTheme.displaySmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1.2,
                            height: 1.05,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FadeTransition(
                      opacity: _tagFade,
                      child: Text(
                        s.tagline,
                        textAlign: TextAlign.center,
                        style: textTheme.titleMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    const Spacer(flex: 4),
                    FadeTransition(
                      opacity: _footerFade,
                      child: _SplashFooter(
                        preparing: s.preparingKitchen,
                        retryLabel: s.splashRetry,
                        failedLabel: s.firebaseFailed,
                        bootstrapping: _bootstrapping,
                        ready: _ready,
                        error: _error,
                        pulse: _progressPulse,
                        onRetry: _bootstrap,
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
}

class _SplashMark extends StatelessWidget {
  const _SplashMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 148,
      height: 148,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.28),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.herbDeep.withValues(alpha: 0.35),
            blurRadius: 36,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 112,
          height: 112,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.96),
          ),
          child: const Center(
            child: BrandMark(size: 78),
          ),
        ),
      ),
    );
  }
}

class _SplashFooter extends StatelessWidget {
  const _SplashFooter({
    required this.preparing,
    required this.retryLabel,
    required this.failedLabel,
    required this.bootstrapping,
    required this.ready,
    required this.error,
    required this.pulse,
    required this.onRetry,
  });

  final String preparing;
  final String retryLabel;
  final String failedLabel;
  final bool bootstrapping;
  final bool ready;
  final String? error;
  final Animation<double> pulse;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (error != null) {
      return Column(
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: Colors.white.withValues(alpha: 0.95),
            size: 28,
          ),
          const SizedBox(height: 10),
          Text(
            failedLabel,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.92),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.tonal(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              foregroundColor: AppTheme.herbDeep,
              backgroundColor: Colors.white.withValues(alpha: 0.92),
            ),
            child: Text(retryLabel),
          ),
        ],
      );
    }

    return Column(
      children: [
        AnimatedBuilder(
          animation: pulse,
          builder: (context, _) {
            final soft = 0.45 + (pulse.value * 0.55);
            return ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                width: 148,
                height: 3.5,
                child: LinearProgressIndicator(
                  value: ready ? 1 : null,
                  backgroundColor: Colors.white.withValues(alpha: 0.18),
                  color: Colors.white.withValues(alpha: soft),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        AnimatedOpacity(
          opacity: bootstrapping || ready ? 1 : 0,
          duration: const Duration(milliseconds: 220),
          child: Text(
            preparing,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.78),
              fontWeight: FontWeight.w500,
              letterSpacing: 0.15,
            ),
          ),
        ),
      ],
    );
  }
}

class _SplashBackdropPainter extends CustomPainter {
  _SplashBackdropPainter({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shift = (t - 0.5) * 28;

    final bg = Paint()
      ..shader = LinearGradient(
        begin: Alignment(-0.9 + t * 0.15, -1),
        end: Alignment(0.8, 1.05),
        colors: const [
          Color(0xFF0F3A28),
          AppTheme.herbDeep,
          AppTheme.herb,
          Color(0xFF2A7A55),
        ],
        stops: const [0.0, 0.32, 0.72, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    // Soft citrus wash in the lower corner — kitchen warmth without clutter.
    final wash = Paint()
      ..shader = RadialGradient(
        center: Alignment(0.85, 0.95),
        radius: 0.85,
        colors: [
          AppTheme.citrus.withValues(alpha: 0.28),
          AppTheme.citrus.withValues(alpha: 0.0),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, wash);

    void orb(Offset c, double r, Color color) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.22),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r));
      canvas.drawCircle(c, r, paint);
    }

    orb(
      Offset(size.width * 0.18 + shift, size.height * 0.22),
      size.shortestSide * 0.42,
      Colors.white,
    );
    orb(
      Offset(size.width * 0.88 - shift * 0.6, size.height * 0.38),
      size.shortestSide * 0.34,
      const Color(0xFF8ED4B0),
    );
    orb(
      Offset(size.width * 0.3, size.height * 0.78 - shift * 0.4),
      size.shortestSide * 0.38,
      AppTheme.citrus,
    );

    // Quiet leaf silhouettes for atmosphere.
    final leaf = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;
    _drawLeaf(
      canvas,
      leaf,
      Offset(size.width * 0.12, size.height * 0.62 + shift * 0.3),
      size.shortestSide * 0.16,
      -0.55,
    );
    _drawLeaf(
      canvas,
      leaf,
      Offset(size.width * 0.82, size.height * 0.18 - shift * 0.2),
      size.shortestSide * 0.12,
      0.9,
    );
  }

  void _drawLeaf(
    Canvas canvas,
    Paint paint,
    Offset center,
    double length,
    double angle,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(0, -length)
      ..quadraticBezierTo(length * 0.55, -length * 0.2, 0, length)
      ..quadraticBezierTo(-length * 0.55, -length * 0.2, 0, -length)
      ..close();
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SplashBackdropPainter oldDelegate) =>
      oldDelegate.t != t;
}
