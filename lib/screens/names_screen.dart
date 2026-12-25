import 'package:flutter/material.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/photo_card.dart';
import '../widgets/ambient_soft_backdrop.dart';

class NamesScreen extends StatefulWidget {
  const NamesScreen({super.key});

  @override
  State<NamesScreen> createState() => _NamesScreenState();
}

class _NamesScreenState extends State<NamesScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final names = AppServices.of(context).repo.names;
    final c = context.appColors;
    final list = names.where((n) {
      if (_query.trim().isEmpty) return true;
      return n.name.contains(_query.trim()) ||
          n.meaning.contains(_query.trim());
    }).toList();

    return AmbientSoftBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('أسماء الله الحسنى')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Column(
              children: [
                TaaaPhotoBackdrop(
                  assetPath: TaaaPhotos.namesCalligraphy,
                  fallbackIcon: Icons.auto_awesome_rounded,
                  alignment: const Alignment(0.0, -0.1),
                  borderRadius: 18,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                  scrimColors: [
                    const Color(0xFF162B34).withValues(alpha: 0.45),
                    const Color(0xFF0F2027).withValues(alpha: 0.88),
                  ],
                  child: Row(
                    children: [
                      const Icon(Icons.auto_awesome_rounded,
                          color: Color(0xFF6DD5ED), size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'وَلِلَّهِ الْأَسْمَاءُ الْحُسْنَىٰ',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'فَادْعُوهُ بِهَا • ${names.length} اسماً ومعناها',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'ابحث في الأسماء أو المعاني…',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                28 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final n = list[i];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: c.soft,
                      foregroundColor: c.main,
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 12),
                      ),
                    ),
                    title: Text(
                      n.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: c.main,
                      ),
                    ),
                    subtitle: Text(
                      n.meaning,
                      style: TextStyle(color: c.text, height: 1.5),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
    );
  }
}
