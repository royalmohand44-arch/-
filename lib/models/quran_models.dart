int _toInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is double) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

class Verse {
  final int id;
  final int surahId;
  final String surahName;
  final String text;
  final int page;
  final int juz;
  final int num;

  const Verse({
    required this.id,
    required this.surahId,
    required this.surahName,
    required this.text,
    required this.page,
    required this.juz,
    required this.num,
  });

  factory Verse.fromJson(
      Map<String, dynamic> json, int surahId, String surahName) {
    final id = _toInt(json['id']);
    return Verse(
      id: id,
      surahId: surahId,
      surahName: surahName,
      text: (json['text'] ?? '').toString(),
      page: _toInt(json['page'], 1),
      juz: _toInt(json['juz'], 1),
      num: _toInt(json['num'], id),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'surahId': surahId,
        'surahName': surahName,
        'text': text,
        'page': page,
        'juz': juz,
        'num': num,
      };
}

class Surah {
  final int id;
  final String name;
  final String transliteration;
  final String type;
  final int totalVerses;
  final List<Verse> verses;

  const Surah({
    required this.id,
    required this.name,
    required this.transliteration,
    required this.type,
    required this.totalVerses,
    required this.verses,
  });

  int get startPage => verses.isNotEmpty ? verses.first.page : 1;
  bool get isMeccan => type.toLowerCase() == 'meccan';
  String get typeArabic => isMeccan ? 'مكية' : 'مدنية';

  factory Surah.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as num).toInt();
    final name = (json['name'] ?? '').toString();
    final rawVerses = (json['verses'] as List<dynamic>? ?? []);
    return Surah(
      id: id,
      name: name,
      transliteration: (json['transliteration'] ?? '').toString(),
      type: (json['type'] ?? 'meccan').toString(),
      totalVerses: (json['total_verses'] as num?)?.toInt() ?? rawVerses.length,
      verses: rawVerses
          .map((v) => Verse.fromJson(v as Map<String, dynamic>, id, name))
          .toList(),
    );
  }
}
