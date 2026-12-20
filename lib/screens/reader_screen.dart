import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../app_state.dart';
import '../data/sajdah_ayahs.dart';
import '../models/quran_models.dart';
import '../services/qcf4_mushaf_service.dart';
import '../services/tafseer_service.dart';
import '../theme/app_theme.dart';
import '../widgets/floating_pill_nav.dart';
import '../widgets/luxury_toggles.dart';
import '../widgets/surah_cartouche.dart';

enum _ReaderTone { parchment, pure, night }

const List<(String slug, String name)> _kEveryAyahReciters = [
  ('Alafasy_128kbps', 'مشاري العفاسي'),
  ('Husary_128kbps', 'محمود خليل الحصري'),
  ('Minshawy_Murattal_128kbps', 'محمد صديق المنشاوي'),
  ('Abdul_Basit_Murattal_192kbps', 'عبد الباسط عبد الصمد'),
  ('MaherAlMuaiqly128kbps', 'ماهر المعيقلي'),
];

class ReaderScreen extends StatefulWidget {
  final int initialPage;
  final String? initialHighlightKey;

  const ReaderScreen({
    super.key,
    this.initialPage = 1,
    this.initialHighlightKey,
  });

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late final PageController _controller;
  late int _currentPage;

  final Map<int, Future<Qcf4MushafPage>> _pageFutures = {};

  Verse? _selectedVerse;
  String? _searchHighlightKey;
  bool _showControls = false;
  _ReaderTone? _toneOverride;
  int _repeatRemaining = 1;
  String? _repeatingKey;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(1, 604);
    _searchHighlightKey = widget.initialHighlightKey;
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

  _ReaderTone _effectiveTone(AppColors colors) {
    if (_toneOverride != null) return _toneOverride!;
    if (colors.isDark) return _ReaderTone.night;
    // Time-of-day ambient paper tone: crisp daylight, warm sunset parchment, night eye-comfort.
    final hour = DateTime.now().hour;
    if (hour >= 21 || hour < 6) return _ReaderTone.night;
    if (hour >= 17 || hour < 9) return _ReaderTone.parchment;
    return _ReaderTone.pure;
  }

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

  Verse? _nextVerse(AppServices services, Verse current) {
    final all = services.repo.allVerses;
    final idx = all.indexWhere(
      (v) => v.surahId == current.surahId && v.num == current.num,
    );
    if (idx < 0 || idx + 1 >= all.length) return null;
    return all[idx + 1];
  }

  void _playFromVerse(
    AppServices services,
    Verse verse, {
    bool isRepeatContinuation = false,
  }) {
    if (verse.page != _currentPage) {
      _jumpToPage(verse.page);
    }
    final key = '${verse.surahId}:${verse.num}';
    final repeatMode = services.settings.ayahRepeat; // 1, 3, 5, or 0 (infinite)
    if (!isRepeatContinuation || _repeatingKey != key) {
      _repeatingKey = key;
      _repeatRemaining = repeatMode;
    }

    final reciterSlug = services.settings.ayahReciter;
    final reciterEntry = _kEveryAyahReciters.firstWhere(
      (r) => r.$1 == reciterSlug,
      orElse: () => _kEveryAyahReciters.first,
    );

    services.audio.playAyah(
      surahId: verse.surahId,
      ayahNum: verse.num,
      surahName: verse.surahName,
      reciterFolder: reciterEntry.$1,
      reciterName: reciterEntry.$2,
      onCompleted: () {
        if (!mounted) return;
        // Infinite repeat (0) or remaining loops (>1)
        if (repeatMode == 0) {
          _playFromVerse(services, verse, isRepeatContinuation: true);
          return;
        }
        if (_repeatRemaining > 1) {
          _repeatRemaining--;
          _playFromVerse(services, verse, isRepeatContinuation: true);
          return;
        }
        // Advance sequentially to next ayah
        final next = _nextVerse(services, verse);
        if (next != null) {
          if (mounted && next.page != _currentPage) {
            _controller.animateToPage(
              next.page - 1,
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeOutCubic,
            );
            setState(() => _currentPage = next.page);
            services.settings.setLastPage(next.page);
            services.settings.recordPageRead();
          }
          _playFromVerse(services, next);
        }
      },
    );
  }

