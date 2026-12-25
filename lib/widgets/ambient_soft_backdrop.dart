import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Unified, GPU-cached diagonal **Deep Trench** backdrop (`#0F2027 → #203A43 → #2C5364`)
/// for dark mode, or serene **Blue Steel** airy mist (`#F4F7F9 → #ECEFF1 → #E4E5E6`)
/// for light mode.
///
/// Wrapped in a [RepaintBoundary] over a `const` [DecoratedBox] so scrolling
/// lists and interactive widgets never trigger expensive backdrop repaints.
class AmbientSoftBackdrop extends StatelessWidget {
  final Widget child;

  const AmbientSoftBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: isDark
              ? AppGradients.deepTrench
              : AppGradients.lightCanvas,
        ),
        child: child,
      ),
    );
  }
}
