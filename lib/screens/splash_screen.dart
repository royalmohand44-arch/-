import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'main_shell.dart';

/// Cinematic brand intro matching the new Soft Obsidian + Brushed Champagne Gold identity.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _intro;
  late final AnimationController _ambient;
  late final List<_SplashSpark> _sparks;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2250),
    )..forward();

    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    )..repeat();

    final rng = math.Random(77);
    _sparks = List.generate(
      24,
      (_) => _SplashSpark(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        r: 1.0 + rng.nextDouble() * 2.4,
        phase: rng.nextDouble() * math.pi * 2,
      ),
    );

    _intro.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        Future.delayed(const Duration(milliseconds: 180), _goHome);
      }
    });
  }

  void _goHome() {
    if (_navigated || !mounted) return;
    _navigated = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 520),
        pageBuilder: (_, __, ___) => const MainShell(),
        transitionsBuilder: (_, anim, __, child) {
          final curved = CurvedAnimation(
            parent: anim,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 1.035, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _intro.dispose();
    _ambient.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final starSize = math.min(screen.width, screen.height) * 0.90;

    final logoScale = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.08, 0.54, curve: Curves.easeOutBack),
    );
    final logoFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.04, 0.42, curve: Curves.easeOut),
    );
    final titleSlide = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.32, 0.68, curve: Curves.easeOutCubic),
    );
    final subFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.48, 0.80, curve: Curves.easeOut),
    );
    final barProgress = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.14, 0.96, curve: Curves.easeInOutCubic),
    );

    return Scaffold(
      backgroundColor: const Color(0xFF141518),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _goHome,
        child: SizedBox.expand(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.0, -0.18),
                radius: 1.18,
                stops: [0.0, 0.52, 1.0],
                colors: [
                  Color(0xFF33363E),
                  Color(0xFF1D1F24),
                  Color(0xFF101114),
                ],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              alignment: Alignment.center,
              children: [
                // Ambient drifting golden dust motes + rotating geometric rosette
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_ambient, _intro]),
                    builder: (context, _) {
                      final draw = CurvedAnimation(
                        parent: _intro,
                        curve: const Interval(0.0, 0.72,
                            curve: Curves.easeOutCubic),
                      ).value;
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          CustomPaint(
                            painter: _SplashMotesPainter(
                              t: _ambient.value,
                              fade: draw,
                              sparks: _sparks,
                            ),
                          ),
                          Center(
                            child: Opacity(
                              opacity: 0.22 * draw,
                              child: Transform.rotate(
                                angle: _ambient.value * 2 * math.pi,
                                child: CustomPaint(
                                  size: Size(starSize, starSize),
                                  painter: _ObsidianStarPainter(draw),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),

                // Breathing brushed champagne-gold aura behind new icon
                Positioned.fill(
                  child: Center(
                    child: AnimatedBuilder(
                      animation: _intro,
                      builder: (context, _) {
                        final glow = logoFade.value;
                        final halo = math.min(screen.width * 0.78, 300.0) *
                            (0.75 + 0.25 * glow);
                        return Container(
                          width: halo,
                          height: halo,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                const Color(0xFFE8C57A)
                                    .withValues(alpha: 0.26 * glow),
                                const Color(0xFFE8C57A)
                                    .withValues(alpha: 0.06 * glow),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),

                // Brand icon + Arabic title + subtitle + gleaming filament progress bar
                Positioned.fill(
                  child: SafeArea(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FadeTransition(
                              opacity: logoFade,
                              child: ScaleTransition(
                                scale: logoScale,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(32),
                                    border: Border.all(
                                      color: const Color(0xFFE8C57A)
                                          .withValues(alpha: 0.62),
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFFE8C57A)
                                            .withValues(alpha: 0.26),
                                        blurRadius: 34,
                                        spreadRadius: 3,
                                      ),
                                      BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.55),
                                        blurRadius: 24,
                                        offset: const Offset(0, 12),
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(26),
                                    child: Image.asset(
                                      'assets/images/app_icon.png',
                                      width: 108,
                                      height: 108,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 28),
                            AnimatedBuilder(
                              animation: titleSlide,
                              builder: (context, child) => Opacity(
                                opacity: titleSlide.value,
                                child: Transform.translate(
                                  offset: Offset(0, (1 - titleSlide.value) * 20),
                                  child: child,
                                ),
                              ),
                              child: const Text(
                                'طاعة',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 46,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.4,
                                  color: Color(0xFFE8C57A),
                                  shadows: [
                                    Shadow(
                                      color: Color(0x66E8C57A),
                                      blurRadius: 22,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            FadeTransition(
                              opacity: subFade,
                              child: Text(
                                'سكينة اليوم • قرآن وصلاة وذكر',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.78),
                                ),
                              ),
                            ),
                            const SizedBox(height: 36),
                            // Sleek champagne-gold filament loading bar
                            Container(
                              width: 148,
                              height: 3,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              alignment: Alignment.centerRight,
                              child: AnimatedBuilder(
                                animation: barProgress,
                                builder: (_, __) => FractionallySizedBox(
                                  widthFactor: barProgress.value,
                                  child: Container(
                                    height: 3,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFFD2A64F),
                                          Color(0xFFF6DE9E),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFFE8C57A)
                                              .withValues(alpha: 0.55),
                                          blurRadius: 8,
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
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashSpark {
  final double x;
  final double y;
  final double r;
  final double phase;

  const _SplashSpark({
    required this.x,
    required this.y,
    required this.r,
    required this.phase,
  });
}

class _SplashMotesPainter extends CustomPainter {
  final double t;
  final double fade;
  final List<_SplashSpark> sparks;

  const _SplashMotesPainter({
    required this.t,
    required this.fade,
    required this.sparks,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = true;
    final tau = math.pi * 2;
    for (final s in sparks) {
      final tw = 0.25 + 0.75 * (0.5 + 0.5 * math.sin(t * tau * 3 + s.phase));
      p.color = const Color(0xFFE8C57A).withValues(alpha: tw * 0.36 * fade);
      final dy = ((s.y - t * 0.08) % 1.0 + 1.0) % 1.0 * size.height;
      canvas.drawCircle(Offset(s.x * size.width, dy), s.r, p);
    }
  }

  @override
  bool shouldRepaint(covariant _SplashMotesPainter old) =>
      old.t != t || old.fade != fade;
}

class _ObsidianStarPainter extends CustomPainter {
  final double drawFactor;
  const _ObsidianStarPainter(this.drawFactor);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.44 * (0.85 + 0.15 * drawFactor);

    final gold = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFFE8C57A);

    canvas.drawCircle(center, radius * 1.03, gold);
    canvas.drawCircle(center, radius * 0.72, gold);

    for (var i = 0; i < 2; i++) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(i * math.pi / 4);
      canvas.drawRect(
        Rect.fromCenter(
            center: Offset.zero, width: radius * 1.32, height: radius * 1.32),
        gold,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ObsidianStarPainter old) =>
      old.drawFactor != drawFactor;
}
