import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

class NavItemData {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const NavItemData({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// Real bottom inset covering both Android 3-button / gesture bar & iOS Home Indicator.
double systemBottomInset(BuildContext context) {
  final mq = MediaQuery.of(context);
  return math.max(mq.viewPadding.bottom, mq.padding.bottom);
}

/// Real top inset covering status bar & camera cutout / notch.
double systemTopInset(BuildContext context) {
  final mq = MediaQuery.of(context);
  return math.max(mq.viewPadding.top, mq.padding.top);
}

/// Total bottom padding every main tab scroll view should reserve so NO item
/// ever hides beneath the FloatingPillNav, MiniAudioBar, or Android nav buttons.
double navBottomClearance(BuildContext context, {bool hasAudio = false}) {
  final isTablet = MediaQuery.sizeOf(context).width >= 720;
  final sysBottom = systemBottomInset(context);
  if (isTablet) {
    return sysBottom + (hasAudio ? 92.0 : 28.0);
  }
  // liquid glass pill height (66) + bottom gap (10) + breathing space (22) + optional MiniAudioBar (70)
  return sysBottom + 98.0 + (hasAudio ? 70.0 : 0.0);
}

/// Translucent floating bottom navigation capsule with a silky liquid-glass /
/// soft water surface sheen.
class FloatingPillNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<NavItemData> items;

  const FloatingPillNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final bottomInset = systemBottomInset(context);
    final isDark = c.isDark;

    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, bottomInset + 10),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(38),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.12),
              blurRadius: 28,
              spreadRadius: -2,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: Colors.white.withValues(alpha: isDark ? 0.05 : 0.35),
              blurRadius: 6,
              offset: const Offset(0, -1),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(38),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: CustomPaint(
              painter: _WaterGlassSheenPainter(isDark: isDark),
              child: Container(
                height: 66,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(38),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.38, 0.72, 1.0],
                    colors: isDark
                        ? [
                            Colors.white.withValues(alpha: 0.16),
                            const Color(0xFF23262C).withValues(alpha: 0.34),
                            const Color(0xFF1A1B1F).withValues(alpha: 0.42),
                            Colors.white.withValues(alpha: 0.09),
                          ]
                        : [
                            Colors.white.withValues(alpha: 0.56),
                            Colors.white.withValues(alpha: 0.28),
                            const Color(0xFFE2E4E9).withValues(alpha: 0.24),
                            Colors.white.withValues(alpha: 0.46),
                          ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: isDark ? 0.22 : 0.76),
                    width: 1.05,
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final itemWidth = constraints.maxWidth / items.length;
                    return Stack(
                      children: [
                        // Translucent sliding liquid-droplet active pill (RTL-aware)
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          top: 0,
                          bottom: 0,
                          width: itemWidth,
                          right: itemWidth * currentIndex,
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(32),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: isDark
                                    ? [
                                        Colors.white.withValues(alpha: 0.20),
                                        Colors.white.withValues(alpha: 0.07),
                                        Colors.white.withValues(alpha: 0.13),
                                      ]
                                    : [
                                        Colors.white.withValues(alpha: 0.76),
                                        Colors.white.withValues(alpha: 0.34),
                                        Colors.white.withValues(alpha: 0.54),
                                      ],
                              ),
                              border: Border.all(
                                color: Colors.white
                                    .withValues(alpha: isDark ? 0.28 : 0.85),
                                width: 0.9,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                      alpha: isDark ? 0.24 : 0.06),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Row(
                          children: List.generate(items.length, (i) {
                            final active = i == currentIndex;
                            final item = items[i];
                            final activeColor =
                                isDark ? Colors.white : const Color(0xFF1F2126);
                            final inactiveColor = isDark
                                ? Colors.white.withValues(alpha: 0.62)
                                : const Color(0xFF282A30)
                                    .withValues(alpha: 0.62);
                            return Expanded(
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(32),
                                  splashColor:
                                      Colors.white.withValues(alpha: 0.18),
                                  highlightColor: Colors.transparent,
                                  onTap: () {
                                    if (!active) {
                                      HapticFeedback.selectionClick();
                                    }
                                    onTap(i);
                                  },
                                  child: AnimatedScale(
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutBack,
                                    scale: active ? 1.05 : 0.96,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        AnimatedSwitcher(
                                          duration:
                                              const Duration(milliseconds: 200),
                                          transitionBuilder: (child, anim) =>
                                              ScaleTransition(
                                            scale: anim,
                                            child: child,
                                          ),
                                          child: Icon(
                                            active
                                                ? item.activeIcon
                                                : item.icon,
                                            key: ValueKey(
                                                '${item.label}_$active'),
                                            size: 22,
                                            color: active
                                                ? activeColor
                                                : inactiveColor,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        AnimatedDefaultTextStyle(
                                          duration:
                                              const Duration(milliseconds: 200),
                                          style: TextStyle(
                                            fontFamily: 'Tajawal',
                                            fontSize: 10.5,
                                            fontWeight: active
                                                ? FontWeight.w800
                                                : FontWeight.w600,
                                            color: active
                                                ? activeColor
                                                : inactiveColor,
                                          ),
                                          child: Text(
                                            item.label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Delicate liquid-glass water caustic sheen + curved meniscus highlight.
class _WaterGlassSheenPainter extends CustomPainter {
  final bool isDark;

  const _WaterGlassSheenPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(38));
    canvas.save();
    canvas.clipRRect(rrect);

    // Gentle diagonal liquid-water caustic ribbon
    final wavePath = Path()
      ..moveTo(0, size.height * 0.28)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height * 0.04,
        size.width * 0.54,
        size.height * 0.34,
      )
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height * 0.62,
        size.width,
        size.height * 0.20,
      )
      ..lineTo(size.width, 0)
      ..lineTo(0, 0)
      ..close();

    canvas.drawPath(
      wavePath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: isDark ? 0.14 : 0.44),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(rect),
    );

    // Soft curved meniscus specular line hugging the top glass rim
    final rimPath = Path()
      ..moveTo(26, 2.2)
      ..quadraticBezierTo(size.width * 0.5, 4.6, size.width - 26, 2.2);
    canvas.drawPath(
      rimPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: isDark ? 0.34 : 0.90),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(rect),
    );

    // Subtle cool water refraction shimmer near the lower edge
    final lowerGlow = Path()
      ..moveTo(size.width * 0.15, size.height)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.74,
        size.width * 0.85,
        size.height,
      )
      ..close();
    canvas.drawPath(
      lowerGlow,
      Paint()
        ..color = Colors.white.withValues(alpha: isDark ? 0.06 : 0.26)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WaterGlassSheenPainter old) =>
      old.isDark != isDark;
}
