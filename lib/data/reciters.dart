class ReciterOption {
  final String id;
  final String name;
  final String baseUrl;
  final String subtitle;

  const ReciterOption({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.subtitle,
  });

  String surahUrl(int surahId) {
    final padded = surahId.toString().padLeft(3, '0');
    return '$baseUrl/$padded.mp3';
  }
}

class RadioStation {
  final String id;
  final String name;
  final String url;

  const RadioStation({required this.id, required this.name, required this.url});
}

const List<ReciterOption> kReciters = [
  ReciterOption(
    id: 'alafasy',
    name: 'مشاري راشد العفاسي',
    baseUrl: 'https://server8.mp3quran.net/afs',
    subtitle: 'حفص عن عاصم',
  ),
  ReciterOption(
    id: 'husary',
    name: 'محمود خليل الحصري',
    baseUrl: 'https://server13.mp3quran.net/husr',
    subtitle: 'حفص عن عاصم',
  ),
  ReciterOption(
    id: 'abdulbasit',
    name: 'عبد الباسط عبد الصمد',
    baseUrl: 'https://server7.mp3quran.net/basit/Almusshaf-Al-Mojawwad',
    subtitle: 'مجود',
  ),
  ReciterOption(
    id: 'minshawi',
    name: 'محمد صديق المنشاوي',
    baseUrl: 'https://server10.mp3quran.net/minsh',
    subtitle: 'مرتل',
  ),
  ReciterOption(
    id: 'maher',
    name: 'ماهر المعيقلي',
    baseUrl: 'https://server12.mp3quran.net/maher',
    subtitle: 'حفص عن عاصم',
  ),
  ReciterOption(
    id: 'shuraym',
    name: 'سعود الشريم',
    baseUrl: 'https://server7.mp3quran.net/shur',
    subtitle: 'حفص عن عاصم',
  ),
  ReciterOption(
    id: 'shatri',
    name: 'أبو بكر الشاطري',
    baseUrl: 'https://server11.mp3quran.net/shatri',
    subtitle: 'حفص عن عاصم',
  ),
];

const List<RadioStation> kRadios = [
  RadioStation(
    id: 'quran_cairo',
    name: 'إذاعة القرآن الكريم — القاهرة',
    url: 'https://stream.radiojar.com/8s5u5tpdtwzuv',
  ),
  RadioStation(
    id: 'quran_makkah',
    name: 'إذاعة القرآن الكريم — السعودية',
    url: 'https://backup.qurango.net/radio/mix',
  ),
  RadioStation(
    id: 'ruqyah',
    name: 'إذاعة الرقية الشرعية',
    url: 'https://backup.qurango.net/radio/roqiah',
  ),
  RadioStation(
    id: 'tafsir',
    name: 'إذاعة تفسير القرآن الكريم',
    url: 'https://backup.qurango.net/radio/mukhtasartafsir',
  ),
];
