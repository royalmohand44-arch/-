import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/living_tasbih.dart';
import '../widgets/luxury_toggles.dart';
import '../widgets/photo_card.dart';
import '../widgets/ambient_soft_backdrop.dart';

class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  final List<String> _phrases = [
    'سبحان الله',
    'الحمد لله',
    'لا إله إلا الله',
    'الله أكبر',
    'أستغفر الله العظيم',
    'لا حول ولا قوة إلا بالله',
  ];
  int _selected = 0;
  bool _selectedLoaded = false;
  bool _justCompletedRound = false;

  // Lightweight 2-player pool so fast bead swiping never drops the wooden knock.
  final List<AudioPlayer> _clickPlayers = [];
  int _clickIdx = 0;
  bool _clickReady = false;

  @override
  void initState() {
    super.initState();
    _initClickPlayers();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_selectedLoaded) {
      _selectedLoaded = true;
      final saved = AppServices.of(context).settings.tasbihSelectedPhrase;
      _selected = saved.clamp(0, _phrases.length - 1);
    }
  }

  Future<void> _initClickPlayers() async {
    try {
      for (var i = 0; i < 2; i++) {
        final p = AudioPlayer();
        await p.setAsset('assets/audio/bead_click.wav');
        await p.setVolume(0.55);
        _clickPlayers.add(p);
      }
      _clickReady = true;
    } catch (_) {
      // Gracefully continue silently if audio session is unavailable.
    }
  }

  @override
  void dispose() {
    for (final p in _clickPlayers) {
      p.dispose();
    }
    super.dispose();
  }

  void _playWoodClick() {
    if (!_clickReady || _clickPlayers.isEmpty) return;
    final p = _clickPlayers[_clickIdx % _clickPlayers.length];
    _clickIdx++;
    p.seek(Duration.zero).then((_) => p.play()).catchError((_) {});
  }

  void _increment() {
    final settings = AppServices.of(context).settings;
    final current = settings.tasbihCountForPhrase(_selected);
    final target = settings.tasbihTarget;
    final next = current + 1;
    final completedRound = target > 0 && next % target == 0;

    if (settings.tasbihSound) {
      _playWoodClick();
    }

    if (completedRound) {
      if (settings.hapticEnabled) {
        HapticFeedback.heavyImpact();
        Future.delayed(const Duration(milliseconds: 110), () {
          if (mounted) HapticFeedback.mediumImpact();
        });
      }
      setState(() => _justCompletedRound = true);
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) setState(() => _justCompletedRound = false);
      });
    } else if (settings.hapticEnabled) {
      HapticFeedback.lightImpact();
    }

    settings.setTasbihForPhrase(_selected, next);
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppServices.of(context).settings;
    final c = context.appColors;

    return AmbientSoftBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('السبحة الإلكترونية'),
        actions: [
          ListenableBuilder(
            listenable: settings,
            builder: (context, _) => IconButton(
              tooltip: settings.tasbihSound ? 'كتم صوت الخرز' : 'تفعيل صوت الخرز',
              onPressed: () {
                HapticFeedback.selectionClick();
                settings.setTasbihSound(!settings.tasbihSound);
              },
              icon: Icon(
                settings.tasbihSound
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                color: settings.tasbihSound ? c.main : c.muted,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) {
            final count = settings.tasbihCountForPhrase(_selected);
            final target = settings.tasbihTarget;
            final inRound = target > 0 ? (count % target) : count;
            final rounds = target > 0 ? (count ~/ target) : 0;
            final progress = target > 0
                ? (inRound == 0 && count > 0 ? 1.0 : inRound / target)
                : 0.0;

            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
              child: Column(
                children: [
                  // Subtle real wooden misbaha banner
                  TaaaPhotoBackdrop(
                    assetPath: TaaaPhotos.tasbihWooden,
                    fallbackIcon: Icons.fingerprint_rounded,
                    alignment: const Alignment(0.0, 0.0),
                    borderRadius: 16,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    scrimColors: [
                      const Color(0xFF0A1631).withValues(alpha: 0.45),
                      const Color(0xFF0A1631).withValues(alpha: 0.86),
                    ],
                    child: const Row(
                      children: [
                        Icon(Icons.auto_awesome_rounded,
                            color: Color(0xFFD8E2F0), size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'أَلا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Phrase chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: List.generate(_phrases.length, (i) {
                        final active = _selected == i;
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: ChoiceChip(
                            selected: active,
                            showCheckmark: false,
                            selectedColor: c.main,
                            backgroundColor: c.card,
                            side: BorderSide(color: active ? c.main : c.line),
                            label: Text(
                              _phrases[i],
                              style: TextStyle(
                                color: active
                                    ? (c.isDark ? c.bg : Colors.white)
                                    : c.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _selected = i;
                                _justCompletedRound = false;
                              });
                              settings.setTasbihSelectedPhrase(i);
                            },
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Compact count + phrase + progress header
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: c.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _justCompletedRound ? c.gold : c.line,
                        width: _justCompletedRound ? 1.6 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 220),
                                    child: Text(
                                      _phrases[_selected],
                                      key: ValueKey(_selected),
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: c.main,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  LuxuryStatusBadge(
                                    label: _justCompletedRound
                                        ? 'ما شاء الله! تمّت الدورة'
                                        : (rounds > 0
                                            ? 'أتممت $rounds ${rounds == 1 ? 'دورة' : 'دورات'}'
                                            : 'الدورة الأولى'),
                                    active: _justCompletedRound || rounds > 0,
                                    icon: Icons.auto_awesome_rounded,
                                  ),
                                ],
                              ),
                            ),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 140),
                              transitionBuilder: (child, anim) =>
                                  ScaleTransition(scale: anim, child: child),
                              child: Column(
                                key: ValueKey(count),
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '$count',
                                    style: TextStyle(
                                      fontSize: 40,
                                      height: 1.0,
                                      fontWeight: FontWeight.w800,
                                      color: _justCompletedRound
                                          ? c.gold
                                          : c.text,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                  Text(
                                    'الهدف $target',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: c.muted,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 6,
                            backgroundColor: c.soft,
                            valueColor: AlwaysStoppedAnimation(
                              _justCompletedRound ? c.gold : c.main,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Living close-up wooden amber Tasbih strand — drag smoothly!
                  Expanded(
                    child: LivingTasbihStrand(
                      count: count,
                      target: target,
                      onAdvance: _increment,
                      justCompletedRound: _justCompletedRound,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Target selector + reset
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ...[33, 99, 100].map(
                        (t) => ChoiceChip(
                          selected: target == t,
                          showCheckmark: false,
                          selectedColor: c.main,
                          backgroundColor: c.card,
                          side: BorderSide(
                            color: target == t ? c.main : c.line,
                          ),
                          label: Text(
                            '$t',
                            style: TextStyle(
                              color: target == t
                                  ? (c.isDark ? c.bg : Colors.white)
                                  : c.text,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            settings.setTasbihTarget(t);
                          },
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          settings.setTasbihForPhrase(_selected, 0);
                          setState(() => _justCompletedRound = false);
                        },
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('تصفير'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
    );
  }
}
