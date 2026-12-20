import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../app_state.dart';
import '../models/quran_models.dart';
import '../theme/app_theme.dart';

class ReaderScreen extends StatefulWidget {
  final int initialPage;

  const ReaderScreen({super.key, this.initialPage = 1});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late PageController _controller;
  late int _currentPage;
  Verse? _selectedVerse;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(1, 604);
    _controller = PageController(initialPage: _currentPage - 1);
    WakelockPlus.enable();
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    _controller.dispose();
    super.dispose();
  }

  void _showAyahSheet(Verse v) {
    final services = AppServices.of(context);
    final c = context.appColors;
    final key = '${v.surahId}:${v.num}';
    final bookmarked = services.cache.isBookmarked(key);

    setState(() => _selectedVerse = v);

    showModalBottomSheet(
      context: context,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: c.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'سورة ${v.surahName} • آية ${v.num} • صفحة ${v.page}',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: c.main,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              v.text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'UthmanicHafs',
                fontSize: 22,
                height: 1.85,
                color: c.text,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () async {
                    await services.cache.toggleBookmark(
                      key: key,
                      label: 'سورة ${v.surahName} — آية ${v.num}',
                      text: v.text,
                      page: v.page,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(bookmarked
                            ? 'تمت إزالة العلامة'
                            : 'تم حفظ الآية في المحفوظات'),
                      ),
                    );
                  },
                  icon: Icon(bookmarked
                      ? Icons.bookmark_remove_rounded
                      : Icons.bookmark_add_rounded),
                  label: Text(bookmarked ? 'إزالة العلامة' : 'حفظ'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () {
                    Clipboard.setData(
                      ClipboardData(
                        text: '${v.text} (سورة ${v.surahName}: ${v.num})',
                      ),
                    );
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم نسخ الآية')),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded),
                  label: const Text('نسخ'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Share.share('${v.text}\n(سورة ${v.surahName}: ${v.num})');
                  },
                  icon: const Icon(Icons.share_rounded),
                  label: const Text('مشاركة'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    services.audio.playStream(
                      id: 'surah:${v.surahId}',
                      title: 'سورة ${v.surahName}',
                      subtitle: 'مشاري راشد العفاسي',
                      url:
                          'https://server8.mp3quran.net/afs/${v.surahId.toString().padLeft(3, '0')}.mp3',
                    );
                  },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('استماع السورة'),
                ),
              ],
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      if (mounted) setState(() => _selectedVerse = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final c = context.appColors;
    final pageBg = c.isDark ? const Color(0xFF0E1D19) : const Color(0xFFFFFCF3);
    final ink = c.isDark ? const Color(0xFFF3F6F4) : const Color(0xFF1A2522);

    return Scaffold(
      backgroundColor: pageBg,
      body: GestureDetector(
        onTap: () {
          if (_selectedVerse != null) setState(() => _selectedVerse = null);
        },
        child: PageView.builder(
          controller: _controller,
          itemCount: 604,
          onPageChanged: (idx) {
            final pageNum = idx + 1;
            setState(() {
              _currentPage = pageNum;
              _selectedVerse = null;
            });
            services.settings.setLastPage(pageNum);
          },
          itemBuilder: (context, idx) {
            final pageNum = idx + 1;
            final verses = services.repo.pages[pageNum] ?? [];
            final surahName = verses.isNotEmpty ? verses.first.surahName : '';
            final juz = verses.isNotEmpty ? verses.first.juz : 1;

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
                child: Column(
                  children: [
                    // Minimal subtle top line (surah + juz + back)
                    Row(
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(Icons.arrow_forward_rounded,
                              size: 20, color: c.muted),
                        ),
                        Expanded(
                          child: Text(
                            'سورة $surahName',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: c.muted,
                            ),
                          ),
                        ),
                        Text(
                          'الجزء $juz',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: c.muted,
                          ),
                        ),
                      ],
                    ),
                    // Fullscreen zero-scroll auto-fitted Mushaf text
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            width: MediaQuery.sizeOf(context).width - 28,
                            child: RichText(
                              textAlign: TextAlign.justify,
                              textDirection: TextDirection.rtl,
                              text: TextSpan(
                                children: verses.expand((v) {
                                  final selected =
                                      _selectedVerse?.surahId == v.surahId &&
                                          _selectedVerse?.num == v.num;
                                  final startsSurah =
                                      v.num == 1 && v.surahId != 1 && v.surahId != 9;
                                  return [
                                    if (startsSurah)
                                      TextSpan(
                                        text:
                                            '\n﴿ سورة ${v.surahName} ﴾\nبِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ\n',
                                        style: TextStyle(
                                          fontFamily: 'UthmanicHafs',
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          color: c.main,
                                          height: 1.9,
                                        ),
                                      ),
                                    TextSpan(
                                      text: '${v.text} ﴿${v.num}﴾ ',
                                      recognizer: TapGestureRecognizer()
                                        ..onTap = () => _showAyahSheet(v),
                                      style: TextStyle(
                                        fontFamily: 'UthmanicHafs',
                                        fontSize: 23.5 *
                                            services.settings.mushafFontScale,
                                        height: 1.88,
                                        color: ink,
                                        backgroundColor: selected
                                            ? c.main.withValues(alpha: 0.2)
                                            : Colors.transparent,
                                      ),
                                    ),
                                  ];
                                }).toList(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Clean page number footer
                    Text(
                      '$pageNum',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: c.muted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
