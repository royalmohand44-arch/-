import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rive/rive.dart';

/// Small entrance motion built with Flutter's native animation system.
class TaaaMotionReveal extends StatelessWidget {
  final Widget child;
  final Duration duration;

  const TaaaMotionReveal({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 520),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration,
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - value)),
          child: Transform.scale(
            scale: 0.985 + (0.015 * value),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Loads a bundled Rive file only when it exists. Missing optional artwork
/// stays invisible, so the screen remains usable and fully offline.
class TaaaRiveAsset extends StatelessWidget {
  final String asset;
  final BoxFit fit;

  const TaaaRiveAsset({
    super.key,
    required this.asset,
    this.fit = BoxFit.contain,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ByteData>(
      future: rootBundle.load(asset),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done ||
            !snapshot.hasData) {
          return const SizedBox.shrink();
        }
        return RiveAnimation.asset(asset, fit: fit);
      },
    );
  }
}
