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
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  int _viewMode = 0; // 0 = Surahs, 1 = Juz (1..30)
  int _revelationFilter = 0; // 0 = All, 1 = Meccan, 2 = Medinan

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

                    // Segmented View Switcher (السور / الأجزاء)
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
                        ],
                      ),
                    ),
                    if (_viewMode == 0) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _searchCtrl,
                        onChanged: (v) => setState(() => _query = v),
                        decoration: InputDecoration(
                          hintText: 'ابحث باسم السورة أو رقمها…',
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
            else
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
              ),
          ],
        );
      },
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
