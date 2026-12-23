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
  // liquid glass dock (68) + bottom gap (10) + breathing space (22) + optional MiniAudioBar (70)
  return sysBottom + 100.0 + (hasAudio ? 70.0 : 0.0);
}

/// Apple Liquid Glass inspired floating navigation dock with:
/// - Deep frosted refraction blur + soft chromatic glass rim
/// - Interactive drag-scrubbing: slide your finger smoothly across the dock
/// - Elastic magnifying liquid-droplet lens that stretches mid-flight
/// - Live water-caustic ripple shimmer triggered on every tab transition
class FloatingPillNav extends StatefulWidget {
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
  State<FloatingPillNav> createState() => _FloatingPillNavState();
}

class _FloatingPillNavState extends State<FloatingPillNav>
    with TickerProviderStateMixin {
  late final AnimationController _lensCtrl;
  late final AnimationController _rippleCtrl;

  /// Fractional RTL tab position (0.0 .. items.length - 1) measured from the RIGHT edge.
  double _fromPos = 0.0;
  double _toPos = 0.0;
  double _lensPos = 0.0;
  bool _isDragging = false;
  int _lastHapticIdx = 0;

  @override
  void initState() {
    super.initState();
    _fromPos = widget.currentIndex.toDouble();
    _toPos = widget.currentIndex.toDouble();
    _lensPos = widget.currentIndex.toDouble();
    _lastHapticIdx = widget.currentIndex;

    _lensCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    )..addListener(() {
        if (!_isDragging) {
          final eased = Curves.easeOutBack.transform(_lensCtrl.value);
          setState(() {
            _lensPos = lerpDouble(_fromPos, _toPos, eased) ?? _toPos;
          });
        }
      });

    _rippleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    )..addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(covariant FloatingPillNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex && !_isDragging) {
      _animateLensTo(widget.currentIndex.toDouble());
    }
  }

  @override
  void dispose() {
    _lensCtrl.dispose();
    _rippleCtrl.dispose();
    super.dispose();
  }

  void _animateLensTo(double target) {
    _fromPos = _lensPos;
    _toPos = target;
    _lensCtrl.forward(from: 0.0);
    _rippleCtrl.forward(from: 0.0);
  }

  int _indexFromLocalX(double localX, double width) {
    final count = widget.items.length;
    final fromRight = (width - localX).clamp(0.0, width);
    final raw = (fromRight / (width / count)).floor();
    return raw.clamp(0, count - 1);
  }

  double _posFromLocalX(double localX, double width) {
    final count = widget.items.length;
    final itemW = width / count;
    final fromRight = (width - localX - itemW * 0.5).clamp(0.0, width - itemW);
    return (fromRight / itemW).clamp(0.0, (count - 1).toDouble());
  }

  void _onDragStart(DragStartDetails details, double width) {
    _isDragging = true;
    _lensCtrl.stop();
    _rippleCtrl.forward(from: 0.0);
    final pos = _posFromLocalX(details.localPosition.dx, width);
    setState(() => _lensPos = pos);
    _lastHapticIdx = _indexFromLocalX(details.localPosition.dx, width);
  }

  void _onDragUpdate(DragUpdateDetails details, double width) {
    final pos = _posFromLocalX(details.localPosition.dx, width);
    final idx = _indexFromLocalX(details.localPosition.dx, width);
    if (idx != _lastHapticIdx) {
      _lastHapticIdx = idx;
      HapticFeedback.selectionClick();
    }
    setState(() => _lensPos = pos);
  }

  void _onDragEnd(DragEndDetails details, double width) {
    _isDragging = false;
    final snapped = _lensPos.round().clamp(0, widget.items.length - 1);
    _animateLensTo(snapped.toDouble());
    if (snapped != widget.currentIndex) {
      HapticFeedback.lightImpact();
      widget.onTap(snapped);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final bottomInset = systemBottomInset(context);
    final isDark = c.isDark;
    final count = widget.items.length;

    // Fluid elastic stretch & optical lift while dragging or transitioning
    final flightPhase = _isDragging
        ? 1.0
        : math.sin(_lensCtrl.value.clamp(0.0, 1.0) * math.pi);
    final travelDist = (_toPos - _fromPos).abs().clamp(0.0, 2.5);
    final stretchX =
        _isDragging ? 1.14 : (1.0 + flightPhase * (0.10 + travelDist * 0.06));
    final liftY = _isDragging ? 1.10 : (1.0 + flightPhase * 0.06);

    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, bottomInset + 10),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(40),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.14),
              blurRadius: 32,
              spreadRadius: -3,
              offset: const Offset(0, 14),
            ),
            BoxShadow(
              color: Colors.white.withValues(alpha: isDark ? 0.06 : 0.42),
              blurRadius: 8,
              offset: const Offset(0, -1),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(40),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
            child: CustomPaint(
              painter: _LiquidGlassDockPainter(
                isDark: isDark,
                ripple: _rippleCtrl.value,
                lensFraction:
                    count > 1 ? 1.0 - ((_lensPos + 0.5) / count) : 0.5,
              ),
              child: Container(
                height: 68,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(40),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.34, 0.72, 1.0],
                    colors: isDark
                        ? [
                            Colors.white.withValues(alpha: 0.18),
                            const Color(0xFF23262C).withValues(alpha: 0.32),
                            const Color(0xFF191B20).withValues(alpha: 0.40),
                            Colors.white.withValues(alpha: 0.11),
                          ]
                        : [
                            Colors.white.withValues(alpha: 0.62),
                            Colors.white.withValues(alpha: 0.28),
                            const Color(0xFFE5EAF0).withValues(alpha: 0.24),
                            Colors.white.withValues(alpha: 0.50),
                          ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: isDark ? 0.26 : 0.80),
                    width: 1.05,
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final dockW = constraints.maxWidth;
                    final itemW = dockW / count;
                    final clampedPos =
                        _lensPos.clamp(0.0, (count - 1).toDouble());

                    return GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onHorizontalDragStart: (d) => _onDragStart(d, dockW),
                      onHorizontalDragUpdate: (d) => _onDragUpdate(d, dockW),
                      onHorizontalDragEnd: (d) => _onDragEnd(d, dockW),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // Elastic magnifying Liquid Glass droplet lens (RTL-aware)
                          Positioned(
                            top: 0,
                            bottom: 0,
                            width: itemW,
                            right: itemW * clampedPos,
                            child: Transform.scale(
                              scaleX: stretchX,
                              scaleY: liftY,
                              child: Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(34),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: isDark
                                        ? [
                                            Colors.white
                                                .withValues(alpha: 0.28),
                                            const Color(0xFFE8C57A)
                                                .withValues(alpha: 0.12),
                                            Colors.white
                                                .withValues(alpha: 0.10),
                                            Colors.white
                                                .withValues(alpha: 0.20),
                                          ]
                                        : [
                                            Colors.white
                                                .withValues(alpha: 0.90),
                                            const Color(0xFFF6E7C4)
                                                .withValues(alpha: 0.36),
                                            Colors.white
                                                .withValues(alpha: 0.42),
                                            Colors.white
                                                .withValues(alpha: 0.78),
                                          ],
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withValues(
                                        alpha: isDark ? 0.38 : 0.92),
                                    width: 1.0,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                          alpha: isDark ? 0.28 : 0.08),
                                      blurRadius: _isDragging ? 18 : 12,
                                      offset: const Offset(0, 5),
                                    ),
                                    if (_isDragging)
                                      BoxShadow(
                                        color: const Color(0xFFE8C57A)
                                            .withValues(alpha: 0.22),
                                        blurRadius: 14,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Icons with subtle real-time optical magnification under the lens
                          Row(
                            children: List.generate(count, (i) {
                              final dist = (clampedPos - i).abs();
                              final lensFocus = (1.0 - dist).clamp(0.0, 1.0);
                              final active = i == widget.currentIndex;
                              final item = widget.items[i];
                              final baseColor = isDark
                                  ? Colors.white.withValues(alpha: 0.60)
                                  : const Color(0xFF282A30)
                                      .withValues(alpha: 0.60);
                              final peakColor = isDark
                                  ? Colors.white
                                  : const Color(0xFF17181C);
                              final fg = Color.lerp(
                                  baseColor, peakColor, lensFocus)!;

                              return Expanded(
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(34),
                                    splashColor: Colors.transparent,
                                    highlightColor: Colors.transparent,
                                    onTap: () {
                                      if (!active) {
                                        HapticFeedback.selectionClick();
                                        _animateLensTo(i.toDouble());
                                      } else {
                                        _rippleCtrl.forward(from: 0.0);
                                      }
                                      widget.onTap(i);
                                    },
                                    child: Transform.scale(
                                      scale: 0.96 + lensFocus * 0.14,
                                      child: Transform.translate(
                                        offset: Offset(0, -lensFocus * 1.6),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              lensFocus > 0.5
                                                  ? item.activeIcon
                                                  : item.icon,
                                              size: 22.5,
                                              color: fg,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              item.label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontFamily: 'Tajawal',
                                                fontSize: 10.5,
                                                fontWeight: lensFocus > 0.5
                                                    ? FontWeight.w800
                                                    : FontWeight.w600,
                                                color: fg,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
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

/// Optical Liquid Glass refraction painter:
/// - Smooth flowing caustic wave across the top glass surface
/// - Interactive expanding water ripple ring beneath the active lens
/// - Subtle iridescent top specular meniscus hairline
class _LiquidGlassDockPainter extends CustomPainter {
  final bool isDark;
  final double ripple;
  final double lensFraction;

  const _LiquidGlassDockPainter({
    required this.isDark,
    required this.ripple,
    required this.lensFraction,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(40));
    canvas.save();
    canvas.clipRRect(rrect);

    // 1. Flowing soft water caustic ribbon
    final wavePath = Path()
      ..moveTo(0, size.height * 0.28)
      ..quadraticBezierTo(
        size.width * 0.26,
        size.height * 0.03,
        size.width * 0.52,
        size.height * 0.34,
      )
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height * 0.62,
        size.width,
        size.height * 0.18,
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
            Colors.white.withValues(alpha: isDark ? 0.16 : 0.46),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(rect),
    );

    // 2. Interactive expanding optical ripple emanating from the active lens
    if (ripple > 0.01 && ripple < 0.99) {
      final rx = size.width * lensFraction;
      final ry = size.height * 0.5;
      final fade = (1.0 - ripple).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(rx, ry),
        14.0 + ripple * size.width * 0.34,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 * fade + 0.5
          ..color = (isDark
                  ? const Color(0xFFE8C57A)
                  : Colors.white)
              .withValues(alpha: fade * (isDark ? 0.34 : 0.72)),
      );
    }

    // 3. Delicate iridescent curved meniscus highlight along the upper glass lip
    final rimPath = Path()
      ..moveTo(28, 2.0)
      ..quadraticBezierTo(size.width * 0.5, 4.8, size.width - 28, 2.0);
    canvas.drawPath(
      rimPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.45
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.0),
            const Color(0xFFD8ECFF).withValues(alpha: isDark ? 0.28 : 0.65),
            Colors.white.withValues(alpha: isDark ? 0.42 : 0.95),
            const Color(0xFFF6DFAB).withValues(alpha: isDark ? 0.32 : 0.65),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(rect),
    );

    // 4. Lower internal glass reflection glow
    final lowerGlow = Path()
      ..moveTo(size.width * 0.14, size.height)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.72,
        size.width * 0.86,
        size.height,
      )
      ..close();
    canvas.drawPath(
      lowerGlow,
      Paint()
        ..color = Colors.white.withValues(alpha: isDark ? 0.06 : 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassDockPainter old) =>
      old.isDark != isDark ||
      old.ripple != ripple ||
      old.lensFraction != lensFraction;
}
