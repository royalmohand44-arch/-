import 'package:flutter/material.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
import 'reader_screen.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  @override
  Widget build(BuildContext context) {
    final cache = AppServices.of(context).cache;
    final c = context.appColors;
    final entries = cache.getBookmarks().entries.toList();

    return Scaffold(
      appBar: AppBar(title: const Text('المحفوظات')),
      body: entries.isEmpty
          ? Center(
              child: Text(
                'لا توجد آيات محفوظة بعد.\nاضغط على أي آية داخل المصحف لحفظها.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.muted, fontSize: 15, height: 1.7),
              ),
            )
          : ListView.separated(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                24 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              itemCount: entries.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final entry = entries[i];
                final m = entry.value as Map<String, dynamic>;
                final page = (m['page'] as num?)?.toInt() ?? 1;
                return Card(
                  child: ListTile(
                    title: Text(
                      m['label']?.toString() ?? '',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: c.main,
                      ),
                    ),
                    subtitle: Text(
                      m['text']?.toString() ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'UthmanicHafs',
                        fontSize: 16,
                        color: c.text,
                      ),
                    ),
                    trailing: IconButton(
                      icon: Icon(Icons.delete_outline_rounded, color: c.muted),
                      onPressed: () async {
                        await cache.toggleBookmark(
                          key: entry.key,
                          label: '',
                          text: '',
                          page: page,
                        );
                        if (mounted) {
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('تمت إزالة الآية من المحفوظات'),
                            ),
                          );
                        }
                      },
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ReaderScreen(initialPage: page),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
