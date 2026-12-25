import 'package:flutter/material.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
import 'reader_screen.dart';
import '../widgets/ambient_soft_backdrop.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  int _tab = 0; // 0 = bookmarks, 1 = personal notes

  @override
  Widget build(BuildContext context) {
    final cache = AppServices.of(context).cache;
    final c = context.appColors;
    final bookmarks = cache.getBookmarks().entries.toList();
    final notes = cache.getNotes().entries.toList();

    return AmbientSoftBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('المحفوظات والملاحظات')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.line),
              ),
              child: Row(
                children: [
                  _tabBtn(0, 'الآيات المحفوظة (${bookmarks.length})', c),
                  const SizedBox(width: 4),
                  _tabBtn(1, 'ملاحظاتي (${notes.length})', c),
                ],
              ),
            ),
          ),
          Expanded(
            child: _tab == 0
                ? (bookmarks.isEmpty
                    ? _empty(
                        c,
                        'لا توجد آيات محفوظة بعد.\nاضغط على أي آية داخل المصحف لحفظها.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: bookmarks.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final entry = bookmarks[i];
                          final data = entry.value as Map<String, dynamic>;
                          final page = (data['page'] as num?)?.toInt() ?? 1;
                          return Card(
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ReaderScreen(
                                    initialPage: page,
                                    initialHighlightKey: entry.key,
                                  ),
                                ),
                              ),
                              title: Text(
                                data['label']?.toString() ?? '',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: c.main,
                                  fontSize: 13.5,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  data['text']?.toString() ?? '',
                                  style: TextStyle(
                                    fontFamily: 'UthmanicHafs',
                                    fontSize: 17,
                                    color: c.text,
                                    height: 1.6,
                                  ),
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline_rounded),
                                onPressed: () async {
                                  await cache.toggleBookmark(
                                    key: entry.key,
                                    label: '',
                                    text: '',
                                    page: page,
                                  );
                                  if (mounted) setState(() {});
                                },
                              ),
                            ),
                          );
                        },
                      ))
                : (notes.isEmpty
                    ? _empty(
                        c,
                        'لا توجد ملاحظات شخصية بعد.\nاضغط على أي آية داخل المصحف واختر «ملاحظة».',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: notes.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final entry = notes[i];
                          final data = entry.value;
                          final page = (data['page'] as num?)?.toInt() ?? 1;
                          return Card(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ReaderScreen(
                                    initialPage: page,
                                    initialHighlightKey: entry.key,
                                  ),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(Icons.sticky_note_2_rounded,
                                            size: 16, color: c.gold),
                                        const SizedBox(width: 6),
                                        Text(
                                          data['label']?.toString() ?? '',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: c.main,
                                            fontSize: 13,
                                          ),
                                        ),
                                        const Spacer(),
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 18,
                                          ),
                                          onPressed: () async {
                                            await cache.saveNote(
                                              key: entry.key,
                                              label: '',
                                              text: '',
                                              page: page,
                                              note: '',
                                            );
                                            if (mounted) setState(() {});
                                          },
                                        ),
                                      ],
                                    ),
                                    Text(
                                      data['note']?.toString() ?? '',
                                      style: TextStyle(
                                        fontSize: 14,
                                        height: 1.65,
                                        fontWeight: FontWeight.w600,
                                        color: c.text,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      data['text']?.toString() ?? '',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'UthmanicHafs',
                                        fontSize: 14.5,
                                        color: c.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      )),
          ),
        ],
      ),
    ),
    );
  }

  Widget _tabBtn(int idx, String label, AppColors c) {
    final active = _tab == idx;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: () => setState(() => _tab = idx),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? c.main : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: active ? Colors.white : c.muted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _empty(AppColors c, String msg) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            msg,
            textAlign: TextAlign.center,
            style: TextStyle(color: c.muted, fontSize: 14.5, height: 1.7),
          ),
        ),
      );
}
