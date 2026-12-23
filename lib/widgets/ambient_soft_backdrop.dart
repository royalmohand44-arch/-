import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Soft-light-black gradient backdrop with subtle blurred ambient light orbs
/// so translucent cards and glass surfaces feel rich, calm, and dimensional.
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
            // Top-right warm champagne diffused glow
            Positioned(
              top: -90,
              right: -70,
              child: IgnorePointer(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 72, sigmaY: 72),
                  child: Container(
                    width: 260,
                    height: 260,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFE8C57A).withValues(alpha: 0.14),
                    ),
                  ),
                ),
              ),
            ),
            // Mid-left soft steel-slate diffused veil for light-black depth
            Positioned(
              top: 240,
              left: -110,
              child: IgnorePointer(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 90, sigmaY: 90),
                  child: Container(
                    width: 320,
                    height: 320,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF4A5060).withValues(alpha: 0.24),
                    ),
                  ),
                ),
              ),
            ),
            // Bottom-center gentle charcoal luminance behind floating glass dock
            Positioned(
              bottom: -100,
              left: 40,
              right: 40,
              child: IgnorePointer(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
                  child: Container(
                    height: 240,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(200),
                      color: const Color(0xFF3E424D).withValues(alpha: 0.28),
                    ),
                  ),
                ),
              ),
            ),
          ] else ...[
            Positioned(
              top: -80,
              right: -60,
              child: IgnorePointer(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFE8C57A).withValues(alpha: 0.16),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -70,
              left: -70,
              child: IgnorePointer(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
                  child: Container(
                    width: 260,
                    height: 260,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFB8C0CE).withValues(alpha: 0.24),
                    ),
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
