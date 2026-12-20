import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/floating_pill_nav.dart';
import '../widgets/luxury_toggles.dart';
import '../widgets/photo_card.dart';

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
                Text(
                  'اختر وقت الذكر',
                  style: TextStyle(
                    color: c.muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _adhkarPhotoCard(
                        title: 'أذكار الصباح',
                        subtitle: 'ابدأ يومك بذكر الله',
                        assetPath: TaaaPhotos.morningAdhkar,
                        icon: Icons.wb_sunny_rounded,
                        selected: _tab == 0,
                        onTap: () => _selectTab(0),
                        alignment: Alignment.center,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _adhkarPhotoCard(
                        title: 'أذكار المساء',
                        subtitle: 'اختم يومك بالذكر',
                        assetPath: TaaaPhotos.eveningAdhkar,
                        icon: Icons.nightlight_round,
                        selected: _tab == 1,
                        onTap: () => _selectTab(1),
                        alignment: const Alignment(0, -0.2),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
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
                                Row(
                                  children: [
                                    LuxuryStatusBadge(
                                      label: done
                                          ? 'تم الذكر • ${z.count} / ${z.count}'
                                          : 'قرأت: ${z.count - left} / ${z.count}',
                                      active: done,
                                      icon: Icons.verified_rounded,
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

  void _selectTab(int index) {
    setState(() => _tab = index);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Widget _adhkarPhotoCard({
    required String title,
    required String subtitle,
    required String assetPath,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
    Alignment alignment = Alignment.center,
  }) {
    final c = context.appColors;
    final borderColor = selected ? c.gold : c.line;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      height: 126,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: borderColor,
          width: selected ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: selected ? 0.14 : 0.07),
            blurRadius: selected ? 14 : 8,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Material(
          color: c.card,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  assetPath,
                  fit: BoxFit.cover,
                  alignment: alignment,
                  gaplessPlayback: true,
                  errorBuilder: (_, __, ___) => TaaaPhotoFallback(
                    icon: icon,
                    iconSize: 34,
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.04),
                        Colors.black.withValues(alpha: 0.20),
                        const Color(0xFF071C17).withValues(alpha: 0.86),
                      ],
                      stops: const [0.0, 0.36, 1.0],
                    ),
                  ),
                ),
                PositionedDirectional(
                  top: 10,
                  end: 10,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.28),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.34),
                      ),
                    ),
                    child: Icon(icon, color: Colors.white, size: 18),
                  ),
                ),
                PositionedDirectional(
                  start: 12,
                  end: 10,
                  bottom: 11,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          shadows: [
                            Shadow(color: Colors.black54, blurRadius: 8),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  PositionedDirectional(
                    top: 10,
                    start: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: c.gold,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'محدد',
                        style: TextStyle(
                          color: Color(0xFF18251F),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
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
