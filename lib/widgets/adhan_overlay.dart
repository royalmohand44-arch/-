import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';
import '../data/adhan_voices.dart';
import '../data/prayer_calligraphy.dart';

/// Full-screen, living Adhan experience with:
/// - Day / Night photographic backdrop (`adhan_day.jpg` / `adhan_night.jpg`)
///   with gentle slow Ken Burns breathing zoom.
/// - Floating starlight (night) or warm golden dust motes (day).
/// - Breathing golden radial aura rings & live sound-wave equalizer bars.
/// - Royal `Elgharib5Prayers` Thuluth calligraphy for the prayer name.
/// - Distinctive, tactile luxury action pills (`إيقاف الأذان`, `كتم`, `إغلاق`).
class AdhanOverlayScreen extends StatefulWidget {
  final String prayerName;
  final int prayerIndex; // 0=Fajr, 2=Dhuhr, 3=Asr, 4=Maghrib, 5=Isha
  final String timeLabel;
  final String dateLabel;

  const AdhanOverlayScreen({
    super.key,
    required this.prayerName,
    required this.prayerIndex,
    required this.timeLabel,
    this.dateLabel = '',
  });

  bool get isNight => prayerIndex == 0 || prayerIndex == 4 || prayerIndex == 5;

  @override
  State<AdhanOverlayScreen> createState() => _AdhanOverlayScreenState();
}

