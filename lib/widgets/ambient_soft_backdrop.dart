import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Ultra-lightweight Sapphire & Deep Navy gradient backdrop using pure GPU
/// radial gradients (zero ImageFilter blur passes) for silky 60/120fps scrolling.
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
            // Top-right serene Sapphire glow over Deep Navy
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.88, -0.82),
                    radius: 0.78,
                    colors: [
                      Color(0x661B3A73),
                      Color(0x221B3A73),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // Mid-left soft silver atmospheric veil
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(-0.92, -0.10),
                    radius: 0.85,
                    colors: [
                      Color(0x16B9BFCB),
                      Color(0x06B9BFCB),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ] else ...[
            // Light mode subtle Sapphire corner wash over Soft Sky
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.85, -0.82),
                    radius: 0.75,
                    colors: [
                      Color(0x1C1B3A73),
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
