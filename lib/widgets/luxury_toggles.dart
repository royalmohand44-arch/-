import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// Luxury animated pill switch replacing plain SwitchListTile.
class LuxuryToggleTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  const LuxuryToggleTile({
    super.key,
    required this.title,
    this.subtitle,
    required this.icon,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        HapticFeedback.selectionClick();
        onChanged(!value);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: value ? c.main.withValues(alpha: 0.14) : c.soft,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: value ? c.main.withValues(alpha: 0.35) : c.line,
                ),
              ),
              child: Icon(
                icon,
                size: 20,
                color: value ? c.main : c.muted,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: c.text,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: TextStyle(fontSize: 11.5, color: c.muted),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Animated luxury capsule switch
            AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              width: 56,
              height: 32,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: value
                    ? AppGradients.primaryAction(c)
                    : null,
                color: value ? null : c.cardElevated,
                border: Border.all(
                  color: value
                      ? (c.isDark
                          ? TaaaBrand.crystalFallsStart
                          : TaaaBrand.blueSteelStart)
                      : c.line,
                ),
                boxShadow: value
                    ? [
                        BoxShadow(
                          color: (c.isDark
                                  ? TaaaBrand.crystalFallsStart
                                  : TaaaBrand.blueSteelStart)
                              .withValues(alpha: 0.30),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                alignment:
                    value ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: TaaaBrand.blueSteelEnd,
                    boxShadow: [
                      BoxShadow(
                        color: TaaaBrand.deepTrenchStart.withValues(alpha: 0.20),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: Icon(
                      value ? Icons.check_rounded : Icons.close_rounded,
                      key: ValueKey(value),
                      size: 14,
                      color: value
                          ? (c.isDark
                              ? TaaaBrand.deepTrenchStart
                              : TaaaBrand.blueSteelStart)
                          : TaaaBrand.deepTrenchEnd.withValues(alpha: 0.60),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Luxury animated check tile replacing plain CheckboxListTile.
class LuxuryCheckTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool checked;
  final VoidCallback onTap;
  final String? doneLabel;

  const LuxuryCheckTile({
    super.key,
    required this.title,
    this.subtitle,
    required this.checked,
    required this.onTap,
    this.doneLabel,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: checked ? c.soft : (c.isDark ? c.bg.withValues(alpha: 0.4) : c.bg),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: checked ? c.main.withValues(alpha: 0.48) : c.line,
                width: checked ? 1.4 : 1.0,
              ),
              boxShadow: checked
                  ? [
                      BoxShadow(
                        color: c.main.withValues(alpha: c.isDark ? 0.16 : 0.08),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                // Double-ring animated checkmark orb
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: checked
                        ? AppGradients.primaryAction(c)
                        : null,
                    color: checked ? null : c.card,
                    border: Border.all(
                      color: checked ? Colors.transparent : c.line,
                      width: 1.8,
                    ),
                    boxShadow: checked
                        ? [
                            BoxShadow(
                              color: (c.isDark
                                      ? TaaaBrand.crystalFallsStart
                                      : TaaaBrand.blueSteelStart)
                                  .withValues(alpha: 0.32),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
                      child: child,
                    ),
                    child: checked
                        ? Icon(
                            Icons.check_rounded,
                            key: const ValueKey('done'),
                            size: 18,
                            color: c.isDark
                                ? TaaaBrand.deepTrenchStart
                                : TaaaBrand.blueSteelEnd,
                          )
                        : const SizedBox.shrink(key: ValueKey('empty')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: checked ? c.main : c.text,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: TextStyle(fontSize: 12, color: c.muted),
                        ),
                    ],
                  ),
                ),
                if (checked && doneLabel != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: c.gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: c.gold.withValues(alpha: 0.45)),
                    ),
                    child: Text(
                      doneLabel!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: c.gold,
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

/// Luxury glowing completion / alignment badge replacing plain "✓" text.
class LuxuryStatusBadge extends StatelessWidget {
  final String label;
  final bool active;
  final IconData icon;

  const LuxuryStatusBadge({
    super.key,
    required this.label,
    required this.active,
    this.icon = Icons.verified_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        gradient: active
            ? AppGradients.primaryAction(c)
            : null,
        color: active ? null : c.soft,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: active ? Colors.transparent : c.line,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: (c.isDark
                          ? TaaaBrand.crystalFallsStart
                          : TaaaBrand.blueSteelStart)
                      .withValues(alpha: 0.30),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (active) ...[
            Icon(
              icon,
              size: 16,
              color: c.isDark
                  ? TaaaBrand.deepTrenchStart
                  : TaaaBrand.blueSteelEnd,
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: active
                  ? (c.isDark
                      ? TaaaBrand.deepTrenchStart
                      : TaaaBrand.blueSteelEnd)
                  : c.main,
            ),
          ),
        ],
      ),
    );
  }
}