  void _showOfflineDownloadSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.appColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetCtx) {
        final c = context.appColors;
        var cachedCount = 0;
        var loadedCount = false;
        var downloading = false;
        var cancelled = false;
        var progress = 0;

        return StatefulBuilder(
          builder: (ctx, setSheet) {
            if (!loadedCount) {
              loadedCount = true;
              Qcf4MushafService.instance.countCachedFonts().then((n) {
                if (ctx.mounted) setSheet(() => cachedCount = n);
              });
            }

            final pct = (cachedCount / 604.0).clamp(0.0, 1.0);
            final allDone = cachedCount >= 604;

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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
                  Row(
                    children: [
                      Icon(Icons.offline_pin_rounded,
                          color: allDone ? c.gold : c.main),
                      const SizedBox(width: 8),
                      Text(
                        'تحميل المصحف للعمل بدون إنترنت',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: c.text,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'يمكنك الاحتفاظ بصفحات المصحف العثماني (604 صفحات) داخل جهازك لقراءتها في أي وقت دون اتصال بالإنترنت.',
                    style: TextStyle(fontSize: 12.5, height: 1.6, color: c.muted),
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: downloading ? progress / 604.0 : pct,
                      minHeight: 8,
                      backgroundColor: c.soft,
                      valueColor:
                          AlwaysStoppedAnimation(allDone ? c.gold : c.main),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    downloading
                        ? 'جارٍ التحميل: $progress / 604 صفحة (${(progress * 100 / 604).round()}%)'
                        : 'المحفوظ حالياً: $cachedCount / 604 صفحة (${(pct * 100).round()}%)',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: c.text,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (!downloading && !allDone)
                    FilledButton.icon(
                      onPressed: () async {
                        cancelled = false;
                        setSheet(() {
                          downloading = true;
                          progress = cachedCount;
                        });
                        final finalCount = await Qcf4MushafService.instance
                            .downloadAllFonts(
                          isCancelled: () => cancelled,
                          onProgress: (done, _) {
                            if (ctx.mounted) {
                              setSheet(() => progress = done);
                            }
                          },
                        );
                        if (ctx.mounted) {
                          setSheet(() {
                            downloading = false;
                            cachedCount = finalCount;
                          });
                        }
                      },
                      icon: const Icon(Icons.download_rounded),
                      label: Text(
                        cachedCount > 0 ? 'استكمال التحميل' : 'بدء التحميل الآن',
                      ),
                    )
                  else if (downloading)
                    OutlinedButton.icon(
                      onPressed: () {
                        cancelled = true;
                        setSheet(() => downloading = false);
                      },
                      icon: const Icon(Icons.pause_rounded),
                      label: const Text('إيقاف مؤقت'),
                    ),
                  if (!downloading && cachedCount > 0) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () async {
                        await Qcf4MushafService.instance.clearCachedFonts();
                        if (ctx.mounted) setSheet(() => cachedCount = 0);
                      },
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: Color(0xFFB33A3A), size: 18),
                      label: const Text(
                        'مسح الصفحات المحفوظة',
                        style: TextStyle(color: Color(0xFFB33A3A)),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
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
    final key = '${verse.surahId}:${verse.num}';
    var bookmarked = services.cache.isBookmarked(key);
    final isThisPlaying = services.audio.playingAyahKey == key;
    final tafseerFuture =
        TafseerService.instance.getMuyassar(verse.surahId, verse.num);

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
        final maxH = MediaQuery.sizeOf(sheetContext).height * 0.84;
        final bottomInset = systemBottomInset(sheetContext);

        return StatefulBuilder(
          builder: (sheetContext, setSheetState) => ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxH),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                12,
                18,
                16 +
                    max(bottomInset,
                        MediaQuery.viewInsetsOf(sheetContext).bottom),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Fixed handle & header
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
                          'سورة ${verse.surahName} • آية ${verse.num}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: colors.main,
                            fontSize: 15.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      LuxuryStatusBadge(
                        label: 'ص ${verse.page} • ج ${verse.juz}',
                        active: isThisPlaying,
                      ),
                    ],
                  ),
                  if (isSajdahAyah(verse.surahId, verse.num)) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: colors.gold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: colors.gold.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.auto_awesome_rounded,
                                size: 14, color: colors.gold),
                            const SizedBox(width: 5),
                            Text(
                              'موضع سجدة تلاوة',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: colors.gold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),

                  // Scrollable Ayah + Offline Tafseer Al-Muyassar
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 14),
                            decoration: BoxDecoration(
                              color: isThisPlaying
                                  ? const Color(0xFFD9A641)
                                      .withValues(alpha: 0.14)
                                  : colors.soft.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isThisPlaying
                                    ? const Color(0xFFD9A641)
                                        .withValues(alpha: 0.65)
                                    : colors.line,
                              ),
                            ),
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
                          const SizedBox(height: 10),

                          // Offline Tafseer Al-Muyassar box
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colors.bg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: colors.line),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.auto_stories_rounded,
                                        size: 16, color: colors.gold),
                                    const SizedBox(width: 6),
                                    Text(
                                      'التفسير الميسّر (دون إنترنت)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                        color: colors.main,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                FutureBuilder<String?>(
                                  future: tafseerFuture,
                                  builder: (_, snap) {
                                    if (snap.connectionState ==
                                        ConnectionState.waiting) {
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 6),
                                        child: Text(
                                          'جارٍ تحميل التفسير…',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: colors.muted,
                                          ),
                                        ),
                                      );
                                    }
                                    final text = snap.data;
                                    if (text == null || text.isEmpty) {
                                      return Text(
                                        'لا يتوفر تفسير مسجّل لهذه الآية.',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: colors.muted,
                                        ),
                                      );
                                    }
                                    return Text(
                                      text,
                                      textDirection: TextDirection.rtl,
                                      style: TextStyle(
                                        fontSize: 14,
                                        height: 1.75,
                                        color: colors.text,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          // Personal note per ayah (stored locally in Hive)
                          Builder(
                            builder: (_) {
                              final existingNote = services.cache.getNote(key);
                              return InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () async {
                                  final noteCtrl = TextEditingController(
                                      text: existingNote ?? '');
                                  final saved = await showDialog<bool>(
                                    context: sheetContext,
                                    builder: (dlgCtx) => AlertDialog(
                                      title: Text(
                                        'ملاحظة على آية ${verse.num}',
                                        style: const TextStyle(fontSize: 16),
                                      ),
                                      content: TextField(
                                        controller: noteCtrl,
                                        maxLines: 4,
                                        autofocus: true,
                                        decoration: const InputDecoration(
                                          hintText:
                                              'اكتب خاطرتك أو تدبرك لهذه الآية…',
                                          border: OutlineInputBorder(),
                                        ),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(dlgCtx, false),
                                          child: const Text('إلغاء'),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.pop(dlgCtx, true),
                                          child: const Text('حفظ'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (saved == true) {
                                    await services.cache.saveNote(
                                      key: key,
                                      label:
                                          'سورة ${verse.surahName} • آية ${verse.num}',
                                      text: verse.text,
                                      page: verse.page,
                                      note: noteCtrl.text,
                                    );
                                    if (sheetContext.mounted) {
                                      setSheetState(() {});
                                    }
                                  }
                                  noteCtrl.dispose();
                                },
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: colors.card,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: existingNote != null
                                          ? colors.gold.withValues(alpha: 0.6)
                                          : colors.line,
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        existingNote != null
                                            ? Icons.sticky_note_2_rounded
                                            : Icons.edit_note_rounded,
                                        size: 18,
                                        color: existingNote != null
                                            ? colors.gold
                                            : colors.muted,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          existingNote ??
                                              'إضافة ملاحظة أو تدبر شخصي لهذه الآية…',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            height: 1.55,
                                            fontWeight: existingNote != null
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                            color: existingNote != null
                                                ? colors.text
                                                : colors.muted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Pinned 2x2 action grid — crisp Arabic labels, never clipped!
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isThisPlaying
                                ? const Color(0xFFB33A3A)
                                : colors.main,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            if (isThisPlaying) {
                              services.audio.stop();
                            } else {
                              _playFromVerse(services, verse);
                            }
                          },
                          icon: Icon(
                            isThisPlaying
                                ? Icons.stop_rounded
                                : Icons.play_arrow_rounded,
                            size: 20,
                          ),
                          label: Text(
                            isThisPlaying ? 'إيقاف التلاوة' : 'استماع للآية',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            backgroundColor: bookmarked
                                ? colors.gold.withValues(alpha: 0.22)
                                : colors.soft,
                            foregroundColor:
                                bookmarked ? colors.gold : colors.main,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () async {
                            await services.cache.toggleBookmark(
                              key: key,
                              label:
                                  'سورة ${verse.surahName} — آية ${verse.num}',
                              text: verse.text,
                              page: verse.page,
                            );
                            setSheetState(() => bookmarked = !bookmarked);
                          },
                          icon: Icon(
                            bookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            size: 19,
                          ),
                          label: Text(
                            bookmarked ? 'محفوظة' : 'حفظ الآية',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: colors.line),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                          ),
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(
                                text:
                                    '${verse.text} (سورة ${verse.surahName}: ${verse.num})',
                              ),
                            );
                            Navigator.pop(sheetContext);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('تم نسخ الآية')),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text(
                            'نسخ الآية',
                            maxLines: 1,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: colors.line),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                          ),
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            Share.share(
                              '${verse.text}\n(سورة ${verse.surahName}: ${verse.num})',
                            );
                          },
                          icon: const Icon(Icons.share_rounded, size: 18),
                          label: const Text(
                            'مشاركة',
                            maxLines: 1,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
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
    required int surahNumber,
    required Color ink,
    required Color ornament,
    required Color paper,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: SurahCartoucheBanner(
        surahName: name,
        surahNumber: surahNumber,
        inkColor: ink,
        goldColor: ornament,
        paperColor: paper,
        height: 44,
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
    required String? playingAyahKey,
    required Color accentMain,
    required Color accentGold,
    required bool isNight,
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
            final glyphKey = '${glyph.verse.surahId}:${glyph.verse.num}';
            final isPlayingAyah =
                playingAyahKey != null && playingAyahKey == glyphKey;
            final selected = (_selectedVerse != null &&
                    _selectedVerse!.surahId == glyph.verse.surahId &&
                    _selectedVerse!.num == glyph.verse.num) ||
                (_searchHighlightKey != null &&
                    _searchHighlightKey == glyphKey);

            final bgColor = isPlayingAyah
                ? accentGold.withValues(alpha: isNight ? 0.34 : 0.30)
                : selected
                    ? accentMain.withValues(alpha: isNight ? 0.28 : 0.18)
                    : Colors.transparent;

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _showAyahSheet(glyph.verse),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 1.5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(6),
                  border: isPlayingAyah
                      ? Border(
                          bottom: BorderSide(
                            color: accentGold.withValues(alpha: 0.9),
                            width: 1.8,
                          ),
                        )
                      : null,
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
    required Color paper,
    required double fontScale,
    required String? playingAyahKey,
    required Color accentMain,
    required Color accentGold,
    required bool isNight,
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
                surahNumber: surahStart.surahId,
                ink: ink,
                ornament: ornament,
                paper: paper,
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
                  playingAyahKey: playingAyahKey,
                  accentMain: accentMain,
                  accentGold: accentGold,
                  isNight: isNight,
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

  Widget _buildOfflineFallbackPage({
    required int pageNumber,
    required AppServices services,
    required _ReaderTone tone,
    required AppColors colors,
    required String? playingAyahKey,
  }) {
    final ink = _inkForTone(tone);
    final muted = _mutedForTone(tone);
    final ornament = _ornamentForTone(tone);
    final paper = _backgroundForTone(tone);
    final verses = services.repo.pages[pageNumber] ?? const <Verse>[];
    final topInset = systemTopInset(context);
    final bottomInset = systemBottomInset(context);
    final fontScale = services.settings.mushafFontScale;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, topInset + 10, 16, bottomInset + 12),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: ornament.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: ornament.withValues(alpha: 0.55)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_off_rounded, size: 13, color: muted),
                    const SizedBox(width: 4),
                    Text(
                      'عرض أوفلاين',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => _retryPage(pageNumber),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Text(
                    'إعادة محاولة QCF4',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: colors.main,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Text(
                'ص $pageNumber',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(height: 0.7, color: ornament.withValues(alpha: 0.7)),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...verses.expand((v) {
                    final widgets = <Widget>[];
                    if (v.num == 1) {
                      widgets.add(
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: SurahCartoucheBanner(
                            surahName: v.surahName,
                            surahNumber: v.surahId,
                            inkColor: ink,
                            goldColor: ornament,
                            paperColor: paper,
                            height: 44,
                          ),
                        ),
                      );
                      if (v.surahId != 1 && v.surahId != 9) {
                        widgets.add(
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'UthmanicHafs',
                                fontSize: 19 * fontScale,
                                color: ink,
                              ),
                            ),
                          ),
                        );
                      }
                    }
                    final vKey = '${v.surahId}:${v.num}';
                    final active = playingAyahKey == vKey ||
                        _searchHighlightKey == vKey;
                    widgets.add(
                      GestureDetector(
                        onTap: () => _showAyahSheet(v),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: active
                                ? colors.gold.withValues(alpha: 0.24)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${v.text} ﴿${_arabicDigits(v.num)}﴾',
                            textAlign: TextAlign.justify,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontFamily: 'UthmanicHafs',
                              fontSize: 21 * fontScale,
                              height: 1.9,
                              color: ink,
                            ),
                          ),
                        ),
                      ),
                    );
                    return widgets;
                  }),
                ],
              ),
            ),
          ),
          Container(height: 0.7, color: ornament.withValues(alpha: 0.7)),
          const SizedBox(height: 6),
          Text(
            '$pageNumber • ${_arabicDigits(pageNumber)}',
            style: TextStyle(
              color: ink.withValues(alpha: 0.8),
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPage(
    int pageNumber,
    AppServices services,
    _ReaderTone tone,
    AppColors colors,
    String? playingAyahKey,
  ) {
    final ink = _inkForTone(tone);
    final muted = _mutedForTone(tone);
    final ornament = _ornamentForTone(tone);

    return FutureBuilder<Qcf4MushafPage>(
      future: _pageFuture(pageNumber, services),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildOfflineFallbackPage(
            pageNumber: pageNumber,
            services: services,
            tone: tone,
            colors: colors,
            playingAyahKey: playingAyahKey,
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
                        'الجزء ${page.juz}',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: muted,
                          fontSize: 13,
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
                      paper: _backgroundForTone(tone),
                      fontScale: services.settings.mushafFontScale,
                      playingAyahKey: playingAyahKey,
                      accentMain: colors.main,
                      accentGold: colors.gold,
                      isNight: tone == _ReaderTone.night,
                    ),
                  ),
                ),
              ),
              Container(height: 0.7, color: ornament.withValues(alpha: 0.7)),
              const SizedBox(height: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: ornament.withValues(alpha: 0.12),
                  border: Border.all(color: ornament.withValues(alpha: 0.75)),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Text(
                  '${page.pageNumber} • ${_arabicDigits(page.pageNumber)}',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    color: ink.withValues(alpha: 0.85),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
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

    return ListenableBuilder(
      listenable: services.audio,
      builder: (context, _) {
        final playingAyahKey = services.audio.playingAyahKey;
        final hasAyahAudio = playingAyahKey != null;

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
                      _searchHighlightKey = null;
                    });
                    services.settings.setLastPage(pageNumber);
                    services.settings.recordPageRead();
                  },
                  itemBuilder: (context, index) => AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      double delta = 0.0;
                      if (_controller.position.haveDimensions) {
                        final p = _controller.page ?? (_currentPage - 1).toDouble();
                        delta = (p - index).clamp(-1.0, 1.0);
                      }
                      final absDelta = delta.abs();
                      final scale = 1.0 - absDelta * 0.04;
                      final rotY = delta * 0.08;
                      return Transform(
                        alignment: delta < 0
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0012)
                          ..rotateY(rotY)
                          ..scale(scale),
                        child: Stack(
                          children: [
                            child!,
                            if (absDelta > 0.01)
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: Colors.black
                                          .withValues(alpha: absDelta * 0.14),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                    child: _buildPage(
                      index + 1,
                      services,
                      tone,
                      colors,
                      playingAyahKey,
                    ),
                  ),
                ),
              ),

              // Always-accessible subtle exit pill (no need for phone back button!)
              if (!_showControls)
                Positioned(
                  top: topPad + 6,
                  right: 10,
                  child: Material(
                    color: colors.card.withValues(alpha: 0.78),
                    shape: const CircleBorder(),
                    elevation: 1,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).pop(),
                      child: Padding(
                        padding: const EdgeInsets.all(7),
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: colors.text.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                  ),
                ),

              // Live floating playback bar when an ayah is playing
              if (hasAyahAudio && !_showControls)
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: bottomPad + 12,
                  child: Material(
                    color: colors.card.withValues(alpha: 0.94),
                    elevation: 6,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: colors.gold.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.graphic_eq_rounded,
                              color: colors.gold, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  services.audio.currentTitle ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: colors.text,
                                  ),
                                ),
                                Text(
                                  services.audio.currentSubtitle ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: colors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: services.audio.togglePlayPause,
                            icon: Icon(
                              services.audio.isPlaying
                                  ? Icons.pause_circle_filled_rounded
                                  : Icons.play_circle_filled_rounded,
                              color: colors.main,
                              size: 30,
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: services.audio.stop,
                            icon: const Icon(
                              Icons.stop_circle_outlined,
                              color: Color(0xFFB33A3A),
                              size: 26,
                            ),
                          ),
                        ],
                      ),
                    ),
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
                          'صفحة $_currentPage / 604',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: colors.text,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'تحميل المصحف للعمل بدون إنترنت',
                        onPressed: () => _showOfflineDownloadSheet(context),
                        icon: Icon(
                          Icons.offline_pin_rounded,
                          color: colors.main,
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
            bottom: _showControls ? 0 : -(bottomPad + 204),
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
                          Text('1', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: colors.muted)),
                          Expanded(
                            child: Slider(
                              value: _currentPage.toDouble(),
                              min: 1,
                              max: 604,
                              onChanged: (value) => _jumpToPage(value.round()),
                            ),
                          ),
                          Text('604', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: colors.muted)),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _toneOverride = null);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 5),
                              decoration: BoxDecoration(
                                color: _toneOverride == null
                                    ? colors.soft
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: _toneOverride == null
                                      ? colors.main
                                      : colors.line,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.brightness_auto_rounded,
                                    size: 13,
                                    color: _toneOverride == null
                                        ? colors.main
                                        : colors.muted,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'تلقائي',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: _toneOverride == null
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: _toneOverride == null
                                          ? colors.main
                                          : colors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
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
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Multi-reciter selector & Ayah Repeat Loop (1x / 3x / 5x / ∞)
                      ListenableBuilder(
                        listenable: services.settings,
                        builder: (context, _) {
                          final reciter = services.settings.ayahReciter;
                          final repeat = services.settings.ayahRepeat;
                          return Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: colors.bg,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: colors.line),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _kEveryAyahReciters
                                              .any((r) => r.$1 == reciter)
                                          ? reciter
                                          : _kEveryAyahReciters.first.$1,
                                      isDense: true,
                                      isExpanded: true,
                                      dropdownColor: colors.card,
                                      icon: Icon(Icons.keyboard_arrow_down,
                                          size: 18, color: colors.muted),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: colors.text,
                                        fontFamily: 'Tajawal',
                                      ),
                                      items: _kEveryAyahReciters
                                          .map(
                                            (r) => DropdownMenuItem(
                                              value: r.$1,
                                              child: Text(
                                                r.$2,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (v) {
                                        if (v != null) {
                                          services.settings.setAyahReciter(v);
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Wrap(
                                spacing: 4,
                                children: [1, 3, 5, 0].map((m) {
                                  final active = repeat == m;
                                  final lbl = m == 0 ? '∞' : '${m}×';
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      services.settings.setAyahRepeat(m);
                                    },
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 160),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 9, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: active
                                            ? colors.main
                                            : colors.bg,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: active
                                              ? colors.main
                                              : colors.line,
                                        ),
                                      ),
                                      child: Text(
                                        lbl,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: active
                                              ? Colors.white
                                              : colors.text,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          );
                        },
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
      },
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
