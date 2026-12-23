import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Ultra-lightweight soft-light-black gradient backdrop using pure GPU radial
/// gradients (zero ImageFilter blur passes) for locked 60/120fps smoothness.
class AmbientSoftBackdrop extends StatelessWidget {
  final Widget child;

  const AmbientSoftBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: AppGradients.scaffold(c)),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (c.isDark) ...[
            // Top-right subtle champagne atmospheric fade (pure gradient — 0ms blur cost)
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.88, -0.82),
                    radius: 0.72,
                    colors: [
                      Color(0x1EE8C57A),
                      Color(0x08E8C57A),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // Mid-left soft steel-slate lift for smooth light-black depth
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(-0.92, -0.10),
                    radius: 0.90,
                    colors: [
                      Color(0x364A5060),
                      Color(0x124A5060),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ] else ...[
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.85, -0.82),
                    radius: 0.70,
                    colors: [
                      Color(0x1CE8C57A),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ],
          child,
        ],
      ),
    );
  }
}
