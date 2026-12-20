import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'main_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _intro;
  late final AnimationController _rotate;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward();

    _rotate = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 26),
    )..repeat();

    _intro.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        Future.delayed(const Duration(milliseconds: 220), _goHome);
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
              scale: Tween<double>(begin: 1.03, end: 1.0).animate(curved),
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
    _rotate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logoScale = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.08, 0.52, curve: Curves.easeOutBack),
    );
    final logoFade = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.05, 0.42, curve: Curves.easeOut),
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
      curve: const Interval(0.15, 0.96, curve: Curves.easeInOutCubic),
    );

    return GestureDetector(
      onTap: _goHome,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.18),
              radius: 1.15,
              colors: [
                Color(0xFF0A6C56),
                Color(0xFF073A30),
                Color(0xFF051A16),
              ],
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Rotating Islamic geometric 8-point star mandala
              AnimatedBuilder(
                animation: Listenable.merge([_rotate, _intro]),
                builder: (context, _) {
                  final drawFactor = CurvedAnimation(
                    parent: _intro,
                    curve: const Interval(0.0, 0.72, curve: Curves.easeOutCubic),
                  ).value;
                  return Opacity(
                    opacity: 0.22 * drawFactor,
                    child: Transform.rotate(
                      angle: _rotate.value * 2 * math.pi,
                      child: CustomPaint(
                        size: const Size(360, 360),
                        painter: _IslamicStarPainter(drawFactor),
                      ),
                    ),
                  );
                },
              ),

              // Breathing golden halo behind emblem
              AnimatedBuilder(
                animation: _intro,
                builder: (context, _) {
                  final glow = logoFade.value;
                  return Container(
                    width: 220 * (0.75 + 0.25 * glow),
                    height: 220 * (0.75 + 0.25 * glow),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFFEFC87B).withValues(alpha: 0.28 * glow),
                          const Color(0xFF70DCBA).withValues(alpha: 0.10 * glow),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  );
                },
              ),

              // Main brand emblem + Arabic calligraphy title
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FadeTransition(
                    opacity: logoFade,
                    child: ScaleTransition(
                      scale: logoScale,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFEFC87B).withValues(alpha: 0.65),
                            width: 1.8,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFEFC87B)
                                  .withValues(alpha: 0.28),
                              blurRadius: 34,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/app_icon.png',
                            width: 96,
                            height: 96,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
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
                      style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 44,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: Color(0xFFEFC87B),
                        shadows: [
                          Shadow(
                            color: Color(0x66EFC87B),
                            blurRadius: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FadeTransition(
                    opacity: subFade,
                    child: Text(
                      'رفيقك اليومي للقرآن والصلاة والذكر',
                      style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.84),
                      ),
                    ),
                  ),
                  const SizedBox(height: 36),
                  AnimatedBuilder(
                    animation: barProgress,
                    builder: (context, _) => Container(
                      width: 132,
                      height: 3,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        widthFactor: barProgress.value.clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFF70DCBA),
                                Color(0xFFEFC87B),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Crisp geometric Rub-el-Hizb (8-pointed Islamic star) + outer rings painter.
class _IslamicStarPainter extends CustomPainter {
  final double progress;

  _IslamicStarPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final rOuter = size.width * 0.44 * (0.85 + 0.15 * progress);
    final rInner = size.width * 0.31 * (0.85 + 0.15 * progress);

    final goldPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFFEFC87B);

    final mintPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = const Color(0xFF70DCBA);

    // Outer double circle
    canvas.drawCircle(center, rOuter, goldPaint);
    canvas.drawCircle(center, rOuter * 0.90, mintPaint);

    // Two overlapping rotated squares (classic Islamic Rub-el-Hizb)
    for (final angle in [0.0, math.pi / 4]) {
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final a = angle + i * (math.pi / 2);
        final pt = Offset(
          center.dx + math.cos(a) * rInner,
          center.dy + math.sin(a) * rInner,
        );
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, goldPaint);
    }

    // 16 subtle radial star dots
    final dotPaint = Paint()..color = const Color(0xFFEFC87B);
    for (var i = 0; i < 16; i++) {
      final a = i * (2 * math.pi / 16);
      final pt = Offset(
        center.dx + math.cos(a) * (rOuter * 0.95),
        center.dy + math.sin(a) * (rOuter * 0.95),
      );
      canvas.drawCircle(pt, i.isEven ? 2.6 : 1.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _IslamicStarPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
