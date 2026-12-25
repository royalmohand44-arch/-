import 'dart:math' as math;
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
  return sysBottom + 96.0 + (hasAudio ? 68.0 : 0.0);
}

/// Clean, zero-lag floating navigation pill bar.
/// No BackdropFilter blur, no AnimationControllers, no CustomPainter shader overhead —
/// instant crisp tab response at full refresh rate.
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
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: isDark
              ? TaaaBrand.deepTrenchStart.withValues(alpha: 0.88)
              : TaaaBrand.lightCard.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: c.line,
            width: 0.9,
          ),
          boxShadow: [
            BoxShadow(
              color: TaaaBrand.deepTrenchStart
                  .withValues(alpha: isDark ? 0.42 : 0.14),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: List.generate(items.length, (i) {
            final item = items[i];
            final active = i == currentIndex;
            final fg = active
                ? (isDark
                    ? TaaaBrand.deepTrenchStart
                    : TaaaBrand.blueSteelEnd)
                : c.muted;

            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (!active) {
                    HapticFeedback.selectionClick();
                    onTap(i);
                  }
                },
                child: Container(
                  height: double.infinity,
                  decoration: BoxDecoration(
                    gradient: active
                        ? (isDark
                            ? AppGradients.crystalFalls
                            : AppGradients.primaryAction(c))
                        : null,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        active ? item.activeIcon : item.icon,
                        size: 21,
                        color: fg,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.2,
                          fontWeight:
                              active ? FontWeight.w800 : FontWeight.w600,
                          color: fg,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
