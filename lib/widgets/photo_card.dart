import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Centralized registry of verified, offline-bundled WebP photography assets.
/// All images are bundled inside `assets/images/` and rendered exclusively
/// via `Image.asset` so they work offline from the very first launch.
abstract final class TaaaPhotos {
  static const String cairoMosque = 'assets/images/cairo_mosque.webp';
  static const String quranCard = 'assets/images/quran_card.webp';
  static const String adhkarTasbih = 'assets/images/adhkar_tasbih.webp';
  static const String kaabaQibla = 'assets/images/kaaba_qibla.webp';
  static const String prayerInterior = 'assets/images/prayer_interior.webp';
  static const String lanternEvents = 'assets/images/lantern_events.webp';
  static const String dailyReminder = 'assets/images/daily_reminder.webp';

  // User-supplied verified Pexels photography (v2.9.0)
  static const String adhkarMorning = 'assets/images/adhkar_morning.webp';
  static const String adhkarEvening = 'assets/images/adhkar_evening.webp';
  static const String adhkarSleep = 'assets/images/adhkar_sleep.webp';
  static const String adhkarAfterPrayer =
      'assets/images/adhkar_after_prayer.webp';
  static const String audioRecitation = 'assets/images/audio_recitation.webp';
  static const String tasbihWooden = 'assets/images/tasbih_wooden.webp';
  static const String namesCalligraphy = 'assets/images/names_calligraphy.webp';
  static const String khatmaSunlight = 'assets/images/khatma_sunlight.webp';
  static const String hadithLibrary = 'assets/images/hadith_library.webp';
}

/// Branded fallback displayed automatically if a local asset fails to load.
class TaaaPhotoFallback extends StatelessWidget {
  final IconData icon;
  final double iconSize;
  final List<Color>? colors;

  const TaaaPhotoFallback({
    super.key,
    required this.icon,
    this.iconSize = 26,
    this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final palette = colors ??
        (c.isDark
            ? const [Color(0xFF122E54), Color(0xFF0E2038)]
            : const [Color(0xFF0F2F57), Color(0xFF0D284B)]);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: palette,
        ),
      ),
      child: Center(
        child: Icon(
          icon,
          size: iconSize,
          color: const Color(0xFFEFC87B).withValues(alpha: 0.9),
        ),
      ),
    );
  }
}

/// Compact rounded thumbnail backed by `Image.asset` with smart focal crop
/// and graceful gradient + icon fallback.
class TaaaPhotoThumb extends StatelessWidget {
  final String assetPath;
  final IconData fallbackIcon;
  final double width;
  final double height;
  final double borderRadius;
  final Alignment alignment;
  final bool subtleScrim;

  const TaaaPhotoThumb({
    super.key,
    required this.assetPath,
    required this.fallbackIcon,
    this.width = 52,
    this.height = 52,
    this.borderRadius = 14,
    this.alignment = Alignment.center,
    this.subtleScrim = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          border: Border.all(
            color: c.isDark
                ? Colors.white.withValues(alpha: 0.14)
                : c.main.withValues(alpha: 0.14),
            width: 0.8,
          ),
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              assetPath,
              fit: BoxFit.cover,
              alignment: alignment,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => TaaaPhotoFallback(
                icon: fallbackIcon,
                iconSize: (width < height ? width : height) * 0.45,
              ),
            ),
            if (subtleScrim)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: c.isDark
                        ? [
                            Colors.black.withValues(alpha: 0.08),
                            const Color(0xFF091B32).withValues(alpha: 0.30),
                          ]
                        : [
                            Colors.transparent,
                            const Color(0xFF0F2B50).withValues(alpha: 0.16),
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

/// Full-card background wrapper that places a verified local photo behind
/// foreground widgets with a theme-aware scrim so Arabic text stays crisp.
class TaaaPhotoBackdrop extends StatelessWidget {
  final String assetPath;
  final IconData fallbackIcon;
  final Alignment alignment;
  final double borderRadius;
  final List<Color> scrimColors;
  final List<BoxShadow>? boxShadow;
  final Border? border;
  final EdgeInsetsGeometry padding;
  final Widget child;

  const TaaaPhotoBackdrop({
    super.key,
    required this.assetPath,
    required this.fallbackIcon,
    required this.scrimColors,
    required this.child,
    this.alignment = Alignment.center,
    this.borderRadius = 24,
    this.boxShadow,
    this.border,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: boxShadow,
        border: border,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                assetPath,
                fit: BoxFit.cover,
                alignment: alignment,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => TaaaPhotoFallback(
                  icon: fallbackIcon,
                  iconSize: 44,
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: scrimColors,
                  ),
                ),
              ),
            ),
            Padding(
              padding: padding,
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}
