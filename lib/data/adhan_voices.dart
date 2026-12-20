class AdhanVoice {
  final String id;
  final String name;
  final String file;
  final int sizeBytes;
  final bool bundled;
  final bool fajr;

  const AdhanVoice({
    required this.id,
    required this.name,
    required this.file,
    required this.sizeBytes,
    this.bundled = false,
    this.fajr = false,
  });

  String get sizeLabel => '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  String get remoteUrl =>
      'https://raw.githubusercontent.com/royalmohand44-arch/-/main/adhan-packs/$file';
}

const String kDefaultAdhanId = 'nasser-al-qatami';

const List<AdhanVoice> kAdhanVoices = [
  AdhanVoice(
    id: 'nasser-al-qatami',
    name: 'ناصر القطامي',
    file: 'nasser-al-qatami.mp3',
    sizeBytes: 1114906,
    bundled: true,
  ),
  AdhanVoice(
    id: 'makkah',
    name: 'أذان الحرم المكي',
    file: 'makkah.mp3',
    sizeBytes: 404928,
  ),
  AdhanVoice(
    id: 'mishary-alafasy',
    name: 'مشاري راشد العفاسي',
    file: 'mishary-alafasy.mp3',
    sizeBytes: 1924493,
  ),
  AdhanVoice(
    id: 'abdel-baset',
    name: 'عبد الباسط عبد الصمد',
    file: 'abdel-baset.mp3',
    sizeBytes: 401544,
  ),
  AdhanVoice(
    id: 'al-minshawi',
    name: 'محمد صديق المنشاوي',
    file: 'al-minshawi.mp3',
    sizeBytes: 503136,
  ),
  AdhanVoice(
    id: 'mohammad-rifaat',
    name: 'محمد رفعت',
    file: 'mohammad-rifaat.mp3',
    sizeBytes: 407304,
  ),
  AdhanVoice(
    id: 'ahmad-nuyne',
    name: 'أحمد نعينع',
    file: 'ahmad-nuyne.mp3',
    sizeBytes: 420120,
  ),
  AdhanVoice(
    id: 'ibrahim-al-arkani',
    name: 'إبراهيم الأركاني',
    file: 'ibrahim-al-arkani.mp3',
    sizeBytes: 1924702,
  ),
  AdhanVoice(
    id: 'majed-al-hamathani',
    name: 'ماجد الهمداني',
    file: 'majed-al-hamathani.mp3',
    sizeBytes: 1808091,
  ),
  AdhanVoice(
    id: 'hamad-deghreri',
    name: 'حمد الدغريري',
    file: 'hamad-deghreri.mp3',
    sizeBytes: 1289195,
  ),
  AdhanVoice(
    id: 'mansoor-az-zahrani',
    name: 'منصور الزهراني',
    file: 'mansoor-az-zahrani.mp3',
    sizeBytes: 1525968,
  ),
  AdhanVoice(
    id: 'hamdan-almalki',
    name: 'حمدان المالكي',
    file: 'hamdan-almalki.mp3',
    sizeBytes: 4267363,
  ),
  AdhanVoice(
    id: 'suhaib-khatba',
    name: 'صهيب خطبة',
    file: 'suhaib-khatba.mp3',
    sizeBytes: 732264,
  ),
  AdhanVoice(
    id: 'fajr-malek-chebae',
    name: 'أذان الفجر — مالك شيبة',
    file: 'fajr-malek-chebae.mp3',
    sizeBytes: 2002442,
    fajr: true,
  ),
];

AdhanVoice findAdhanVoice(String id) {
  return kAdhanVoices.firstWhere(
    (v) => v.id == id,
    orElse: () => kAdhanVoices.first,
  );
}
