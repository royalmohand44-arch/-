import 'package:flutter/material.dart';
import '../app_state.dart';
import '../data/quran_calligraphy.dart';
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
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  int _viewMode = 0; // 0 = Surahs, 1 = Juz (1..30), 2 = Ayah Search
  int _revelationFilter = 0; // 0 = All, 1 = Meccan, 2 = Medinan
  List<({dynamic verse, String norm})>? _normalizedVerses;

  static const List<int> _juzStartPages = [
    1, 22, 42, 62, 82, 102, 121, 142, 162, 182,
    201, 222, 242, 262, 282, 302, 322, 342, 362, 382,
    402, 422, 442, 462, 482, 502, 522, 542, 562, 582,
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _normalizeArabic(String input) {
    return input
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '')
        .replaceAll(RegExp(r'[إأآٱ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .trim()
        .toLowerCase();
  }

  Future<void> _showJumpDialog(BuildContext context, int currentPage) async {
    final ctrl = TextEditingController(text: currentPage.toString());
    final page = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('انتقال سريع لصفحة'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: 'أدخل رقم الصفحة (1 - 604)',
            prefixIcon: Icon(Icons.menu_book_rounded),
          ),
          onSubmitted: (v) {
            final n = int.tryParse(v.trim());
            if (n != null && n >= 1 && n <= 604) Navigator.pop(ctx, n);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final n = int.tryParse(ctrl.text.trim());
              if (n != null && n >= 1 && n <= 604) {
                Navigator.pop(ctx, n);
              }
            },
            child: const Text('انتقال'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (page != null && context.mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ReaderScreen(initialPage: page)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final c = context.appColors;

    return ListenableBuilder(
      listenable: Listenable.merge([services.audio, services.settings]),
      builder: (context, _) {
        final hasAudio = services.audio.currentTitle != null;
        final topPad = systemTopInset(context) + 12;
        final bottomPad = navBottomClearance(context, hasAudio: hasAudio);
        final lastPage = services.settings.lastPage;
        final normQuery = _normalizeArabic(_query);

        final filteredSurahs = services.repo.surahs.where((s) {
          if (_revelationFilter == 1 && !s.typeArabic.contains('مك')) {
            return false;
          }
          if (_revelationFilter == 2 && !s.typeArabic.contains('مدن')) {
            return false;
          }
          if (normQuery.isEmpty) return true;
          return _normalizeArabic(s.name).contains(normQuery) ||
              s.id.toString() == _query.trim();
        }).toList();

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, topPad, 16, 10),
              sliver: SliverToBoxAdapter(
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
                        IconButton.outlined(
                          tooltip: 'انتقال لصفحة',
                          style: IconButton.styleFrom(
                            side: BorderSide(color: c.line),
                            backgroundColor: c.card,
                          ),
                          onPressed: () => _showJumpDialog(context, lastPage),
                          icon: Icon(Icons.pin_outlined, color: c.main, size: 20),
                        ),
                        const SizedBox(width: 6),
                        FilledButton.tonalIcon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ReaderScreen(initialPage: lastPage),
                            ),
                          ),
                          icon: const Icon(Icons.bookmark_rounded, size: 16),
                          label: Text('صفحة $lastPage'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Mushaf Photo Banner Card
                    InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ReaderScreen(initialPage: lastPage),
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
                                const Color(0xFF282A30).withValues(alpha: 0.72),
                                const Color(0xFF1A1B1E).withValues(alpha: 0.88),
                              ]
                            : [
                                const Color(0xFF282A30).withValues(alpha: 0.62),
                                const Color(0xFF212328).withValues(alpha: 0.84),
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
                                      fontSize: 16.5,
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
                                'ص $lastPage',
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
                    const SizedBox(height: 12),

                    // Segmented View Switcher (السور / الأجزاء / الآيات)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: c.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: c.line),
                      ),
                      child: Row(
                        children: [
                          _modeTab(0, 'السور (114)', c),
                          const SizedBox(width: 4),
                          _modeTab(1, 'الأجزاء (30)', c),
                          const SizedBox(width: 4),
                          _modeTab(2, 'بحث الآيات', c),
                        ],
                      ),
                    ),
                    if (_viewMode == 0 || _viewMode == 2) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _searchCtrl,
                        onChanged: (v) => setState(() => _query = v),
                        decoration: InputDecoration(
                          hintText: _viewMode == 2
                              ? 'ابحث في نص القرآن (مثال: آية الكرسي أو رحمة)…'
                              : 'ابحث باسم السورة أو رقمها…',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _query.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close_rounded, size: 19),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() => _query = '');
                                  },
                                )
                              : null,
                        ),
                      ),
                    ],
                    if (_viewMode == 0) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _revChip(0, 'الكل', c),
                          const SizedBox(width: 6),
                          _revChip(1, 'مكية', c),
                          const SizedBox(width: 6),
                          _revChip(2, 'مدنية', c),
                          const Spacer(),
                          Text(
                            '${filteredSurahs.length} سورة',
                            style: TextStyle(
                              fontSize: 12,
                              color: c.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),

            if (_viewMode == 0)
              filteredSurahs.isEmpty
                  ? SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.only(bottom: bottomPad),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.search_off_rounded,
                                  size: 42, color: c.muted),
                              const SizedBox(height: 8),
                              Text(
                                'لا توجد سورة مطابقة للبحث',
                                style: TextStyle(
                                  color: c.muted,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : SliverPadding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPad),
                      sliver: SliverList.separated(
                        itemCount: filteredSurahs.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final s = filteredSurahs[i];
                          return Card(
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ReaderScreen(initialPage: s.startPage),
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
                              title: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Text(
                                    QuranCalligraphy.surahLigature(s.id),
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(
                                      fontFamily:
                                          QuranCalligraphy.surahNamesFont,
                                      fontSize: s.id == 1 ? 31 : 29,
                                      height: 1.05,
                                      color: c.text,
                                      fontWeight: FontWeight.normal,
                                    ),
                                  ),
                                ),
                              ),
                              subtitle: Text(
                                '${s.typeArabic} • ${s.totalVerses} آية',
                                style: TextStyle(color: c.muted, fontSize: 12),
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: c.soft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'ص ${s.startPage}',
                                  style: TextStyle(
                                    color: c.main,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    )
            else if (_viewMode == 1)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPad),
                sliver: SliverGrid.builder(
                  itemCount: 30,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.25,
                  ),
                  itemBuilder: (context, i) {
                    final juz = i + 1;
                    final startPage = _juzStartPages[i];
                    final endPage =
                        i < 29 ? _juzStartPages[i + 1] - 1 : 604;
                    final isCurrent = lastPage >= startPage && lastPage <= endPage;

                    return Card(
                      color: isCurrent ? c.soft : c.card,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: isCurrent ? c.main : c.line,
                          width: isCurrent ? 1.4 : 0.8,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                ReaderScreen(initialPage: startPage),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'الجزء $juz',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: isCurrent ? c.main : c.text,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'ص $startPage – $endPage',
                              style: TextStyle(
                                fontSize: 11,
                                color: c.muted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              )
            else
              _buildVerseSearchSliver(services, normQuery, c, bottomPad),
          ],
        );
      },
    );
  }

  Widget _buildVerseSearchSliver(
    AppServices services,
    String normQuery,
    AppColors c,
    double bottomPad,
  ) {
    if (normQuery.length < 2) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Padding(
            padding: EdgeInsets.fromLTRB(28, 0, 28, bottomPad),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.manage_search_rounded, size: 46, color: c.main),
                const SizedBox(height: 10),
                Text(
                  'بحث فوري بدون إنترنت في 6,236 آية',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: c.text,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'اكتب كلمتين أو أكثر (بدون تشكيل) مثل: "الرحمن الرحيم" أو "بذكر الله" للانتقال مباشرة إلى الآية.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, height: 1.6, color: c.muted),
                ),
              ],
            ),
          ),
        ),
      );
    }

    _normalizedVerses ??= services.repo.allVerses
        .map((v) => (verse: v, norm: _normalizeArabic(v.text)))
        .toList(growable: false);

    final matches = _normalizedVerses!
        .where((e) => e.norm.contains(normQuery))
        .take(60)
        .map((e) => e.verse)
        .toList(growable: false);

    if (matches.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomPad),
            child: Text(
              'لا توجد آيات مطابقة لعبارة البحث',
              style: TextStyle(color: c.muted, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPad),
      sliver: SliverList.separated(
        itemCount: matches.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final v = matches[i];
          return Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ReaderScreen(
                    initialPage: v.page,
                    initialHighlightKey: '${v.surahId}:${v.num}',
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
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: c.soft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'سورة ${v.surahName} • آية ${v.num}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: c.main,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'ص ${v.page}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: c.muted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      v.text,
                      textDirection: TextDirection.rtl,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'UthmanicHafs',
                        fontSize: 18,
                        height: 1.75,
                        color: c.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _modeTab(int idx, String label, AppColors c) {
    final active = _viewMode == idx;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _viewMode = idx),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? c.main : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: active ? Colors.white : c.muted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _revChip(int idx, String label, AppColors c) {
    final active = _revelationFilter == idx;
    return ChoiceChip(
      selected: active,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      selectedColor: c.main,
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: active ? Colors.white : c.text,
        ),
      ),
      onSelected: (_) => setState(() => _revelationFilter = idx),
    );
  }
}
