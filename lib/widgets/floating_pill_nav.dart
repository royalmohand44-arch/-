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
  // pill height (84 w/ center medallion) + bottom gap (10) + breathing space (18) + optional MiniAudioBar (70)
  return sysBottom + 112.0 + (hasAudio ? 70.0 : 0.0);
}

class FloatingPillNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<NavItemData> items;
  final int? centerIndex;

  const FloatingPillNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.centerIndex,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final bottomInset = systemBottomInset(context);
    final hasCenter = centerIndex != null &&
        centerIndex! >= 0 &&
        centerIndex! < items.length;
    final isCenterActive = hasCenter && currentIndex == centerIndex;

    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, bottomInset + 10),
      child: SizedBox(
        height: hasCenter ? 84 : 66,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            // Base frosted floating pill bar
            ClipRRect(
              borderRadius: BorderRadius.circular(36),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  height: 66,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  decoration: BoxDecoration(
                    color: c.card.withValues(alpha: c.isDark ? 0.88 : 0.92),
                    borderRadius: BorderRadius.circular(36),
                    border: Border.all(
                      color: c.isDark
                          ? Colors.white.withValues(alpha: 0.12)
                          : c.line.withValues(alpha: 0.95),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black
                            .withValues(alpha: c.isDark ? 0.46 : 0.12),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final itemWidth = constraints.maxWidth / items.length;
                      return Stack(
                        children: [
                          // Sliding active pill indicator for non-center tabs (RTL-aware)
                          if (!isCenterActive)
                            AnimatedPositioned(
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeOutCubic,
                              top: 0,
                              bottom: 0,
                              width: itemWidth,
                              right: itemWidth * currentIndex,
                              child: Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                decoration: BoxDecoration(
                                  color: c.soft,
                                  borderRadius: BorderRadius.circular(30),
                                  border: Border.all(
                                    color: c.main.withValues(
                                        alpha: c.isDark ? 0.30 : 0.18),
                                  ),
                                ),
                              ),
                            ),
                          Row(
                            children: List.generate(items.length, (i) {
                              if (hasCenter && i == centerIndex) {
                                // Leave breathing slot under the raised center medallion
                                return const Expanded(child: SizedBox.shrink());
                              }
                              final active = i == currentIndex;
                              final item = items[i];
                              return Expanded(
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(30),
                                    splashColor: c.main.withValues(alpha: 0.10),
                                    highlightColor: Colors.transparent,
                                    onTap: () {
                                      if (!active) {
                                        HapticFeedback.selectionClick();
                                      }
                                      onTap(i);
                                    },
                                    child: AnimatedScale(
                                      duration:
                                          const Duration(milliseconds: 220),
                                      curve: Curves.easeOutBack,
                                      scale: active ? 1.04 : 0.96,
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          AnimatedSwitcher(
                                            duration: const Duration(
                                                milliseconds: 200),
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
                                              color: active ? c.main : c.muted,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          AnimatedDefaultTextStyle(
                                            duration: const Duration(
                                                milliseconds: 200),
                                            style: TextStyle(
                                              fontFamily: 'Tajawal',
                                              fontSize: 10.5,
                                              fontWeight: active
                                                  ? FontWeight.w800
                                                  : FontWeight.w600,
                                              color: active ? c.main : c.muted,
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

            // Prominent elevated center Home medallion button
            if (hasCenter)
              Positioned(
                top: 0,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (!isCenterActive) {
                      HapticFeedback.mediumImpact();
                    }
                    onTap(centerIndex!);
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedScale(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutBack,
                        scale: isCenterActive ? 1.07 : 0.98,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: isCenterActive
                                  ? const [
                                      Color(0xFF174074),
                                      Color(0xFF0A1D38),
                                    ]
                                  : [
                                      c.isDark
                                          ? const Color(0xFF173152)
                                          : const Color(0xFF163B6B),
                                      c.isDark
                                          ? const Color(0xFF0C1C33)
                                          : const Color(0xFF0B2240),
                                    ],
                            ),
                            border: Border.all(
                              color: isCenterActive
                                  ? const Color(0xFFEFC87B)
                                  : const Color(0xFFEFC87B)
                                      .withValues(alpha: 0.58),
                              width: isCenterActive ? 2.4 : 1.6,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: (isCenterActive
                                        ? const Color(0xFFEFC87B)
                                        : const Color(0xFF0B2240))
                                    .withValues(
                                        alpha: isCenterActive ? 0.36 : 0.32),
                                blurRadius: isCenterActive ? 18 : 12,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Icon(
                            isCenterActive
                                ? items[centerIndex!].activeIcon
                                : items[centerIndex!].icon,
                            size: 27,
                            color: isCenterActive
                                ? const Color(0xFFEFC87B)
                                : Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        items[centerIndex!].label,
                        style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 10.5,
                          fontWeight: isCenterActive
                              ? FontWeight.w800
                              : FontWeight.w700,
                          color: isCenterActive ? c.main : c.muted,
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
