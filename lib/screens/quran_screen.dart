import 'package:flutter/material.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/floating_pill_nav.dart';
import '../widgets/photo_card.dart';
import 'reader_screen.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final c = context.appColors;
    final filtered = services.repo.surahs.where((s) {
      if (_query.trim().isEmpty) return true;
      return s.name.contains(_query.trim()) ||
          s.id.toString() == _query.trim();
    }).toList();

    return ListenableBuilder(
      listenable: services.audio,
      builder: (context, _) {
        final hasAudio = services.audio.currentTitle != null;
        final topPad = systemTopInset(context) + 12;
        final bottomPad = navBottomClearance(context, hasAudio: hasAudio);
        return Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16, topPad, 16, 10),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'القرآن الكريم',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: c.text,
                      ),
                    ),
                    const Spacer(),
                    FilledButton.tonalIcon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ReaderScreen(
                            initialPage: services.settings.lastPage,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.bookmark_rounded, size: 16),
                      label: Text('صفحة ${services.settings.lastPage}'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ReaderScreen(
                        initialPage: services.settings.lastPage,
                      ),
                    ),
                  ),
                  child: TaaaPhotoBackdrop(
                    assetPath: TaaaPhotos.quranCard,
                    fallbackIcon: Icons.menu_book_rounded,
                    alignment: Alignment.center,
                    borderRadius: 18,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    scrimColors: c.isDark
                        ? [
                            const Color(0xFF0A392E).withValues(alpha: 0.72),
                            const Color(0xFF071B16).withValues(alpha: 0.88),
                          ]
                        : [
                            const Color(0xFF04735B).withValues(alpha: 0.62),
                            const Color(0xFF053D34).withValues(alpha: 0.84),
                          ],
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'مصحف طاعة',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'افتح آخر صفحة وصلت إليها وتابع وردك',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'ص ${services.settings.lastPage}',
                            style: const TextStyle(
                              color: Color(0xFFEFC87B),
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'ابحث باسم السورة أو رقمها…',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPad),
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final s = filtered[i];
                return Card(
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ReaderScreen(initialPage: s.startPage),
                      ),
                    ),
                    leading: CircleAvatar(
                      backgroundColor: c.soft,
                      foregroundColor: c.main,
                      child: Text(
                        '${s.id}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    title: Text(
                      'سورة ${s.name}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: c.text,
                        fontSize: 16,
                      ),
                    ),
                    subtitle: Text(
                      '${s.typeArabic} • ${s.totalVerses} آية',
                      style: TextStyle(color: c.muted, fontSize: 12),
                    ),
                    trailing: Text(
                      'ص ${s.startPage}',
                      style: TextStyle(
                        color: c.main,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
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
}
