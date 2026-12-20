import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../app_state.dart';
import '../models/quran_models.dart';
import '../services/qcf4_mushaf_service.dart';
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
  late final PageController _controller;
  late int _currentPage;

  final Map<int, Future<Qcf4MushafPage>> _pageFutures = {};

  Verse? _selectedVerse;
  bool _showControls = false;
  _ReaderTone? _toneOverride;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(1, 604);
    _controller = PageController(initialPage: _currentPage - 1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final settings = AppServices.of(context).settings;
    if (_toneOverride == null) {
      _toneOverride = switch (settings.readerToneDefault) {
        'parchment' => _ReaderTone.parchment,
        'pure' => _ReaderTone.pure,
        'night' => _ReaderTone.night,
        _ => null,
      };
    }
    if (settings.keepScreenOn) {
      WakelockPlus.enable();
    } else {
      WakelockPlus.disable();
    }
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    _controller.dispose();
    super.dispose();
  }

  Future<Qcf4MushafPage> _pageFuture(int page, AppServices services) {
    return _pageFutures.putIfAbsent(
      page,
      () => Qcf4MushafService.instance.loadPage(page, services.repo),
    );
  }

  void _retryPage(int page) {
    _pageFutures.remove(page);
    Qcf4MushafService.instance.retryPage(page);
    setState(() {});
  }

  _ReaderTone _effectiveTone(AppColors colors) =>
      _toneOverride ??
      (colors.isDark ? _ReaderTone.night : _ReaderTone.parchment);

  Color _backgroundForTone(_ReaderTone tone) => switch (tone) {
        _ReaderTone.parchment => const Color(0xFFFCF7EB),
        _ReaderTone.pure => const Color(0xFFFFFFFF),
        _ReaderTone.night => const Color(0xFF191919),
      };

  Color _inkForTone(_ReaderTone tone) => switch (tone) {
        _ReaderTone.parchment => const Color(0xFF24211D),
        _ReaderTone.pure => const Color(0xFF141414),
        _ReaderTone.night => const Color(0xFFF1F0F3),
      };

  Color _mutedForTone(_ReaderTone tone) => switch (tone) {
        _ReaderTone.parchment => const Color(0xFF827A70),
        _ReaderTone.pure => const Color(0xFF777777),
        _ReaderTone.night => const Color(0xFFA5A5A5),
      };

  Color _ornamentForTone(_ReaderTone tone) => switch (tone) {
        _ReaderTone.parchment => const Color(0xFFB89B69),
        _ReaderTone.pure => const Color(0xFF969696),
        _ReaderTone.night => const Color(0xFF777777),
      };

  String _arabicDigits(int value) {
    const western = '0123456789';
    const eastern = '٠١٢٣٤٥٦٧٨٩';
    return value.toString().split('').map((digit) {
      final index = western.indexOf(digit);
      return index < 0 ? digit : eastern[index];
    }).join();
  }

  void _jumpToPage(int page) {
    final target = page.clamp(1, 604);
    _controller.jumpToPage(target - 1);
    setState(() {
      _currentPage = target;
      _selectedVerse = null;
    });
    AppServices.of(context).settings.setLastPage(target);
  }

  void _showAyahSheet(Verse verse) {
    final services = AppServices.of(context);
    final colors = context.appColors;
    final key = verse.surahId.toString() + ':' + verse.num.toString();
    var bookmarked = services.cache.isBookmarked(key);

    setState(() => _selectedVerse = verse);

    showModalBottomSheet(
      context: context,
      backgroundColor: colors.card,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        final maxH = MediaQuery.sizeOf(sheetContext).height * 0.78;
        final bottomInset = systemBottomInset(sheetContext);

        return StatefulBuilder(
          builder: (sheetContext, setSheetState) => ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxH),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                16 + max(bottomInset, MediaQuery.viewInsetsOf(sheetContext).bottom),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Fixed handle & header (never scrolls away)
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.line,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'سورة ' + verse.surahName + ' • آية ' + verse.num.toString(),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: colors.main,
                            fontSize: 15.5,
                          ),
                        ),
                      ),
                      LuxuryStatusBadge(
                        label: 'صفحة ' + verse.page.toString() + ' • ج' + verse.juz.toString(),
                        active: false,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // ONLY the verse text scrolls if long — buttons stay pinned & always reachable!
                  Flexible(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: colors.soft.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: colors.line),
                      ),
                      child: SingleChildScrollView(
                        child: Text(
                          verse.text,
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontFamily: 'UthmanicHafs',
                            fontSize: 22,
                            height: 1.9,
                            color: colors.text,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Pinned bookmark & action buttons (never cut off!)
                  LuxuryCheckTile(
                    title: bookmarked
                        ? 'محفوظة في علاماتك'
                        : 'حفظ الآية في المحفوظات',
                    subtitle: 'للرجوع السريع إليها من قائمة المزيد',
                    doneLabel: 'محفوظة',
                    checked: bookmarked,
                    onTap: () async {
                      await services.cache.toggleBookmark(
                        key: key,
                        label: 'سورة ' + verse.surahName + ' — آية ' + verse.num.toString(),
                        text: verse.text,
                        page: verse.page,
                      );
                      setSheetState(() => bookmarked = !bookmarked);
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(
                                text: verse.text +
                                    ' (سورة ' +
                                    verse.surahName +
                                    ': ' +
                                    verse.num.toString() +
                                    ')',
                              ),
                            );
                            Navigator.pop(sheetContext);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('تم نسخ الآية')),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 17),
                          label: const Text('نسخ'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            Share.share(
                              verse.text +
                                  '\n(سورة ' +
                                  verse.surahName +
                                  ': ' +
                                  verse.num.toString() +
                                  ')',
                            );
                          },
                          icon: const Icon(Icons.share_rounded, size: 17),
                          label: const Text('مشاركة'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            services.audio.playStream(
                              id: 'surah:' + verse.surahId.toString(),
                              title: 'سورة ' + verse.surahName,
                              subtitle: 'مشاري راشد العفاسي',
                              url: 'https://server8.mp3quran.net/afs/' +
                                  verse.surahId.toString().padLeft(3, '0') +
                                  '.mp3',
                            );
                          },
                          icon: const Icon(Icons.play_arrow_rounded, size: 18),
                          label: const Text('استماع'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ).whenComplete(() {
      if (mounted) setState(() => _selectedVerse = null);
    });
  }

  Widget _buildSurahBanner({
    required String name,
    required Color ink,
    required Color ornament,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: ornament.withValues(alpha: 0.75), width: 1),
            bottom: BorderSide(color: ornament.withValues(alpha: 0.75), width: 1),
          ),
        ),
        child: Text(
          'سُورَةُ ' + name,
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            color: ink,
            fontFamily: 'UthmanicHafs',
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildGlyphLine({
    required Qcf4PageLine line,
    required String fontFamily,
    required double availableWidth,
    required double baseFontSize,
    required Color ink,
    required bool centerLine,
  }) {
    final rawLine = line.glyphs.map((glyph) => glyph.character).join('');
    final measure = TextPainter(
      text: TextSpan(
        text: rawLine,
        style: TextStyle(fontFamily: fontFamily, fontSize: baseFontSize),
      ),
      textDirection: TextDirection.rtl,
      maxLines: 1,
    )..layout();

    final safeWidth = max(1.0, availableWidth - (line.glyphs.length * 2.5 + 6.0));
    final fitRatio = measure.width <= 0
        ? 1.0
        : min(1.0, safeWidth / measure.width);
    final fittedFontSize = (baseFontSize * fitRatio).clamp(9.0, 30.0).toDouble();

    return SizedBox(
      width: availableWidth,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: centerLine ? MainAxisSize.min : MainAxisSize.max,
          textDirection: TextDirection.rtl,
          mainAxisAlignment: centerLine
              ? MainAxisAlignment.center
              : MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: line.glyphs.map((glyph) {
            final selected = _selectedVerse != null &&
                _selectedVerse!.surahId == glyph.verse.surahId &&
                _selectedVerse!.num == glyph.verse.num;

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _showAyahSheet(glyph.verse),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 1),
                decoration: BoxDecoration(
                  color:
                      selected ? ink.withValues(alpha: 0.13) : Colors.transparent,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  glyph.character,
                  maxLines: 1,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: fontFamily,
                    fontSize: fittedFontSize,
                    height: 1.15,
                    color: ink,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ),
            );
          }).toList(growable: false),
        ),
      ),
    );
  }

  Widget _buildPageBody({
    required Qcf4MushafPage page,
    required double height,
    required Color ink,
    required Color ornament,
    required double fontScale,
  }) {
    var extraUnits = 0.0;
    for (final line in page.lines) {
      if (line.surahStart != null) {
        extraUnits += 0.65;
        if (line.surahStart!.surahId != 1 && line.surahStart!.surahId != 9) {
          extraUnits += 0.7;
        }
      }
    }

    final totalUnits = page.lines.length + extraUnits;
    final rowHeight = height / max(1.0, totalUnits);
    final baseFontSize =
        (rowHeight * 0.64 * fontScale).clamp(12.0, 29.0).toDouble();

    final children = <Widget>[];
    for (final line in page.lines) {
      final surahStart = line.surahStart;
      if (surahStart != null) {
        children.add(
          Expanded(
            flex: 65,
            child: Center(
              child: _buildSurahBanner(
                name: surahStart.surahName,
                ink: ink,
                ornament: ornament,
              ),
            ),
          ),
        );

        if (surahStart.surahId != 1 && surahStart.surahId != 9) {
          children.add(
            Expanded(
              flex: 70,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: 'UthmanicHafs',
                      fontSize: baseFontSize * 0.88,
                      height: 1.2,
                      color: ink,
                    ),
                  ),
                ),
              ),
            ),
          );
        }
      }

      children.add(
        Expanded(
          flex: 100,
          child: LayoutBuilder(
            builder: (context, constraints) => Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: _buildGlyphLine(
                  line: line,
                  fontFamily: page.fontFamily,
                  availableWidth: max(1, constraints.maxWidth),
                  baseFontSize: baseFontSize,
                  ink: ink,
                  centerLine: page.pageNumber <= 2 || line.glyphs.length <= 7,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: children,
    );
  }

  Widget _buildPage(int pageNumber, AppServices services, _ReaderTone tone) {
    final ink = _inkForTone(tone);
    final muted = _mutedForTone(tone);
    final ornament = _ornamentForTone(tone);

    return FutureBuilder<Qcf4MushafPage>(
      future: _pageFuture(pageNumber, services),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.cloud_off_rounded, size: 34, color: muted),
                  const SizedBox(height: 12),
                  Text(
                    'تعذر تحميل صفحة المصحف',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'تأكد من اتصال الإنترنت ثم أعد المحاولة. بعد تحميل الصفحة وخطها ستعمل دون اتصال.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted, height: 1.6, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () => _retryPage(pageNumber),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 25,
                  height: 25,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: ornament,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'تهيئة صفحة المصحف ' + _arabicDigits(pageNumber),
                  style: TextStyle(color: muted, fontSize: 12),
                ),
              ],
            ),
          );
        }

        final page = snapshot.data!;
        final topInset = systemTopInset(context);
        final bottomInset = systemBottomInset(context);

        return Padding(
          padding: EdgeInsets.fromLTRB(
            12,
            topInset + 8,
            12,
            bottomInset + 12,
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          page.firstVerse?.surahName ?? '',
                          textAlign: TextAlign.left,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: muted,
                            fontFamily: 'UthmanicHafs',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        'الجزء ' + _arabicDigits(page.juz),
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: muted,
                          fontFamily: 'UthmanicHafs',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(height: 0.7, color: ornament.withValues(alpha: 0.7)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 3),
                  child: LayoutBuilder(
                    builder: (context, constraints) => _buildPageBody(
                      page: page,
                      height: constraints.maxHeight,
                      ink: ink,
                      ornament: ornament,
                      fontScale: services.settings.mushafFontScale,
                    ),
                  ),
                ),
              ),
              Container(height: 0.7, color: ornament.withValues(alpha: 0.7)),
              const SizedBox(height: 7),
              Container(
                width: 78,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: ornament.withValues(alpha: 0.85)),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Text(
                  _arabicDigits(page.pageNumber),
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    color: muted,
                    fontFamily: 'UthmanicHafs',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final colors = context.appColors;
    final tone = _effectiveTone(colors);
    final pageBackground = _backgroundForTone(tone);
    final topPad = systemTopInset(context);
    final bottomPad = systemBottomInset(context);

    return Scaffold(
      backgroundColor: pageBackground,
      body: Stack(
        children: [
          GestureDetector(
            onTap: () {
              setState(() => _showControls = !_showControls);
            },
            child: PageView.builder(
              controller: _controller,
              itemCount: 604,
              onPageChanged: (index) {
                final pageNumber = index + 1;
                setState(() {
                  _currentPage = pageNumber;
                  _selectedVerse = null;
                });
                services.settings.setLastPage(pageNumber);
              },
              itemBuilder: (context, index) =>
                  _buildPage(index + 1, services, tone),
            ),
          ),

          AnimatedPositioned(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            top: _showControls ? 0 : -(topPad + 74),
            left: 0,
            right: 0,
            child: IgnorePointer(
              ignoring: !_showControls,
              child: ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  padding: EdgeInsets.fromLTRB(10, topPad + 5, 10, 8),
                  decoration: BoxDecoration(
                    color: colors.card.withValues(alpha: 0.92),
                    border: Border(bottom: BorderSide(color: colors.line)),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.arrow_forward_rounded, color: colors.text),
                      ),
                      Expanded(
                        child: Text(
                          'صفحة ' +
                              _arabicDigits(_currentPage) +
                              ' / ' +
                              _arabicDigits(604),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: colors.text,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'تحديد صفحة للختمة',
                        onPressed: () async {
                          await services.settings.toggleKhatmaPage(_currentPage);
                          if (mounted) setState(() {});
                        },
                        icon: Icon(
                          services.settings.khatmaPages.contains(_currentPage)
                              ? Icons.verified_rounded
                              : Icons.bookmark_border_rounded,
                          color: colors.gold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ),
          ),

          AnimatedPositioned(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            bottom: _showControls ? 0 : -(bottomPad + 132),
            left: 0,
            right: 0,
            child: IgnorePointer(
              ignoring: !_showControls,
              child: ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  padding: EdgeInsets.fromLTRB(14, 8, 14, bottomPad + 10),
                  decoration: BoxDecoration(
                    color: colors.card.withValues(alpha: 0.94),
                    border: Border(top: BorderSide(color: colors.line)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Text('١', style: TextStyle(fontSize: 11, color: colors.muted)),
                          Expanded(
                            child: Slider(
                              value: _currentPage.toDouble(),
                              min: 1,
                              max: 604,
                              onChanged: (value) => _jumpToPage(value.round()),
                            ),
                          ),
                          Text('٦٠٤', style: TextStyle(fontSize: 11, color: colors.muted)),
                        ],
                      ),
                      Row(
                        children: [
                          _toneDot(
                            _ReaderTone.parchment,
                            const Color(0xFFFCF7EB),
                            'كريمي',
                            tone,
                            colors,
                          ),
                          const SizedBox(width: 6),
                          _toneDot(
                            _ReaderTone.pure,
                            const Color(0xFFFFFFFF),
                            'أبيض',
                            tone,
                            colors,
                          ),
                          const SizedBox(width: 6),
                          _toneDot(
                            _ReaderTone.night,
                            const Color(0xFF191919),
                            'ليلي',
                            tone,
                            colors,
                          ),
                          const Spacer(),
                          IconButton.outlined(
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              final next = (services.settings.mushafFontScale - 0.06)
                                  .clamp(0.75, 1.5)
                                  .toDouble();
                              services.settings.setMushafFontScale(next);
                              setState(() {});
                            },
                            icon: const Text(
                              'A−',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton.outlined(
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              final next = (services.settings.mushafFontScale + 0.06)
                                  .clamp(0.75, 1.5)
                                  .toDouble();
                              services.settings.setMushafFontScale(next);
                              setState(() {});
                            },
                            icon: const Text(
                              'A+',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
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
    _ReaderTone selectedTone,
    Color color,
    String label,
    _ReaderTone activeTone,
    AppColors colors,
  ) {
    final selected = selectedTone == activeTone;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _toneOverride = selectedTone);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? colors.soft : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? colors.main : colors.line,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 13,
              height: 13,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: colors.muted.withValues(alpha: 0.5)),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? colors.main : colors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
