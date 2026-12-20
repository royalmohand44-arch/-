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

  const HisnItem({
    required this.name,
    required this.content,
    required this.count,
  });

  factory HisnItem.fromJson(Map<String, dynamic> json) {
    return HisnItem(
      name: (json['name'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      count: (json['count'] as num?)?.toInt() ?? 1,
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
