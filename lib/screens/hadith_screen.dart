import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../services/hadith_service.dart';
import '../theme/app_theme.dart';
import '../widgets/photo_card.dart';
import '../widgets/ambient_soft_backdrop.dart';

class HadithScreen extends StatefulWidget {
  const HadithScreen({super.key});

  @override
  State<HadithScreen> createState() => _HadithScreenState();
}

class _HadithScreenState extends State<HadithScreen> {
  String _collection = 'bukhari';
  String _query = '';
  bool _loading = false;
  String? _error;
  List<HadithEntry> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await HadithService.loadCollection(_collection);
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'مكتبة الحديث تحتاج اتصالاً بالإنترنت.\nشغّل الإنترنت ثم اضغط إعادة المحاولة.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    final normQ = HadithEntry.normalizeArabic(_query.trim());
    final filtered = normQ.isEmpty
        ? _items
        : _items.where((h) {
            return h.normalized.contains(normQ) ||
                h.number.toString() == _query.trim();
          }).toList();

    return AmbientSoftBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('مكتبة الحديث الشريف')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Column(
              children: [
                TaaaPhotoBackdrop(
                  assetPath: TaaaPhotos.hadithLibrary,
                  fallbackIcon: Icons.menu_book_outlined,
                  alignment: const Alignment(0.0, 0.0),
                  borderRadius: 18,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                  scrimColors: [
                    const Color(0xFF0A1631).withValues(alpha: 0.48),
                    const Color(0xFF0A1631).withValues(alpha: 0.88),
                  ],
                  child: Row(
                    children: [
                      const Icon(Icons.menu_book_outlined,
                          color: Color(0xFFD8E2F0), size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'مكتبة الحديث النبوي الشريف',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'صحيح البخاري وصحيح مسلم • بحث فوري ونسخ ومشاركة',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _tabChip('bukhari', 'صحيح البخاري'),
                    const SizedBox(width: 8),
                    _tabChip('muslim', 'صحيح مسلم'),
                    const Spacer(),
                    if (!_loading && _error == null)
                      Text(
                        '${filtered.length} حديث',
                        style: TextStyle(fontSize: 12, color: c.muted),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'ابحث في نص الحديث أو رقمه…',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: c.main),
                        const SizedBox(height: 12),
                        Text(
                          'جارٍ تحميل ${_collection == 'bukhari' ? 'صحيح البخاري' : 'صحيح مسلم'}…',
                          style: TextStyle(color: c.muted),
                        ),
                      ],
                    ),
                  )
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.wifi_off_rounded,
                                  size: 48, color: c.muted),
                              const SizedBox(height: 12),
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: c.text,
                                  fontSize: 15,
                                  height: 1.7,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: _load,
                                icon: const Icon(Icons.refresh_rounded, size: 18),
                                label: const Text('إعادة المحاولة'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          28 + MediaQuery.viewPaddingOf(context).bottom,
                        ),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final h = filtered[i];
                          final bookLabel = _collection == 'bukhari'
                              ? 'صحيح البخاري'
                              : 'صحيح مسلم';
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(15),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: c.soft,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          '$bookLabel • رقم ${h.number}',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: c.main,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () {
                                          Clipboard.setData(
                                            ClipboardData(
                                              text:
                                                  '${h.text}\n($bookLabel - ${h.number})',
                                            ),
                                          );
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                                content: Text('تم نسخ الحديث')),
                                          );
                                        },
                                        icon: Icon(Icons.copy_rounded,
                                            size: 18, color: c.muted),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => Share.share(
                                            '${h.text}\n($bookLabel - ${h.number})'),
                                        icon: Icon(Icons.share_rounded,
                                            size: 18, color: c.muted),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    h.text,
                                    style: TextStyle(
                                      color: c.text,
                                      fontSize: 15.5,
                                      height: 1.85,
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
      ),
    ),
    );
  }

  Widget _tabChip(String key, String label) {
    final c = context.appColors;
    final active = _collection == key;
    return ChoiceChip(
      selected: active,
      showCheckmark: false,
      selectedColor: c.main,
      backgroundColor: c.card,
      side: BorderSide(color: active ? c.main : c.line),
      label: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: active ? (c.isDark ? c.bg : Colors.white) : c.text,
        ),
      ),
      onSelected: (_) {
        if (_collection == key) return;
        setState(() => _collection = key);
        _load();
      },
    );
  }
}
