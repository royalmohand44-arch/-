import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/luxury_toggles.dart';

class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen>
    with TickerProviderStateMixin {
  final List<String> _phrases = [
    'سبحان الله',
    'الحمد لله',
    'لا إله إلا الله',
    'الله أكبر',
    'أستغفر الله العظيم',
    'لا حول ولا قوة إلا بالله',
  ];
  int _selected = 0;
  bool _pressed = false;
  bool _justCompletedRound = false;

  late final AnimationController _rippleCtrl;
  late final AnimationController _celebrateCtrl;

  @override
  void initState() {
    super.initState();
    _rippleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _celebrateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void dispose() {
    _rippleCtrl.dispose();
    _celebrateCtrl.dispose();
    super.dispose();
  }

  void _increment(int current, int target) {
    final settings = AppServices.of(context).settings;
    final next = current + 1;
    final completedRound = target > 0 && next % target == 0;
    if (completedRound) {
      if (settings.hapticEnabled) HapticFeedback.heavyImpact();
      setState(() => _justCompletedRound = true);
      _celebrateCtrl.forward(from: 0);
      Future.delayed(const Duration(milliseconds: 1400), () {
        if (mounted) setState(() => _justCompletedRound = false);
      });
    } else if (settings.hapticEnabled) {
      HapticFeedback.lightImpact();
    }
    _rippleCtrl.forward(from: 0);
    settings.setTasbih(next);
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppServices.of(context).settings;
    final c = context.appColors;

    return Scaffold(
      appBar: AppBar(title: const Text('السبحة الإلكترونية')),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) {
            final count = settings.tasbihCount;
            final target = settings.tasbihTarget;
            final inRound = target > 0 ? (count % target) : count;
            final rounds = target > 0 ? (count ~/ target) : 0;
            final progress =
                target > 0 ? (inRound == 0 && count > 0 ? 1.0 : inRound / target) : 0.0;
            final beadsCount = target <= 33 ? target : 33;
            final litBeads =
                target > 0 ? ((progress * beadsCount).round().clamp(0, beadsCount)) : 0;

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: List.generate(_phrases.length, (i) {
                        final active = _selected == i;
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: ChoiceChip(
                            selected: active,
                            showCheckmark: false,
                            selectedColor: c.main,
                            backgroundColor: c.card,
                            side: BorderSide(color: active ? c.main : c.line),
                            label: Text(
                              _phrases[i],
                              style: TextStyle(
                                color: active
                                    ? (c.isDark ? c.bg : Colors.white)
                                    : c.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setState(() => _selected = i);
                            },
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      LuxuryStatusBadge(
                        label: rounds > 0
                            ? 'أتممت $rounds ${rounds == 1 ? 'دورة' : 'دورات'}'
                            : 'الدورة الأولى',
                        active: _justCompletedRound || rounds > 0,
                        icon: Icons.auto_awesome_rounded,
                      ),
                    ],
                  ),
                  const Spacer(),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    child: Text(
                      _phrases[_selected],
                      key: ValueKey(_selected),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: c.main,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Interactive 33-bead animated Tasbih ring + Ripple pulse
                  GestureDetector(
                    onTapDown: (_) => setState(() => _pressed = true),
                    onTapCancel: () => setState(() => _pressed = false),
                    onTapUp: (_) => setState(() => _pressed = false),
                    onTap: () => _increment(count, target),
                    child: SizedBox(
                      width: 286,
                      height: 286,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Expanding tap ripple wave
                          AnimatedBuilder(
                            animation: _rippleCtrl,
                            builder: (context, _) {
                              if (_rippleCtrl.value == 0) {
                                return const SizedBox.shrink();
                              }
                              final t = Curves.easeOut.transform(_rippleCtrl.value);
                              return Container(
                                width: 176 + 108 * t,
                                height: 176 + 108 * t,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: (_justCompletedRound ? c.gold : c.main)
                                        .withValues(alpha: (1 - t) * 0.6),
                                    width: 3 * (1 - t) + 0.5,
                                  ),
                                ),
                              );
                            },
                          ),

                          // Golden celebration halo on completing a round
                          AnimatedBuilder(
                            animation: _celebrateCtrl,
                            builder: (context, _) {
                              if (!_justCompletedRound && _celebrateCtrl.value == 0) {
                                return const SizedBox.shrink();
                              }
                              final t = Curves.easeOut.transform(_celebrateCtrl.value);
                              return Opacity(
                                opacity: (1 - t) * 0.85,
                                child: Container(
                                  width: 210 + 70 * t,
                                  height: 210 + 70 * t,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        c.gold.withValues(alpha: 0.45),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),

                          // Rotating luminous bead ring
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0.0, end: count.toDouble()),
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeOutCubic,
                            builder: (context, animCount, _) => CustomPaint(
                              size: const Size(268, 268),
                              painter: _TasbihBeadsPainter(
                                totalBeads: beadsCount,
                                litBeads: litBeads,
                                rotationOffset:
                                    animCount * (2 * math.pi / math.max(1, beadsCount)),
                                activeColor:
                                    _justCompletedRound ? c.gold : c.main,
                                goldColor: c.gold,
                                idleColor: c.isDark
                                    ? const Color(0xFF2B4B43)
                                    : const Color(0xFFD5E1DC),
                              ),
                            ),
                          ),

                          // Central pressable glowing orb
                          AnimatedScale(
                            duration: const Duration(milliseconds: 120),
                            curve: Curves.easeOutBack,
                            scale: _pressed ? 0.92 : 1.0,
                            child: Container(
                              width: 178,
                              height: 178,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  center: const Alignment(0, -0.35),
                                  colors: [
                                    c.card,
                                    _justCompletedRound
                                        ? c.gold.withValues(alpha: 0.16)
                                        : c.soft.withValues(alpha: 0.65),
                                  ],
                                ),
                                border: Border.all(
                                  color: _justCompletedRound
                                      ? c.gold
                                      : c.main.withValues(alpha: 0.35),
                                  width: _justCompletedRound ? 2.4 : 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: (_justCompletedRound ? c.gold : c.main)
                                        .withValues(alpha: _pressed ? 0.32 : 0.16),
                                    blurRadius: _pressed ? 28 : 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 160),
                                    transitionBuilder: (child, anim) =>
                                        FadeTransition(
                                      opacity: anim,
                                      child: ScaleTransition(
                                        scale: anim,
                                        child: child,
                                      ),
                                    ),
                                    child: Text(
                                      '$count',
                                      key: ValueKey(count),
                                      style: TextStyle(
                                        fontSize: 54,
                                        fontWeight: FontWeight.w800,
                                        color: c.text,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures()
                                        ],
                                      ),
                                    ),
                                  ),
                                  Text(
                                    _justCompletedRound
                                        ? 'ما شاء الله! تمّت الدورة'
                                        : 'من $target • اضغط للتسبيح',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _justCompletedRound
                                          ? c.gold
                                          : c.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const Spacer(),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ...[33, 99, 100].map(
                        (t) => ChoiceChip(
                          selected: target == t,
                          showCheckmark: false,
                          selectedColor: c.main,
                          backgroundColor: c.card,
                          side: BorderSide(
                              color: target == t ? c.main : c.line),
                          label: Text(
                            '$t',
                            style: TextStyle(
                              color: target == t
                                  ? (c.isDark ? c.bg : Colors.white)
                                  : c.text,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            settings.setTasbihTarget(t);
                          },
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          settings.setTasbih(0);
                          setState(() => _justCompletedRound = false);
                        },
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('تصفير'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TasbihBeadsPainter extends CustomPainter {
  final int totalBeads;
  final int litBeads;
  final double rotationOffset;
  final Color activeColor;
  final Color goldColor;
  final Color idleColor;

  _TasbihBeadsPainter({
    required this.totalBeads,
    required this.litBeads,
    required this.rotationOffset,
    required this.activeColor,
    required this.goldColor,
    required this.idleColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.445;

    // Delicate connecting cord
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = idleColor.withValues(alpha: 0.7),
    );

    final count = math.max(1, totalBeads);
    for (var i = 0; i < count; i++) {
      final angle = -math.pi / 2 + (i * 2 * math.pi / count) + rotationOffset * 0.15;
      final pt = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      final isLit = i < litBeads;
      final isMarker = i % 11 == 0;
      final r = isMarker ? (isLit ? 6.8 : 5.4) : (isLit ? 5.2 : 3.8);

      if (isLit) {
        canvas.drawCircle(
          pt,
          r + 2.8,
          Paint()..color = (isMarker ? goldColor : activeColor).withValues(alpha: 0.24),
        );
      }

      canvas.drawCircle(
        pt,
        r,
        Paint()
          ..color = isLit
              ? (isMarker ? goldColor : activeColor)
              : idleColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TasbihBeadsPainter old) =>
      old.litBeads != litBeads ||
      old.rotationOffset != rotationOffset ||
      old.activeColor != activeColor;
}
