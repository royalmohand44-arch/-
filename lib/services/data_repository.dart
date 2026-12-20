import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/adhkar_models.dart';
import '../models/quran_models.dart';
import 'cache_service.dart';

class DataRepository {
  final CacheService cache;

  DataRepository(this.cache);

  List<Surah> surahs = [];
  Map<int, List<Verse>> pages = {};
  List<Verse> allVerses = [];
  List<ZikrItem> adhkar = [];
  List<HisnItem> hisn = [];
  List<AllahName> names = [];
  bool loaded = false;

  Future<void> loadAll() async {
    if (loaded) return;

    // 1. Quran JSON (cached in Hive for instant offline loads)
    String? rawQuran = cache.quranBox.get('quran_json') as String?;
    if (rawQuran == null || rawQuran.isEmpty) {
      rawQuran = await rootBundle.loadString('assets/data/quran.json');
      await cache.quranBox.put('quran_json', rawQuran);
    }
    final quranList = jsonDecode(rawQuran) as List<dynamic>;
    surahs = quranList
        .map((e) => Surah.fromJson(e as Map<String, dynamic>))
        .toList();

    pages = {};
    allVerses = [];
    for (final s in surahs) {
      for (final v in s.verses) {
        allVerses.add(v);
        pages.putIfAbsent(v.page, () => []).add(v);
      }
    }

    // 2. Adhkar JSON
    String? rawAdhkar = cache.adhkarBox.get('adhkar_json') as String?;
    if (rawAdhkar == null || rawAdhkar.isEmpty) {
      rawAdhkar = await rootBundle.loadString('assets/data/adhkar.json');
      await cache.adhkarBox.put('adhkar_json', rawAdhkar);
    }
    adhkar = (jsonDecode(rawAdhkar) as List<dynamic>)
        .map((e) => ZikrItem.fromJson(e as Map<String, dynamic>))
        .toList();

    // 3. Hisn Al-Muslim JSON
    String? rawHisn = cache.adhkarBox.get('hisn_json') as String?;
    if (rawHisn == null || rawHisn.isEmpty) {
      rawHisn = await rootBundle.loadString('assets/data/hisn.json');
      await cache.adhkarBox.put('hisn_json', rawHisn);
    }
    hisn = (jsonDecode(rawHisn) as List<dynamic>)
        .map((e) => HisnItem.fromJson(e as Map<String, dynamic>))
        .toList();

    // 4. 99 Names of Allah
    final rawNames = await rootBundle.loadString('assets/data/names.json');
    names = (jsonDecode(rawNames) as List<dynamic>)
        .map((e) => AllahName.fromJson(e as Map<String, dynamic>))
        .toList();

    loaded = true;
  }

  Verse dailyVerse() {
    if (allVerses.isEmpty) {
      return const Verse(
        id: 1,
        surahId: 1,
        surahName: 'الفاتحة',
        text: 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
        page: 1,
        juz: 1,
        num: 1,
      );
    }
    final now = DateTime.now();
    final daySeed = now.year * 372 + now.month * 31 + now.day;
    return allVerses[daySeed % allVerses.length];
  }
}