class _AdhanOverlayScreenState extends State<AdhanOverlayScreen>
    with TickerProviderStateMixin {
  late final AnimationController _ambient;
  late final AnimationController _wave;
  late final List<_LightMote> _motes;

  @override
  void initState() {
    super.initState();
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1),
      value: 0.5,
    );
    _wave = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1),
      value: 0.5,
    );

    final rng = math.Random(widget.prayerIndex * 97 + 41);
    _motes = List.generate(
      26,
      (_) => _LightMote(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        size: 1.4 + rng.nextDouble() * 2.6,
        phase: rng.nextDouble() * math.pi * 2,
        speed: 0.35 + rng.nextDouble() * 0.75,
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final services = AppServices.of(context);
      services.audio
          .playAdhan(services.settings.adhanVoiceForPrayer(widget.prayerIndex));
    });
  }

  @override
  void dispose() {
    _ambient.dispose();
    _wave.dispose();
    super.dispose();
  }

  void _close() {
    HapticFeedback.mediumImpact();
    AppServices.of(context).audio.stop();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final effectiveVoiceId =
        services.settings.adhanVoiceForPrayer(widget.prayerIndex);
    final voice = findAdhanVoice(effectiveVoiceId);
    final bgAsset = widget.isNight
        ? 'assets/images/adhan_night.jpg'
        : 'assets/images/adhan_day.jpg';
    final glyph = PrayerCalligraphy.glyphForIndex(widget.prayerIndex) ??
        PrayerCalligraphy.glyphForName(widget.prayerName);

    return Scaffold(
      backgroundColor: const Color(0xFF1A1B1E),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Living Ken Burns day/night backdrop
          AnimatedBuilder(
            animation: _ambient,
            builder: (_, child) {
              final scale = 1.0 + _ambient.value * 0.085;
              final driftY = (_ambient.value - 0.5) * 14.0;
              return Transform.translate(
                offset: Offset(0, driftY),
                child: Transform.scale(scale: scale, child: child),
              );
            },
            child: Image.asset(bgAsset, fit: BoxFit.cover),
          ),

          // 2. Rich atmospheric emerald gradient scrim
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.38, 0.72, 1.0],
                colors: widget.isNight
                    ? [
                        const Color(0xC2141518),
                        const Color(0x661E2025),
                        const Color(0xA618191D),
                        const Color(0xF0121316),
                      ]
                    : [
                        const Color(0x99212328),
                        const Color(0x441C1E22),
                        const Color(0x9E1B1C20),
                        const Color(0xEE141518),
                      ],
              ),
            ),
          ),

          // 3. Twinkling starlight / warm golden dust motes
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _ambient,
              builder: (_, __) => CustomPaint(
                painter: _MotesPainter(
                  motes: _motes,
                  t: _ambient.value,
                  isNight: widget.isNight,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),

          // 4. Foreground living Adhan layout
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
              child: Column(
                children: [
                  // Top status bar + close glass button
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.30),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: const Color(0xFFEFC87B)
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  widget.isNight
                                      ? Icons.nightlight_round
                                      : Icons.wb_sunny_rounded,
                                  size: 14,
                                  color: const Color(0xFFEFC87B),
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  'طاعة • نداء الصلاة',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      ClipOval(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                          child: IconButton(
                            style: IconButton.styleFrom(
                              backgroundColor:
                                  Colors.black.withValues(alpha: 0.35),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: _close,
                            icon: const Icon(Icons.close_rounded, size: 22),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const Spacer(),

                  // Breathing golden aura emblem
                  AnimatedBuilder(
                    animation: _wave,
                    builder: (_, __) {
                      final p = _wave.value;
                      return SizedBox(
                        width: 132,
                        height: 132,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            for (final offset in [0.0, 0.33, 0.66])
                              Builder(
                                builder: (_) {
                                  final r = (p + offset) % 1.0;
                                  final sz = 66.0 + r * 66.0;
                                  return Container(
                                    width: sz,
                                    height: sz,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFFEFC87B)
                                            .withValues(
                                                alpha: (1 - r) * 0.55),
                                        width: 1.6,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  begin: Alignment.topRight,
                                  end: Alignment.bottomLeft,
                                  colors: [
                                    Color(0xFF32353C),
                                    Color(0xFF18191D),
                                  ],
                                ),
                                border: Border.all(
                                  color: const Color(0xFFEFC87B),
                                  width: 1.8,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFEFC87B)
                                        .withValues(alpha: 0.38),
                                    blurRadius: 24,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.mosque_rounded,
                                color: Color(0xFFEFC87B),
                                size: 32,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 14),

                  const Text(
                    'حَيَّ عَلَى الصَّلَاةِ • حَيَّ عَلَى الْفَلَاحِ',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'UthmanicHafs',
                      color: Color(0xFFEFC87B),
                      fontSize: 19,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Royal Elgharib-5 Prayers calligraphy title
                  if (glyph != null)
                    Text(
                      glyph,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: PrayerCalligraphy.fontFamily,
                        fontSize: 64,
                        height: 1.05,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            color: Color(0xAA000000),
                            blurRadius: 16,
                            offset: Offset(0, 4),
                          ),
                          Shadow(
                            color: Color(0x66EFC87B),
                            blurRadius: 24,
                          ),
                        ],
                      ),
                    )
                  else
                    Text(
                      'صلاة ${widget.prayerName}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                  const SizedBox(height: 12),

                  // Time pill + optional Hijri/Gregorian date
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 9),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: const Color(0xFFEFC87B)
                                .withValues(alpha: 0.55),
                          ),
                        ),
                        child: Text(
                          widget.timeLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),

                  if (widget.dateLabel.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      widget.dateLabel,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.80),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],

                  const SizedBox(height: 10),

                  // Live sound-wave equalizer bars + Muezzin name
                  ListenableBuilder(
                    listenable: services.audio,
                    builder: (_, __) {
                      final playing = services.audio.isPlaying;
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedBuilder(
                            animation: _wave,
                            builder: (_, __) => _SoundBars(
                              t: _wave.value,
                              active: playing,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'بصوت: ${voice.name}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 18),

                  // Glassmorphic Adhan Duaa card
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'اللَّهُمَّ رَبَّ هَٰذِهِ الدَّعْوَةِ التَّامَّةِ، وَالصَّلَاةِ الْقَائِمَةِ، آتِ مُحَمَّدًا الْوَسِيلَةَ وَالْفَضِيلَةَ، وَابْعَثْهُ مَقَامًا مَحْمُودًا الَّذِي وَعَدْتَهُ',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'UthmanicHafs',
                                color: Colors.white,
                                fontSize: 17.5,
                                height: 1.9,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (services.settings.postAdhanDuaaEnabled) ...[
                              const SizedBox(height: 6),
                              Text(
                                'يتبعه دعاء ما بعد الأذان بصوت الشيخ محمد متولي الشعراوي',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Tajawal',
                                  color: const Color(0xFFE8C57A)
                                      .withValues(alpha: 0.90),
                                  fontSize: 11.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),

                  const Spacer(),

                  // Distinctive luxury action buttons
                  ListenableBuilder(
                    listenable: services.audio,
                    builder: (context, _) {
                      final playing = services.audio.isPlaying;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Primary gold CTA
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: _close,
                              child: Ink(
                                height: 56,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFF3D48E),
                                      Color(0xFFD6A84E),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFEFC87B)
                                          .withValues(alpha: 0.40),
                                      blurRadius: 18,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.stop_circle_rounded,
                                        color: Color(0xFF212328), size: 22),
                                    SizedBox(width: 8),
                                    Text(
                                      'إيقاف الأذان وإغلاق',
                                      style: TextStyle(
                                        color: Color(0xFF212328),
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Secondary glass controls
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                        sigmaX: 10, sigmaY: 10),
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        backgroundColor:
                                            Colors.white.withValues(alpha: 0.10),
                                        side: BorderSide(
                                          color: Colors.white
                                              .withValues(alpha: 0.30),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 13),
                                      ),
                                      onPressed: () {
                                        HapticFeedback.lightImpact();
                                        if (playing) {
                                          services.audio.stop();
                                        } else {
                                          services.audio
                                              .playAdhan(effectiveVoiceId);
                                        }
                                      },
                                      icon: Icon(
                                        playing
                                            ? Icons.volume_off_rounded
                                            : Icons.volume_up_rounded,
                                        size: 19,
                                      ),
                                      label: Text(
                                        playing ? 'كتم الصوت' : 'إعادة الأذان',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                        sigmaX: 10, sigmaY: 10),
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor:
                                            const Color(0xFFEFC87B),
                                        backgroundColor:
                                            Colors.black.withValues(alpha: 0.25),
                                        side: BorderSide(
                                          color: const Color(0xFFEFC87B)
                                              .withValues(alpha: 0.45),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 13),
                                      ),
                                      onPressed: _close,
                                      icon: const Icon(Icons.mosque_rounded,
                                          size: 18),
                                      label: const Text(
                                        'الذهاب للصلاة',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SoundBars extends StatelessWidget {
  final double t;
  final bool active;
  const _SoundBars({required this.t, required this.active});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: List.generate(5, (i) {
        final wave = active
            ? 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * math.pi * 2 + i * 1.1))
            : 0.22;
        return Container(
          width: 3,
          height: 5 + wave * 12,
          margin: const EdgeInsets.symmetric(horizontal: 1.4),
          decoration: BoxDecoration(
            color: const Color(0xFFEFC87B),
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }
}

class _LightMote {
  final double x;
  final double y;
  final double size;
  final double phase;
  final double speed;
  const _LightMote({
    required this.x,
    required this.y,
    required this.size,
    required this.phase,
    required this.speed,
  });
}

class _MotesPainter extends CustomPainter {
  final List<_LightMote> motes;
  final double t;
  final bool isNight;

  _MotesPainter({
    required this.motes,
    required this.t,
    required this.isNight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final baseColor =
        isNight ? const Color(0xFFFFF4D6) : const Color(0xFFFFE18F);
    for (final m in motes) {
      final twinkle =
          0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * math.pi * 4 * m.speed + m.phase));
      final dx = m.x * size.width;
      final dy = ((m.y - t * 0.05 * m.speed) % 1.0) * size.height * 0.72;
      canvas.drawCircle(
        Offset(dx, dy),
        m.size,
        Paint()
          ..color = baseColor.withValues(alpha: twinkle * (isNight ? 0.62 : 0.38))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MotesPainter old) => old.t != t;
}
