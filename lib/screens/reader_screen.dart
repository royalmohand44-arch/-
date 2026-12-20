import 'dart:ui';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../app_state.dart';
import '../models/quran_models.dart';
import '../theme/app_theme.dart';
import '../widgets/floating_pill_nav.dart';
import '../widgets/luxury_toggles.dart';

enum _ReaderTone { parchment, pure, night }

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
  bool _showControls = false;
  _ReaderTone? _toneOverride;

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

  _ReaderTone _effectiveTone(AppColors c) =>
      _toneOverride ?? (c.isDark ? _ReaderTone.night : _ReaderTone.parchment);

  Color _bgForTone(_ReaderTone t) => switch (t) {
        _ReaderTone.parchment => const Color(0xFFFCF7EB),
        _ReaderTone.pure => const Color(0xFFFFFFFF),
        _ReaderTone.night => const Color(0xFF0C1A16),
      };

  Color _inkForTone(_ReaderTone t) => switch (t) {
        _ReaderTone.parchment => const Color(0xFF1E2924),
        _ReaderTone.pure => const Color(0xFF141E1B),
        _ReaderTone.night => const Color(0xFFF1F7F4),
      };

  void _jumpToPage(int page) {
    final target = page.clamp(1, 604);
    _controller.jumpToPage(target - 1);
    setState(() => _currentPage = target);
    AppServices.of(context).settings.setLastPage(target);
  }

  void _showAyahSheet(Verse v) {
    final services = AppServices.of(context);
    final c = context.appColors;
    final key = '${v.surahId}:${v.num}';
    var bookmarked = services.cache.isBookmarked(key);

    setState(() => _selectedVerse = v);

    showModalBottomSheet(
      context: context,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: c.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'سورة ${v.surahName} • آية ${v.num}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: c.main,
                          fontSize: 15.5,
                        ),
                      ),
                    ),
                    LuxuryStatusBadge(
                      label: 'صفحة ${v.page} • ج${v.juz}',
                      active: false,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: c.soft.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: c.line),
                  ),
                  child: Text(
                    v.text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'UthmanicHafs',
                      fontSize: 22,
                      height: 1.9,
                      color: c.text,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                LuxuryCheckTile(
                  title: bookmarked ? 'محفوظة في علاماتك' : 'حفظ الآية في المحفوظات',
                  subtitle: 'للرجوع السريع إليها من قائمة المزيد',
                  doneLabel: 'محفوظة',
                  checked: bookmarked,
                  onTap: () async {
                    await services.cache.toggleBookmark(
                      key: key,
                      label: 'سورة ${v.surahName} — آية ${v.num}',
                      text: v.text,
                      page: v.page,
                    );
                    setSheetState(() => bookmarked = !bookmarked);
                  },
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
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
                      icon: const Icon(Icons.copy_rounded, size: 17),
                      label: const Text('نسخ'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Share.share(
                            '${v.text}\n(سورة ${v.surahName}: ${v.num})');
                      },
                      icon: const Icon(Icons.share_rounded, size: 17),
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
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('استماع'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      if (mounted) setState(() => _selectedVerse = null);
    });
  }

  void _showJuzPicker() {
    final c = context.appColors;
    showModalBottomSheet(
      context: context,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'الانتقال السريع للأجزاء',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: c.text,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: GridView.builder(
                  shrinkWrap: true,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.35,
                  ),
                  itemCount: 30,
                  itemBuilder: (_, i) {
                    final juz = i + 1;
                    final startPage = i == 0 ? 1 : i * 20 + 2;
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        Navigator.pop(ctx);
                        _jumpToPage(startPage);
                      },
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: c.soft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: c.line),
                        ),
                        child: Text(
                          'ج$juz',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: c.main,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final c = context.appColors;
    final tone = _effectiveTone(c);
    final pageBg = _bgForTone(tone);
    final ink = _inkForTone(tone);
    final topPad = systemTopInset(context);
    final bottomPad = systemBottomInset(context);

    return Scaffold(
      backgroundColor: pageBg,
      body: Stack(
        children: [
          GestureDetector(
            onTap: () {
              if (_selectedVerse != null) {
                setState(() => _selectedVerse = null);
              } else {
                setState(() => _showControls = !_showControls);
              }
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
                final surahName =
                    verses.isNotEmpty ? verses.first.surahName : '';
                final juz = verses.isNotEmpty ? verses.first.juz : 1;
                final isKhatmaDone =
                    services.settings.khatmaPages.contains(pageNum);

                return Padding(
                  padding: EdgeInsets.fromLTRB(
                      16, topPad + 8, 16, bottomPad + 12),
                  child: Column(
                    children: [
                      // Subtle traditional top line (surah + juz)
                      Row(
                        children: [
                          Text(
                            'سورة $surahName',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: c.muted,
                            ),
                          ),
                          const Spacer(),
                          if (isKhatmaDone)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: Icon(Icons.verified_rounded,
                                  size: 15, color: c.gold),
                            ),
                          Text(
                            'الجزء $juz',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: c.muted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(height: 0.7, color: c.gold.withValues(alpha: 0.35)),

                      // Fullscreen zero-scroll auto-fitted Mushaf text
                      Expanded(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                              width: MediaQuery.sizeOf(context).width - 32,
                              child: ListenableBuilder(
                                listenable: services.settings,
                                builder: (context, _) => RichText(
                                  textAlign: TextAlign.justify,
                                  textDirection: TextDirection.rtl,
                                  text: TextSpan(
                                    children: verses.expand((v) {
                                      final selected = _selectedVerse?.surahId ==
                                              v.surahId &&
                                          _selectedVerse?.num == v.num;
                                      final startsSurah = v.num == 1 &&
                                          v.surahId != 1 &&
                                          v.surahId != 9;
                                      return [
                                        if (startsSurah)
                                          TextSpan(
                                            text:
                                                '\n╔══ ﴿ سورة ${v.surahName} ﴾ ══╗\nبِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ\n',
                                            style: TextStyle(
                                              fontFamily: 'UthmanicHafs',
                                              fontSize: 19,
                                              fontWeight: FontWeight.w700,
                                              color: c.gold,
                                              height: 1.85,
                                            ),
                                          ),
                                        TextSpan(
                                          text: '${v.text} ﴿${v.num}﴾ ',
                                          recognizer: TapGestureRecognizer()
                                            ..onTap = () => _showAyahSheet(v),
                                          style: TextStyle(
                                            fontFamily: 'UthmanicHafs',
                                            fontSize: 23.5 *
                                                services
                                                    .settings.mushafFontScale,
                                            height: 1.88,
                                            color: ink,
                                            backgroundColor: selected
                                                ? c.main.withValues(alpha: 0.22)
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
                      ),

                      Container(height: 0.7, color: c.gold.withValues(alpha: 0.35)),
                      const SizedBox(height: 5),
                      Text(
                        '— $pageNum —',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: c.muted,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // Sliding frosted top control bar (tap screen to toggle)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            top: _showControls ? 0 : -(topPad + 76),
            left: 0,
            right: 0,
            child: ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  padding: EdgeInsets.fromLTRB(12, topPad + 8, 12, 10),
                  decoration: BoxDecoration(
                    color: c.card.withValues(alpha: 0.90),
                    border: Border(bottom: BorderSide(color: c.line)),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.arrow_forward_rounded, color: c.text),
                      ),
                      Expanded(
                        child: Text(
                          'صفحة $_currentPage / 604',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: c.text,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'الأجزاء',
                        onPressed: _showJuzPicker,
                        icon: Icon(Icons.view_list_rounded, color: c.main),
                      ),
                      IconButton(
                        tooltip: 'تحديد صفحة للختمة',
                        onPressed: () async {
                          await services.settings
                              .toggleKhatmaPage(_currentPage);
                          if (mounted) setState(() {});
                        },
                        icon: Icon(
                          services.settings.khatmaPages.contains(_currentPage)
                              ? Icons.verified_rounded
                              : Icons.bookmark_border_rounded,
                          color: c.gold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Sliding frosted bottom control bar (page slider + font size + reading tones)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            bottom: _showControls ? 0 : -(bottomPad + 136),
            left: 0,
            right: 0,
            child: ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  padding: EdgeInsets.fromLTRB(16, 10, 16, bottomPad + 12),
                  decoration: BoxDecoration(
                    color: c.card.withValues(alpha: 0.92),
                    border: Border(top: BorderSide(color: c.line)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Text('1',
                              style: TextStyle(fontSize: 11, color: c.muted)),
                          Expanded(
                            child: Slider(
                              value: _currentPage.toDouble(),
                              min: 1,
                              max: 604,
                              onChanged: (v) => _jumpToPage(v.round()),
                            ),
                          ),
                          Text('604',
                              style: TextStyle(fontSize: 11, color: c.muted)),
                        ],
                      ),
                      Row(
                        children: [
                          // Quick reading paper tone switcher
                          _toneDot(_ReaderTone.parchment,
                              const Color(0xFFFCF7EB), 'كريمي', tone),
                          const SizedBox(width: 8),
                          _toneDot(_ReaderTone.pure, const Color(0xFFFFFFFF),
                              'نقي', tone),
                          const SizedBox(width: 8),
                          _toneDot(_ReaderTone.night, const Color(0xFF0C1A16),
                              'ليلي', tone),
                          const Spacer(),
                          IconButton.outlined(
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              final next = (services.settings.mushafFontScale -
                                      0.08)
                                  .clamp(0.75, 1.5);
                              services.settings.setMushafFontScale(next);
                              setState(() {});
                            },
                            icon: const Text('A-',
                                style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(width: 6),
                          IconButton.outlined(
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              final next = (services.settings.mushafFontScale +
                                      0.08)
                                  .clamp(0.75, 1.5);
                              services.settings.setMushafFontScale(next);
                              setState(() {});
                            },
                            icon: const Text('A+',
                                style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _toneDot(
      _ReaderTone t, Color color, String label, _ReaderTone active) {
    final c = context.appColors;
    final isSelected = t == active;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _toneOverride = t);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? c.soft : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? c.main : c.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: c.muted.withValues(alpha: 0.5)),
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? c.main : c.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
