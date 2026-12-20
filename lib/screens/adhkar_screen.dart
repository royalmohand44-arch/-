import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/floating_pill_nav.dart';
import '../widgets/luxury_toggles.dart';
import '../widgets/photo_card.dart';
import '../widgets/taaa_motion.dart';

class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({super.key});

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  int _tab = 0; // 0=morning, 1=evening, 2=sleep/after, 3=hisn
  final Map<String, int> _progress = {};
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final c = context.appColors;

    final list = _tab == 3
        ? null
        : services.repo.adhkar.where((z) {
            if (_tab == 0) return z.type == 0 || z.type == 1;
            if (_tab == 1) return z.type == 0 || z.type == 2;
            return z.type == 0 || z.type >= 2;
          }).toList();

    return ListenableBuilder(
      listenable: services.audio,
      builder: (context, _) {
        final hasAudio = services.audio.currentTitle != null;
        final topPad = systemTopInset(context) + 12;
        final bottomPad = navBottomClearance(context, hasAudio: hasAudio);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16, topPad, 16, 10),
              child: TaaaMotionReveal(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'الأذكار وحصن المسلم',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: c.text,
                  ),
                ),
                const SizedBox(height: 10),
                TaaaPhotoBackdrop(
                  assetPath: TaaaPhotos.adhkarTasbih,
                  fallbackIcon: Icons.fingerprint_rounded,
                  alignment: const Alignment(0.0, 0.12),
                  borderRadius: 18,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  scrimColors: c.isDark
                      ? [
                          const Color(0xFF0E2C24).withValues(alpha: 0.72),
                          const Color(0xFF081814).withValues(alpha: 0.88),
                        ]
                      : [
                          const Color(0xFF046651).withValues(alpha: 0.62),
                          const Color(0xFF05382F).withValues(alpha: 0.84),
                        ],
                  child: const Row(
                    children: [
                      Icon(Icons.auto_awesome_rounded,
                          color: Color(0xFFEFC87B), size: 22),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'الأذكار اليومية والتسبيح',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'أذكار الصباح والمساء والنوم وحصن المسلم',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _chip(0, 'أذكار الصباح'),
                      const SizedBox(width: 8),
                      _chip(1, 'أذكار المساء'),
                      const SizedBox(width: 8),
                      _chip(2, 'النوم وبعد الصلاة'),
                      const SizedBox(width: 8),
                      _chip(3, 'حصن المسلم'),
                    ],
                  ),
                ),
              ],
            ),
              ),
          ),
          Expanded(
            child: _tab == 3
                ? ListView.separated(
                    controller: _scroll,
                    padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPad),
                    itemCount: services.repo.hisn.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final h = services.repo.hisn[i];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                h.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: c.main,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                h.content,
                                style: TextStyle(
                                  color: c.text,
                                  fontSize: 16,
                                  height: 1.85,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  )
                : ListView.separated(
                    controller: _scroll,
                    padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPad),
                    itemCount: list!.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final z = list[i];
                      final key = '$_tab:$i';
                      final left = _progress[key] ?? z.count;
                      final done = left <= 0;

                      return Card(
                        color: done ? c.soft : c.card,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () {
                            if (done) return;
                            if (services.settings.hapticEnabled) {
                              HapticFeedback.lightImpact();
                            }
                            final nextLeft = left - 1;
                            setState(() => _progress[key] = nextLeft);
                            services.settings.recordAdhkar();
                            // Auto-advance scroll when zikr completed (guarded & configurable)
                            if (services.settings.autoAdvanceAdhkar &&
                                nextLeft <= 0 &&
                                i + 1 < list.length &&
                                _scroll.hasClients) {
                              final target =
                                  (_scroll.offset + 170).clamp(
                                    0.0,
                                    _scroll.position.maxScrollExtent,
                                  );
                              _scroll.animateTo(
                                target,
                                duration: const Duration(milliseconds: 380),
                                curve: Curves.easeOutCubic,
                              );
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  z.content,
                                  style: TextStyle(
                                    color: c.text,
                                    fontSize: 16.5,
                                    height: 1.85,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: TweenAnimationBuilder<double>(
                                    tween: Tween<double>(
                                      begin: 0,
                                      end: z.count <= 0
                                          ? 1
                                          : ((z.count - left) / z.count)
                                              .clamp(0.0, 1.0),
                                    ),
                                    duration: const Duration(milliseconds: 280),
                                    curve: Curves.easeOutCubic,
                                    builder: (context, value, _) =>
                                        LinearProgressIndicator(
                                      value: value,
                                      minHeight: 5,
                                      backgroundColor: c.soft,
                                      valueColor:
                                          AlwaysStoppedAnimation<Color>(
                                        done ? c.main : c.gold,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    AnimatedSwitcher(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      transitionBuilder: (child, animation) =>
                                          FadeTransition(
                                        opacity: animation,
                                        child: ScaleTransition(
                                          scale: animation,
                                          child: child,
                                        ),
                                      ),
                                      child: LuxuryStatusBadge(
                                        key: ValueKey('$key:$left'),

                                      label: done
                                          ? 'تم الذكر • ${z.count} / ${z.count}'
                                          : 'قرأت: ${z.count - left} / ${z.count}',
                                      active: done,
                                        icon: Icons.verified_rounded,
                                      ),
                                    ),
                                    const Spacer(),
                                    if (done)
                                      TextButton(
                                        onPressed: () => setState(
                                            () => _progress.remove(key)),
                                        child: const Text('إعادة'),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      );
      },
    );
  }

  Widget _chip(int idx, String label) {
    final c = context.appColors;
    final active = _tab == idx;
    return ChoiceChip(
      selected: active,
      showCheckmark: false,
      selectedColor: c.main,
      backgroundColor: c.card,
      side: BorderSide(color: active ? c.main : c.line),
      shape: const StadiumBorder(),
      label: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: active ? Colors.white : c.text,
          fontSize: 12.5,
        ),
      ),
      onSelected: (_) {
        setState(() => _tab = idx);
        if (_scroll.hasClients) _scroll.jumpTo(0);
      },
    );
  }
}
