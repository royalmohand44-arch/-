import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Unified, GPU-cached diagonal screen backdrop:
/// - **Dark Mode:** **Deep Trench** (`#0F2027 → #203A43 → #2C5364`).
/// - **Light Mode:** Original **Soft Sky** gradient (`#E8EEF7 → #D8E2F0 → #CBD4E3`).
///
/// Wrapped in a [RepaintBoundary] so scrolling and interactions never cause
/// expensive backdrop repaints.
class AmbientSoftBackdrop extends StatelessWidget {
  final Widget child;

  const AmbientSoftBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppGradients.scaffold(c),
        ),
        child: child,
      ),
    );
  }
}
