import 'package:flutter/material.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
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

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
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
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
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
      ),
    );
  }
}
