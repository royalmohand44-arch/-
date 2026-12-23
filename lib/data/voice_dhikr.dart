/// Catalog of authentic human-recorded daily Dhikr audio clips.
/// Source: Official Hisn al-Muslim recordings (dua.gtaf.org) curated via
/// https://github.com/shamsbd71/zikr — 100% real human voice (NO TTS / AI).
class VoiceDhikrItem {
  /// Stable key used for preferences, notification channels & ID hashing.
  final String id;

  /// Android res/raw resource name (without extension) AND assets/audio file stem.
  final String rawName;

  /// Short Arabic label for notification titles and compact chips.
  final String shortTitle;

  /// Full Arabic dhikr text displayed in notifications & settings.
  final String arabicText;

  /// Brief virtue / reminder subtitle.
  final String subtitle;

  /// Approximate clip length in seconds.
  final double seconds;

  /// Default number of reminders per day (0 = off).
  final int defaultDailyCount;

  const VoiceDhikrItem({
    required this.id,
    required this.rawName,
    required this.shortTitle,
    required this.arabicText,
    required this.subtitle,
    required this.seconds,
    required this.defaultDailyCount,
  });

  String get assetPath => 'assets/audio/$rawName.mp3';
  String get channelId => 'taaa_dhikr_voice_${id}_v1';
}

const List<VoiceDhikrItem> kVoiceDhikrCatalog = [
  VoiceDhikrItem(
    id: 'salawat',
    rawName: 'dhikr_salawat',
    shortTitle: 'الصلاة على النبي ﷺ',
    arabicText: 'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
    subtitle: 'من صلى عليّ صلاةً صلى الله عليه بها عشراً',
    seconds: 4.4,
    defaultDailyCount: 5,
  ),
  VoiceDhikrItem(
    id: 'istighfar',
    rawName: 'dhikr_istighfar',
    shortTitle: 'الاستغفار',
    arabicText: 'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ',
    subtitle: 'مفتاح الفرج والرزق وطمأنينة القلب',
    seconds: 3.9,
    defaultDailyCount: 5,
  ),
  VoiceDhikrItem(
    id: 'tahlil',
    rawName: 'dhikr_tahlil',
    shortTitle: 'لا إله إلا الله',
    arabicText: 'لَا إِلَٰهَ إِلَّا اللَّهُ',
    subtitle: 'أفضل الذكر وأثقله في الميزان',
    seconds: 3.1,
    defaultDailyCount: 3,
  ),
  VoiceDhikrItem(
    id: 'tasbih',
    rawName: 'dhikr_tasbih',
    shortTitle: 'سبحان الله وبحمده',
    arabicText: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
    subtitle: 'كلمتان خفيفتان على اللسان ثقيلتان في الميزان',
    seconds: 3.0,
    defaultDailyCount: 3,
  ),
  VoiceDhikrItem(
    id: 'hawqala',
    rawName: 'dhikr_hawqala',
    shortTitle: 'الحوقلة',
    arabicText: 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
    subtitle: 'كنزٌ من كنوز الجنة',
    seconds: 3.5,
    defaultDailyCount: 2,
  ),
  VoiceDhikrItem(
    id: 'hamdalah',
    rawName: 'dhikr_hamdalah',
    shortTitle: 'الحمد لله',
    arabicText: 'الْحَمْدُ لِلَّهِ',
    subtitle: 'تملأ الميزان وتزيد النعم',
    seconds: 1.5,
    defaultDailyCount: 0,
  ),
  VoiceDhikrItem(
    id: 'takbir',
    rawName: 'dhikr_takbir',
    shortTitle: 'الله أكبر',
    arabicText: 'اللَّهُ أَكْبَرُ',
    subtitle: 'تُشعر القلب بعظمة الله وسكينته',
    seconds: 1.6,
    defaultDailyCount: 0,
  ),
  VoiceDhikrItem(
    id: 'subhanallah',
    rawName: 'dhikr_subhanallah',
    shortTitle: 'سبحان الله',
    arabicText: 'سُبْحَانَ اللَّهِ',
    subtitle: 'تنزيه لله تعالى وغرس في الجنة',
    seconds: 1.4,
    defaultDailyCount: 0,
  ),
  VoiceDhikrItem(
    id: 'istighfar_short',
    rawName: 'dhikr_istighfar_short',
    shortTitle: 'أستغفر الله',
    arabicText: 'أَسْتَغْفِرُ اللَّهَ',
    subtitle: 'تذكير سريع بالاستغفار',
    seconds: 2.0,
    defaultDailyCount: 0,
  ),
  VoiceDhikrItem(
    id: 'hasbunallah',
    rawName: 'dhikr_hasbunallah',
    shortTitle: 'حسبنا الله ونعم الوكيل',
    arabicText: 'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ',
    subtitle: 'تفويض الأمر لله والرضا بقضائه',
    seconds: 4.0,
    defaultDailyCount: 0,
  ),
  VoiceDhikrItem(
    id: 'afw',
    rawName: 'dhikr_afw',
    shortTitle: 'دعاء العفو',
    arabicText: 'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي',
    subtitle: 'من أجمع الأدعية وأحبها إلى الله',
    seconds: 5.3,
    defaultDailyCount: 0,
  ),
  VoiceDhikrItem(
    id: 'tahlil_full',
    rawName: 'dhikr_tahlil_full',
    shortTitle: 'التهليل الكامل',
    arabicText:
        'لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
    subtitle: 'فضل عظيم وحرز من الشيطان',
    seconds: 11.2,
    defaultDailyCount: 0,
  ),
  VoiceDhikrItem(
    id: 'rabbighfir',
    rawName: 'dhikr_rabbighfir',
    shortTitle: 'رب اغفر لي',
    arabicText: 'رَبِّ اغْفِرْ لِي، رَبِّ اغْفِرْ لِي',
    subtitle: 'دعاء المغفرة والرحمة',
    seconds: 3.7,
    defaultDailyCount: 0,
  ),
  VoiceDhikrItem(
    id: 'kalimat',
    rawName: 'dhikr_kalimat',
    shortTitle: 'أعوذ بكلمات الله التامات',
    arabicText: 'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ',
    subtitle: 'تحصين وحفظ بإذن الله',
    seconds: 5.5,
    defaultDailyCount: 0,
  ),
];

Map<String, int> defaultVoiceDhikrCounts() => {
      for (final item in kVoiceDhikrCatalog) item.id: item.defaultDailyCount,
    };

VoiceDhikrItem? findVoiceDhikr(String id) {
  for (final item in kVoiceDhikrCatalog) {
    if (item.id == id) return item;
  }
  return null;
}
