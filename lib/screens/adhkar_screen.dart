import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../app_state.dart';
import '../models/adhkar_models.dart';
import '../theme/app_theme.dart';
import '../widgets/floating_pill_nav.dart';
import '../widgets/luxury_toggles.dart';
import '../widgets/photo_card.dart';

/// Primary 4 Adhkar definitions mapped to authentic Hisn Al-Muslim chapters
/// and user-supplied verified Pexels WebP photographs.
class _PrimaryAdhkarCard {
  final String key;
  final String title;
  final String subtitle;
  final String hisnNormalizedName;
  final String assetPath;
  final Alignment alignment;
  final IconData fallbackIcon;

  const _PrimaryAdhkarCard({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.hisnNormalizedName,
    required this.assetPath,
    required this.alignment,
    required this.fallbackIcon,
  });
}

const List<_PrimaryAdhkarCard> _kPrimaryCards = [
  _PrimaryAdhkarCard(
    key: 'morning',
    title: 'أذكار الصباح',
    subtitle: 'نور يومك وبركته',
    hisnNormalizedName: 'أذكار الصباح',
    assetPath: TaaaPhotos.adhkarMorning,
    alignment: Alignment(0.0, -0.15),
    fallbackIcon: Icons.wb_sunny_rounded,
  ),
  _PrimaryAdhkarCard(
    key: 'evening',
    title: 'أذكار المساء',
    subtitle: 'سكينة وطمأنينة',
    hisnNormalizedName: 'أذكار المساء',
    assetPath: TaaaPhotos.adhkarEvening,
    alignment: Alignment(0.0, 0.05),
    fallbackIcon: Icons.nights_stay_rounded,
  ),
  _PrimaryAdhkarCard(
    key: 'sleep',
    title: 'أذكار قبل النوم',
    subtitle: 'حصن الليل وأمانه',
    hisnNormalizedName: 'أذكار النوم',
    assetPath: TaaaPhotos.adhkarSleep,
    alignment: Alignment(0.0, -0.1),
    fallbackIcon: Icons.bedtime_rounded,
  ),
  _PrimaryAdhkarCard(
    key: 'after_prayer',
    title: 'أذكار بعد الصلاة',
    subtitle: 'عقب السلام من الفريضة',
    hisnNormalizedName: 'الأذكار بعد السلام من الصلاة',
    assetPath: TaaaPhotos.adhkarAfterPrayer,
    alignment: Alignment(0.0, 0.1),
    fallbackIcon: Icons.mosque_rounded,
  ),
];

const Set<String> _kPrimaryNormalizedNames = {
  'أذكار الصباح',
  'أذكار المساء',
  'أذكار النوم',
  'الأذكار بعد السلام من الصلاة',
};

class _HisnChapter {
  final String normalizedName;
  final String displayName;
  final List<HisnItem> items;
  final bool isDua;

  const _HisnChapter({
    required this.normalizedName,
    required this.displayName,
    required this.items,
    required this.isDua,
  });
}

