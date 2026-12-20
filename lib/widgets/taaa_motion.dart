import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rive/rive.dart';

/// One-shot entrance motion. Respects the system's reduced-motion preference.
class TaaaMotionReveal extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final Duration delay;
  final double distance;

  const TaaaMotionReveal({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 460),
    this.delay = Duration.zero,
    this.distance = 12,
  });

  @override
  State<TaaaMotionReveal> createState() => _TaaaMotionRevealState();
}

class _TaaaMotionRevealState extends State<TaaaMotionReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<Offset> _slide;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _configureAnimations();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (widget.delay > Duration.zero) {
        await Future<void>.delayed(widget.delay);
      }
      if (mounted && !_reduceMotion) _controller.forward();
    });
  }

  bool _reduceMotion = false;

  void _configureAnimations() {
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = curve;
    _slide = Tween<Offset>(
      begin: Offset(0, widget.distance / 100),
      end: Offset.zero,
    ).animate(curve);
    _scale = Tween<double>(begin: 0.985, end: 1).animate(curve);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion) _controller.value = 1;
  }

  @override
  void didUpdateWidget(covariant TaaaMotionReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration ||
        oldWidget.distance != widget.distance) {
      _controller.duration = widget.duration;
      _configureAnimations();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: ScaleTransition(scale: _scale, child: widget.child),
      ),
    );
  }
}

/// Adds a restrained tactile press response without taking over child gestures.
class TaaaPressScale extends StatefulWidget {
  final Widget child;
  final double pressedScale;
  final Duration duration;

  const TaaaPressScale({
    super.key,
    required this.child,
    this.pressedScale = 0.985,
    this.duration = const Duration(milliseconds: 130),
  });

  @override
  State<TaaaPressScale> createState() => _TaaaPressScaleState();
}

class _TaaaPressScaleState extends State<TaaaPressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed && !reduceMotion ? widget.pressedScale : 1,
        duration: reduceMotion ? Duration.zero : widget.duration,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Optional local Rive artwork. Missing assets fail closed and leave the UI
/// usable; the Rive file itself must be authored and bundled by the project.
class TaaaRiveAsset extends StatelessWidget {
  final String asset;
  final BoxFit fit;
  final Alignment alignment;

  const TaaaRiveAsset({
    super.key,
    required this.asset,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
  });

  static final Map<String, Future<ByteData>> _assetChecks = {};

  @override
  Widget build(BuildContext context) {
    final check = _assetChecks.putIfAbsent(asset, () => rootBundle.load(asset));
    return FutureBuilder<ByteData>(
      future: check,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done ||
            !snapshot.hasData ||
            snapshot.hasError) {
          return const SizedBox.shrink();
        }
        return RiveAnimation.asset(
          asset,
          fit: fit,
          alignment: alignment,
        );
      },
    );
  }
}
