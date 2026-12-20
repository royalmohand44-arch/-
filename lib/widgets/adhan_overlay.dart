import 'package:flutter/material.dart';
import '../app_state.dart';
import '../data/adhan_voices.dart';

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

class _AdhanOverlayScreenState extends State<AdhanOverlayScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final services = AppServices.of(context);
      services.audio.playAdhan(services.settings.adhanVoice);
    });
  }

  void _close() {
    AppServices.of(context).audio.stop();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final voice = findAdhanVoice(services.settings.adhanVoice);
    final bgAsset = widget.isNight
        ? 'assets/images/adhan_night.jpg'
        : 'assets/images/adhan_day.jpg';

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(bgAsset, fit: BoxFit.cover),
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x88000000),
                  Color(0x55000000),
                  Color(0xBB041A15),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black45,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _close,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'حَيَّ عَلَى الصَّلَاةِ',
                    style: TextStyle(
                      color: Color(0xFFEFC87B),
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'حان وقت صلاة ${widget.prayerName}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 22, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35)),
                    ),
                    child: Text(
                      widget.timeLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (widget.dateLabel.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      widget.dateLabel,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'بصوت: ${voice.name}',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'اللَّهُمَّ رَبَّ هَٰذِهِ الدَّعْوَةِ التَّامَّةِ، وَالصَّلَاةِ الْقَائِمَةِ، آتِ مُحَمَّدًا الْوَسِيلَةَ وَالْفَضِيلَةَ',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      height: 1.8,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  ListenableBuilder(
                    listenable: services.audio,
                    builder: (context, _) {
                      final playing = services.audio.isPlaying;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF04735B),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 22, vertical: 14),
                            ),
                            onPressed: () {
                              if (playing) {
                                services.audio.stop();
                              } else {
                                services.audio
                                    .playAdhan(services.settings.adhanVoice);
                              }
                            },
                            icon: Icon(playing
                                ? Icons.volume_off_rounded
                                : Icons.volume_up_rounded),
                            label: Text(playing ? 'إيقاف الصوت' : 'تشغيل الأذان'),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white54),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 22, vertical: 14),
                            ),
                            onPressed: _close,
                            icon: const Icon(Icons.close_rounded),
                            label: const Text('إغلاق'),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