class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({super.key});

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  final Map<String, Set<int>> _completedByChapter = {};
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  int _sectionFilter = 0; // 0 = all, 1 = other adhkar, 2 = duas from hisn

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _isDuaChapter(String normalizedName) {
    return normalizedName.contains('دعاء') ||
        normalizedName.contains('الدعاء') ||
        normalizedName.contains('أدعية');
  }

  List<_HisnChapter> _buildOtherChapters(List<HisnItem> allHisn) {
    final map = <String, List<HisnItem>>{};
    for (final item in allHisn) {
      final norm = item.normalizedName;
      if (_kPrimaryNormalizedNames.contains(norm)) continue;
      map.putIfAbsent(norm, () => []).add(item);
    }
    return map.entries
        .map(
          (e) => _HisnChapter(
            normalizedName: e.key,
            displayName: e.value.first.normalizedName,
            items: e.value,
            isDua: _isDuaChapter(e.key),
          ),
        )
        .toList();
  }

  Future<void> _openChapter({
    required String chapterKey,
    required String title,
    required List<HisnItem> items,
    String? heroAsset,
    Alignment heroAlignment = Alignment.center,
    IconData heroIcon = Icons.auto_awesome_rounded,
  }) async {
    final doneSet = _completedByChapter.putIfAbsent(chapterKey, () => <int>{});
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AdhkarChapterScreen(
          title: title,
          items: items,
          heroAsset: heroAsset,
          heroAlignment: heroAlignment,
          heroIcon: heroIcon,
          initialDone: Set<int>.from(doneSet),
          onDoneChanged: (updated) {
            if (!mounted) return;
            setState(() {
              _completedByChapter[chapterKey] = updated;
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final c = context.appColors;
    final allHisn = services.repo.hisn;

    // Group primary 4 from authentic Hisn Al-Muslim entries.
    final primaryLists = <String, List<HisnItem>>{};
    for (final card in _kPrimaryCards) {
      primaryLists[card.key] = allHisn
          .where((h) => h.normalizedName == card.hisnNormalizedName)
          .toList();
    }

    // Build remaining chapters (باقي الأذكار + الأدعية من حصن المسلم).
    final normQ = HisnItem.stripArabicTashkeel(_query).trim();
    final allOther = _buildOtherChapters(allHisn);

    bool matchesQuery(_HisnChapter ch) {
      if (normQ.isEmpty) return true;
      if (ch.normalizedName.contains(normQ)) return true;
      return ch.items.any((it) =>
          HisnItem.stripArabicTashkeel(it.content).contains(normQ));
    }

    final otherAdhkar = allOther
        .where((ch) => !ch.isDua && matchesQuery(ch))
        .toList();
    final duaChapters = allOther
        .where((ch) => ch.isDua && matchesQuery(ch))
        .toList();
    final totalDuaItems =
        duaChapters.fold<int>(0, (acc, ch) => acc + ch.items.length);

    final showOther = _sectionFilter == 0 || _sectionFilter == 1;
    final showDuas = _sectionFilter == 0 || _sectionFilter == 2;

    return ListenableBuilder(
      listenable: services.audio,
      builder: (context, _) {
        final hasAudio = services.audio.currentTitle != null;
        final topPad = systemTopInset(context) + 12;
        final bottomPad = navBottomClearance(context, hasAudio: hasAudio);

        return CustomScrollView(
          slivers: [
            // Header + Search
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, topPad, 16, 12),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'الأذكار والأدعية',
                                style: TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.w800,
                                  color: c.text,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'حصن المسلم كاملاً • يعمل بدون إنترنت',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: c.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        LuxuryStatusBadge(
                          label: '${allHisn.length} ذكر ودعاء',
                          active: true,
                          icon: Icons.auto_awesome_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: 'ابحث في الأذكار أو أدعية حصن المسلم…',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 4 Primary Compact Photo Cards (2×2 Grid)
            if (normQ.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 11,
                    crossAxisSpacing: 11,
                    childAspectRatio: 1.38,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, idx) {
                      final card = _kPrimaryCards[idx];
                      final items = primaryLists[card.key] ?? const [];
                      final doneCount =
                          _completedByChapter[card.key]?.length ?? 0;
                      final allDone =
                          items.isNotEmpty && doneCount >= items.length;
                      return _CompactAdhkarPhotoCard(
                        title: card.title,
                        subtitle: card.subtitle,
                        assetPath: card.assetPath,
                        alignment: card.alignment,
                        fallbackIcon: card.fallbackIcon,
                        countLabel: allDone
                            ? 'تمت ✓'
                            : (doneCount > 0
                                ? '$doneCount / ${items.length}'
                                : '${items.length} ذكر'),
                        completed: allDone,
                        onTap: items.isEmpty
                            ? null
                            : () => _openChapter(
                                  chapterKey: card.key,
                                  title: card.title,
                                  items: items,
                                  heroAsset: card.assetPath,
                                  heroAlignment: card.alignment,
                                  heroIcon: card.fallbackIcon,
                                ),
                      );
                    },
                    childCount: _kPrimaryCards.length,
                  ),
                ),
              ),

            // Filter pills for sections underneath
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              sliver: SliverToBoxAdapter(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filterChip(0, 'الكل'),
                      const SizedBox(width: 8),
                      _filterChip(1, 'باقي الأذكار (${otherAdhkar.length})'),
                      const SizedBox(width: 8),
                      _filterChip(
                          2, 'أدعية حصن المسلم (${duaChapters.length})'),
                    ],
                  ),
                ),
              ),
            ),

            // Section 1: Remaining Adhkar normally underneath
            if (showOther && otherAdhkar.isNotEmpty) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: _SectionHeader(
                    icon: Icons.menu_book_rounded,
                    title: 'باقي الأذكار',
                    trailing: '${otherAdhkar.length} باباً',
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.separated(
                  itemCount: otherAdhkar.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final ch = otherAdhkar[i];
                    final key = 'other:${ch.normalizedName}';
                    final doneCount = _completedByChapter[key]?.length ?? 0;
                    return _ChapterRowCard(
                      title: ch.normalizedName,
                      itemCount: ch.items.length,
                      doneCount: doneCount,
                      icon: Icons.auto_awesome_outlined,
                      accentColor: c.main,
                      onTap: () => _openChapter(
                        chapterKey: key,
                        title: ch.normalizedName,
                        items: ch.items,
                        heroIcon: Icons.auto_awesome_outlined,
                      ),
                    );
                  },
                ),
              ),
            ],

            // Section 2: Supplications (الأدعية) from Hisn Al-Muslim
            if (showDuas && duaChapters.isNotEmpty) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: _SectionHeader(
                    icon: Icons.volunteer_activism_rounded,
                    title: 'الأدعية من حصن المسلم',
                    trailing: '$totalDuaItems دعاء',
                    goldAccent: true,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.separated(
                  itemCount: duaChapters.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final ch = duaChapters[i];
                    final key = 'dua:${ch.normalizedName}';
                    final doneCount = _completedByChapter[key]?.length ?? 0;
                    return _ChapterRowCard(
                      title: ch.normalizedName,
                      itemCount: ch.items.length,
                      doneCount: doneCount,
                      icon: Icons.volunteer_activism_outlined,
                      accentColor: c.gold,
                      onTap: () => _openChapter(
                        chapterKey: key,
                        title: ch.normalizedName,
                        items: ch.items,
                        heroIcon: Icons.volunteer_activism_rounded,
                      ),
                    );
                  },
                ),
              ),
            ],

            // Empty search state
            if (otherAdhkar.isEmpty && duaChapters.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.all(32),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.search_off_rounded,
                            size: 40, color: c.muted),
                        const SizedBox(height: 10),
                        Text(
                          'لا توجد نتائج مطابقة للبحث',
                          style: TextStyle(color: c.muted, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            SliverToBoxAdapter(child: SizedBox(height: bottomPad)),
          ],
        );
      },
    );
  }

  Widget _filterChip(int idx, String label) {
    final c = context.appColors;
    final active = _sectionFilter == idx;
    return ChoiceChip(
      selected: active,
      showCheckmark: false,
      selectedColor: c.main,
      backgroundColor: c.card,
      side: BorderSide(color: active ? c.main : c.line),
      shape: const StadiumBorder(),
      label: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: active ? (c.isDark ? c.bg : Colors.white) : c.text,
          fontSize: 12.5,
        ),
      ),
      onSelected: (_) => setState(() => _sectionFilter = idx),
    );
  }
}

class _CompactAdhkarPhotoCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String assetPath;
  final Alignment alignment;
  final IconData fallbackIcon;
  final String countLabel;
  final bool completed;
  final VoidCallback? onTap;

  const _CompactAdhkarPhotoCard({
    required this.title,
    required this.subtitle,
    required this.assetPath,
    required this.alignment,
    required this.fallbackIcon,
    required this.countLabel,
    required this.completed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final radius = BorderRadius.circular(18);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: TaaaPhotoBackdrop(
          assetPath: assetPath,
          fallbackIcon: fallbackIcon,
          alignment: alignment,
          borderRadius: 18,
          padding: const EdgeInsets.all(12),
          border: Border.all(
            color: completed
                ? c.gold.withValues(alpha: 0.85)
                : (c.isDark
                    ? Colors.white.withValues(alpha: 0.14)
                    : c.main.withValues(alpha: 0.12)),
            width: completed ? 1.4 : 0.9,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: c.isDark ? 0.28 : 0.10),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
          scrimColors: [
            const Color(0xFF061E18).withValues(alpha: 0.32),
            const Color(0xFF041410).withValues(alpha: 0.86),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: completed
                          ? const Color(0xFFD4AF37).withValues(alpha: 0.92)
                          : Colors.black.withValues(alpha: 0.42),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: completed
                            ? const Color(0xFFFFE59A)
                            : Colors.white.withValues(alpha: 0.22),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      countLabel,
                      style: TextStyle(
                        color: completed
                            ? const Color(0xFF1A1405)
                            : Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Icon(
                    fallbackIcon,
                    size: 16,
                    color: const Color(0xFFEFC87B),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      shadows: [
                        Shadow(
                          color: Colors.black54,
                          blurRadius: 6,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: 10.8,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String trailing;
  final bool goldAccent;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.trailing,
    this.goldAccent = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final accent = goldAccent ? c.gold : c.main;
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 17, color: accent),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: c.text,
            ),
          ),
        ),
        Text(
          trailing,
          style: TextStyle(
            fontSize: 12,
            color: c.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ChapterRowCard extends StatelessWidget {
  final String title;
  final int itemCount;
  final int doneCount;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  const _ChapterRowCard({
    required this.title,
    required this.itemCount,
    required this.doneCount,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final complete = itemCount > 0 && doneCount >= itemCount;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        onTap: onTap,
        leading: CircleAvatar(
          radius: 20,
          backgroundColor: complete
              ? c.gold.withValues(alpha: 0.18)
              : accentColor.withValues(alpha: 0.12),
          foregroundColor: complete ? c.gold : accentColor,
          child: Icon(complete ? Icons.verified_rounded : icon, size: 19),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: c.text,
          ),
        ),
        subtitle: Text(
          complete
              ? 'مكتمل • $itemCount / $itemCount'
              : (doneCount > 0
                  ? 'التقدم: $doneCount / $itemCount'
                  : '$itemCount ${itemCount == 1 ? 'ذكر' : 'أذكار'}'),
          style: TextStyle(
            fontSize: 11.5,
            color: complete ? c.gold : c.muted,
            fontWeight: complete ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        trailing: Icon(
          Icons.arrow_back_ios_new_rounded,
          size: 14,
          color: c.muted,
        ),
      ),
    );
  }
}

/// Interactive reading & counting view for any Adhkar / Hisn Al-Muslim chapter.
class AdhkarChapterScreen extends StatefulWidget {
  final String title;
  final List<HisnItem> items;
  final String? heroAsset;
  final Alignment heroAlignment;
  final IconData heroIcon;
  final Set<int> initialDone;
  final ValueChanged<Set<int>> onDoneChanged;

  const AdhkarChapterScreen({
    super.key,
    required this.title,
    required this.items,
    required this.initialDone,
    required this.onDoneChanged,
    this.heroAsset,
    this.heroAlignment = Alignment.center,
    this.heroIcon = Icons.auto_awesome_rounded,
  });

  @override
  State<AdhkarChapterScreen> createState() => _AdhkarChapterScreenState();
}

class _AdhkarChapterScreenState extends State<AdhkarChapterScreen> {
  final Map<int, int> _left = {};
  late Set<int> _done;
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _done = Set<int>.from(widget.initialDone);
    for (final idx in _done) {
      _left[idx] = 0;
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _resetAll() {
    setState(() {
      _left.clear();
      _done.clear();
    });
    widget.onDoneChanged(<int>{});
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final c = context.appColors;
    final total = widget.items.length;
    final progress = total == 0 ? 0.0 : (_done.length / total).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (_done.isNotEmpty)
            IconButton(
              tooltip: 'إعادة العد',
              onPressed: _resetAll,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: Column(
        children: [
          if (widget.heroAsset != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              child: TaaaPhotoBackdrop(
                assetPath: widget.heroAsset!,
                fallbackIcon: widget.heroIcon,
                alignment: widget.heroAlignment,
                borderRadius: 18,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                scrimColors: [
                  const Color(0xFF06251D).withValues(alpha: 0.45),
                  const Color(0xFF041510).withValues(alpha: 0.88),
                ],
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(widget.heroIcon,
                            color: const Color(0xFFEFC87B), size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'التقدم: ${_done.length} / $total',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                        Text(
                          '${(progress * 100).round()}%',
                          style: const TextStyle(
                            color: Color(0xFFEFC87B),
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: Colors.white.withValues(alpha: 0.22),
                        valueColor: const AlwaysStoppedAnimation(
                          Color(0xFFEFC87B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  backgroundColor: c.soft,
                  valueColor: AlwaysStoppedAnimation(c.main),
                ),
              ),
            ),
          Expanded(
            child: ListView.separated(
              controller: _scroll,
              padding: EdgeInsets.fromLTRB(
                16,
                6,
                16,
                28 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              itemCount: widget.items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final item = widget.items[i];
                final target = item.count <= 0 ? 1 : item.count;
                final left = _left[i] ?? target;
                final done = left <= 0;
                final read = (target - left).clamp(0, target);

                return Card(
                  color: done ? c.soft : c.card,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      if (done) return;
                      if (services.settings.hapticEnabled) {
                        HapticFeedback.lightImpact();
                      }
                      final nextLeft = left - 1;
                      setState(() {
                        _left[i] = nextLeft;
                        if (nextLeft <= 0) {
                          _done.add(i);
                        }
                      });
                      services.settings.recordAdhkar();
                      if (nextLeft <= 0) {
                        widget.onDoneChanged(Set<int>.from(_done));
                        if (services.settings.autoAdvanceAdhkar &&
                            i + 1 < widget.items.length &&
                            _scroll.hasClients) {
                          final nextOffset = (_scroll.offset + 185).clamp(
                            0.0,
                            _scroll.position.maxScrollExtent,
                          );
                          _scroll.animateTo(
                            nextOffset,
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOutCubic,
                          );
                        }
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            item.content,
                            style: TextStyle(
                              color: c.text,
                              fontSize: 16.5,
                              height: 1.9,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (item.source.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              item.source,
                              style: TextStyle(
                                color: c.muted,
                                fontSize: 11.5,
                                height: 1.5,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              LuxuryStatusBadge(
                                label: done
                                    ? 'تم الذكر • $target / $target'
                                    : 'التكرار: $read / $target',
                                active: done,
                                icon: Icons.verified_rounded,
                              ),
                              const Spacer(),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'نسخ',
                                onPressed: () {
                                  Clipboard.setData(
                                      ClipboardData(text: item.content));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('تم نسخ الذكر')),
                                  );
                                },
                                icon: Icon(Icons.copy_rounded,
                                    size: 18, color: c.muted),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'مشاركة',
                                onPressed: () => Share.share(
                                  item.source.isNotEmpty
                                      ? '${item.content}\n\n(${item.source})'
                                      : item.content,
                                ),
                                icon: Icon(Icons.share_rounded,
                                    size: 18, color: c.muted),
                              ),
                              if (done)
                                TextButton(
                                  onPressed: () {
                                    setState(() {
                                      _left.remove(i);
                                      _done.remove(i);
                                    });
                                    widget.onDoneChanged(Set<int>.from(_done));
                                  },
                                  child: const Text('إعادة'),
                                ),
                            ],
                          ),
                        ],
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
