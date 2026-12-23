import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';
import '../data/voice_dhikr.dart';
import '../theme/app_theme.dart';
import '../widgets/ambient_soft_backdrop.dart';
import '../widgets/floating_pill_nav.dart';
import '../widgets/luxury_toggles.dart';

class VoiceDhikrScreen extends StatefulWidget {
  const VoiceDhikrScreen({super.key});

  @override
  State<VoiceDhikrScreen> createState() => _VoiceDhikrScreenState();
}

class _VoiceDhikrScreenState extends State<VoiceDhikrScreen> {
  Timer? _rescheduleDebounce;
  bool _saving = false;

  @override
  void dispose() {
    _rescheduleDebounce?.cancel();
    super.dispose();
  }

  void _scheduleSoon() {
    _rescheduleDebounce?.cancel();
    setState(() => _saving = true);
    _rescheduleDebounce = Timer(const Duration(milliseconds: 550), () async {
      if (!mounted) return;
      final s = AppServices.of(context);
      await s.notifications.scheduleVoiceDhikrReminders(s.settings);
      if (mounted) {
        setState(() => _saving = false);
      }
    });
  }

  String _formatHour(int h) {
    final period = h >= 12 ? 'م' : 'ص';
    final display = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$display:00 $period';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final services = AppServices.of(context);
    final settings = services.settings;
    final audio = services.audio;

    return Scaffold(
      backgroundColor: c.bg,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'إشعارات الذكر الصوتي',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: AmbientSoftBackdrop(
        child: ListenableBuilder(
          listenable: Listenable.merge([settings, audio]),
          builder: (context, _) {
            final topPad = systemTopInset(context) + kToolbarHeight + 12;
            final bottomPad = systemBottomInset(context) + 32;
            final totalDaily = settings.totalDailyVoiceDhikrCount;

            return ListView(
              padding: EdgeInsets.fromLTRB(16, topPad, 16, bottomPad),
              children: [
                // Summary hero banner
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: c.isDark
                            ? const Color(0xFF282B33).withValues(alpha: 0.78)
                            : Colors.white.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: c.gold.withValues(alpha: 0.36),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: c.gold.withValues(alpha: 0.16),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.graphic_eq_rounded,
                                  color: c.gold,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'إجمالي الأذكار اليومية: $totalDaily مرة',
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                        color: c.text,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'تسجيلات صوتية بشرية حقيقية (حصن المسلم) • تعمل بدون إنترنت',
                                      style: TextStyle(
                                        fontSize: 11.3,
                                        color: c.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          LuxuryToggleTile(
                            title: 'تفعيل منبّه الذكر الصوتي',
                            subtitle:
                                'توزيع الإشعارات بالتساوي طوال ساعات استيقاظك',
                            icon: Icons.notifications_active_rounded,
                            value: settings.voiceDhikrEnabled,
                            onChanged: (v) async {
                              await settings.setVoiceDhikrEnabled(v);
                              _scheduleSoon();
                            },
                          ),
                          const SizedBox(height: 10),
                          // Waking window controls
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: c.soft.withValues(
                                  alpha: c.isDark ? 0.55 : 0.7),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _HourPicker(
                                    label: 'من الساعة',
                                    valueText: _formatHour(
                                        settings.voiceDhikrStartHour),
                                    onDec: () async {
                                      await settings.setVoiceDhikrWindow(
                                        settings.voiceDhikrStartHour - 1,
                                        settings.voiceDhikrEndHour,
                                      );
                                      _scheduleSoon();
                                    },
                                    onInc: () async {
                                      await settings.setVoiceDhikrWindow(
                                        settings.voiceDhikrStartHour + 1,
                                        settings.voiceDhikrEndHour,
                                      );
                                      _scheduleSoon();
                                    },
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  height: 30,
                                  color: c.line,
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 10),
                                ),
                                Expanded(
                                  child: _HourPicker(
                                    label: 'إلى الساعة',
                                    valueText:
                                        _formatHour(settings.voiceDhikrEndHour),
                                    onDec: () async {
                                      await settings.setVoiceDhikrWindow(
                                        settings.voiceDhikrStartHour,
                                        settings.voiceDhikrEndHour - 1,
                                      );
                                      _scheduleSoon();
                                    },
                                    onInc: () async {
                                      await settings.setVoiceDhikrWindow(
                                        settings.voiceDhikrStartHour,
                                        settings.voiceDhikrEndHour + 1,
                                      );
                                      _scheduleSoon();
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'اختر عدد مرات كل ذكر في اليوم (0 = إيقاف)',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: c.text,
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                ...kVoiceDhikrCatalog.map((item) {
                  final count = settings.voiceDhikrCountFor(item.id);
                  final isPlayingThis = audio.isPlaying &&
                      audio.currentId == 'dhikr_preview_${item.id}';
                  final active = count > 0 && settings.voiceDhikrEnabled;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: c.isDark
                                ? (active
                                    ? const Color(0xFF2B2E38)
                                        .withValues(alpha: 0.84)
                                    : const Color(0xFF22242B)
                                        .withValues(alpha: 0.68))
                                : (active
                                    ? Colors.white.withValues(alpha: 0.94)
                                    : Colors.white.withValues(alpha: 0.72)),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: active
                                  ? c.gold.withValues(alpha: 0.44)
                                  : c.line.withValues(alpha: 0.65),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Preview audio play/stop button
                                  Material(
                                    color: isPlayingThis
                                        ? c.gold
                                        : c.gold.withValues(alpha: 0.16),
                                    shape: const CircleBorder(),
                                    child: InkWell(
                                      customBorder: const CircleBorder(),
                                      onTap: () async {
                                        if (settings.hapticEnabled) {
                                          HapticFeedback.lightImpact();
                                        }
                                        if (isPlayingThis) {
                                          await audio.stop();
                                        } else {
                                          await audio.playAssetClip(
                                            id: 'dhikr_preview_${item.id}',
                                            assetPath: item.assetPath,
                                            title: item.shortTitle,
                                          );
                                        }
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.all(10),
                                        child: Icon(
                                          isPlayingThis
                                              ? Icons.stop_rounded
                                              : Icons.play_arrow_rounded,
                                          size: 21,
                                          color: isPlayingThis
                                              ? const Color(0xFF17181B)
                                              : c.gold,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.shortTitle,
                                                style: TextStyle(
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: c.text,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '${item.seconds.toStringAsFixed(1)} ث',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: c.muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          item.arabicText,
                                          style: TextStyle(
                                            fontFamily: 'UthmanicHafs',
                                            fontSize: 15,
                                            height: 1.55,
                                            color: c.text.withValues(
                                                alpha: active ? 0.96 : 0.72),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          item.subtitle,
                                          style: TextStyle(
                                            fontSize: 11.2,
                                            color: c.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  // Quick presets
                                  Expanded(
                                    child: Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: [0, 3, 5, 10].map((preset) {
                                        final selected = count == preset;
                                        return InkWell(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          onTap: () async {
                                            if (settings.hapticEnabled) {
                                              HapticFeedback.selectionClick();
                                            }
                                            await settings.setVoiceDhikrCount(
                                                item.id, preset);
                                            _scheduleSoon();
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 9, vertical: 4.5),
                                            decoration: BoxDecoration(
                                              color: selected
                                                  ? c.gold
                                                  : c.soft.withValues(
                                                      alpha: 0.65),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              preset == 0 ? 'إيقاف' : '$preset×',
                                              style: TextStyle(
                                                fontSize: 11.2,
                                                fontWeight: FontWeight.w800,
                                                color: selected
                                                    ? const Color(0xFF17181B)
                                                    : c.muted,
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                  // Stepper
                                  Container(
                                    decoration: BoxDecoration(
                                      color: c.soft.withValues(alpha: 0.72),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: c.line.withValues(alpha: 0.7),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          icon: const Icon(Icons.remove_rounded,
                                              size: 18),
                                          onPressed: count <= 0
                                              ? null
                                              : () async {
                                                  await settings
                                                      .setVoiceDhikrCount(
                                                          item.id, count - 1);
                                                  _scheduleSoon();
                                                },
                                        ),
                                        SizedBox(
                                          width: 30,
                                          child: Text(
                                            '$count',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: count > 0
                                                  ? c.gold
                                                  : c.muted,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures()
                                              ],
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          icon: const Icon(Icons.add_rounded,
                                              size: 18),
                                          onPressed: count >= 24
                                              ? null
                                              : () async {
                                                  await settings
                                                      .setVoiceDhikrCount(
                                                          item.id, count + 1);
                                                  _scheduleSoon();
                                                },
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HourPicker extends StatelessWidget {
  final String label;
  final String valueText;
  final VoidCallback onDec;
  final VoidCallback onInc;

  const _HourPicker({
    required this.label,
    required this.valueText,
    required this.onDec,
    required this.onInc,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: c.muted),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            InkWell(
              onTap: onDec,
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.remove_circle_outline_rounded, size: 18),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                valueText,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: c.text,
                ),
              ),
            ),
            InkWell(
              onTap: onInc,
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.add_circle_outline_rounded, size: 18),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
