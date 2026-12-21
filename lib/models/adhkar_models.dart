class ZikrItem {
  final int type;
  final int count;
  final String content;

  const ZikrItem({
    required this.type,
    required this.count,
    required this.content,
  });

  factory ZikrItem.fromJson(Map<String, dynamic> json) {
    return ZikrItem(
      type: (json['type'] as num?)?.toInt() ?? 0,
      count: (json['count'] as num?)?.toInt() ?? 1,
      content: (json['content'] ?? '').toString(),
    );
  }
}

class HisnItem {
  final String name;
  final String content;
  final int count;
  final String source;

  const HisnItem({
    required this.name,
    required this.content,
    required this.count,
    this.source = '',
  });

  /// Diacritic-stripped Arabic chapter name for reliable grouping & search.
  String get normalizedName => stripArabicTashkeel(name);

  static String stripArabicTashkeel(String s) {
    return s
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '')
        .trim();
  }

  factory HisnItem.fromJson(Map<String, dynamic> json) {
    return HisnItem(
      name: (json['name'] ?? '').toString().trim(),
      content: (json['content'] ?? '')
          .toString()
          .replaceAll('\r\n', '\n')
          .trim(),
      count: (json['count'] as num?)?.toInt() ?? 1,
      source: (json['source'] ?? '').toString().trim(),
    );
  }
}

class AllahName {
  final String name;
  final String meaning;

  const AllahName({required this.name, required this.meaning});

  factory AllahName.fromJson(Map<String, dynamic> json) {
    return AllahName(
      name: (json['name'] ?? '').toString(),
      meaning: (json['meaning'] ?? '').toString(),
    );
  }
}
