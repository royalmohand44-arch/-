import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../models/quran_models.dart';
import 'data_repository.dart';

/// Exact page-by-page QCF4 Hafs reader data.
///
/// The glyph data and page-line map are fetched from the official Am9li9
/// QCF4 dataset and cached locally. The supplied Elgharib TTF archive is
/// accessed with HTTP byte ranges, so only the font for the page being opened
/// is downloaded (not the complete 62 MB archive).
class Qcf4PageGlyph {
  final int codePoint;
  final Verse verse;

  const Qcf4PageGlyph({required this.codePoint, required this.verse});

  String get character => String.fromCharCode(codePoint);
}

class Qcf4PageLine {
  final List<Qcf4PageGlyph> glyphs;
  final Verse? surahStart;

  const Qcf4PageLine({required this.glyphs, this.surahStart});
}

class Qcf4MushafPage {
  final int pageNumber;
  final String fontFamily;
  final List<Qcf4PageLine> lines;
  final Verse? firstVerse;
  final int juz;

  const Qcf4MushafPage({
    required this.pageNumber,
    required this.fontFamily,
    required this.lines,
    required this.firstVerse,
    required this.juz,
  });
}

class _VerseGlyphs {
  final Verse verse;
  final List<int> codePoints;

  const _VerseGlyphs(this.verse, this.codePoints);
}

class _ZipEntry {
  final int compressionMethod;
  final int compressedSize;
  final int uncompressedSize;
  final int localHeaderOffset;

  const _ZipEntry({
    required this.compressionMethod,
    required this.compressedSize,
    required this.uncompressedSize,
    required this.localHeaderOffset,
  });
}

class Qcf4MushafService {
  Qcf4MushafService._();

  static final Qcf4MushafService instance = Qcf4MushafService._();

  static const String _glyphDataUrl =
      'https://am9li9.com/data/QCF4-HafsData-604/qpc-v4-ayah-by-ayah-glyphs.json';
  static const String _pageMapUrl =
      'https://am9li9.com/data/QCF4-HafsData-604/qcf4hafs_page_map.json?v=201.325';

  // This URL points to the exact user-supplied archive. Its entries are read
  // individually using HTTP Range requests; the archive is never downloaded
  // in full by the app.
  static final Uri _fontArchiveUri = Uri.parse(
    'https://d2ol7oe51mr4n9.cloudfront.net/user_3L2tiSq6lQKIkSlGNCrHMMYxz2D/54327e44-1bbd-4d15-b102-57c7ba282600.zip',
  );

  final http.Client _client = http.Client();
  final Map<int, Future<Qcf4MushafPage>> _pageLoads = {};
  final Map<int, Future<void>> _fontLoads = {};
  final Set<int> _loadedFontPages = {};

  Future<void>? _dataLoad;
  Future<Directory>? _cacheDirectory;
  Map<String, dynamic>? _glyphData;
  Map<String, dynamic>? _pageMap;
  Map<String, _ZipEntry>? _zipEntries;

  String fontFamilyForPage(int page) =>
      'QCF4HafsPage${page.toString().padLeft(3, '0')}';

  Future<Qcf4MushafPage> loadPage(int page, DataRepository repository) {
    if (page < 1 || page > 604) {
      return Future.error(RangeError.range(page, 1, 604, 'page'));
    }
    return _pageLoads.putIfAbsent(page, () => _loadPage(page, repository));
  }

  void retryPage(int page) {
    _pageLoads.remove(page);
    // A failed font load is removed inside _loadPageFont, so retry can fetch it.
  }

  /// Counts how many of the 604 QCF4 page fonts are already cached locally.
  Future<int> countCachedFonts() async {
    try {
      final directory = await _getCacheDirectory();
      final fontsDir = Directory('${directory.path}/fonts');
      if (!await fontsDir.exists()) return 0;
      var count = 0;
      await for (final entity in fontsDir.list()) {
        if (entity is File && entity.path.endsWith('.ttf')) {
          count++;
        }
      }
      return count.clamp(0, 604);
    } catch (_) {
      return 0;
    }
  }

  /// Optional on-demand offline caching for all 604 QCF4 Mushaf pages.
  /// Keeps original filenames intact per QCF4 attribution terms.
  Future<int> downloadAllFonts({
    required void Function(int done, int total) onProgress,
    bool Function()? isCancelled,
  }) async {
    await _ensureQcf4Data();
    final directory = await _getCacheDirectory();
    final fontsDir = Directory('${directory.path}/fonts');
    await fontsDir.create(recursive: true);

    var done = 0;
    for (var page = 1; page <= 604; page++) {
      if (isCancelled?.call() ?? false) break;
      final fileName = 'Elgharib-QCF4-H${page.toString().padLeft(3, '0')}.ttf';
      final fontFile = File('${fontsDir.path}/$fileName');
      if (!await fontFile.exists()) {
        try {
          final bytes = await _extractFontFromArchive(fileName);
          await fontFile.writeAsBytes(bytes, flush: true);
        } catch (_) {
          // Skip transient errors; caller can resume later.
        }
      }
      done++;
      onProgress(done, 604);
    }
    return countCachedFonts();
  }

  Future<void> clearCachedFonts() async {
    try {
      final directory = await _getCacheDirectory();
      final fontsDir = Directory('${directory.path}/fonts');
      if (await fontsDir.exists()) {
        await fontsDir.delete(recursive: true);
      }
      _loadedFontPages.clear();
      _fontLoads.clear();
      _pageLoads.clear();
    } catch (_) {}
  }

  Future<Qcf4MushafPage> _loadPage(
    int page,
    DataRepository repository,
  ) async {
    try {
      await _ensureQcf4Data();
      await _loadPageFont(page);

      final rawPage = _pageMap![page.toString()];
      if (rawPage is! Map) {
        throw StateError('بيانات الصفحة $page غير موجودة في خريطة QCF4.');
      }

      final rawLines = rawPage['lines'];
      if (rawLines is! List || rawLines.isEmpty) {
        throw StateError('خريطة سطور الصفحة $page غير صالحة.');
      }

      // Keep the complete expected codepoint sequence for every line.
      // This is stricter than checking line lengths: a page is rejected if
      // even one glyph is out of order or comes from a different encoding.
      final lineCodePoints = rawLines.map((line) {
        if (line is! List) {
          throw StateError('بيانات أحد سطور الصفحة $page غير صالحة.');
        }
        return line.map((value) {
          if (value is! num) {
            throw StateError('رمز غير رقمي في خريطة الصفحة $page.');
          }
          return value.toInt();
        }).toList(growable: false);
      }).toList(growable: false);
      final lineLengths = lineCodePoints
          .map((line) => line.length)
          .toList(growable: false);

      final verseLookup = <String, Verse>{
        for (final verse in repository.allVerses)
          '${verse.surahId}:${verse.num}': verse,
      };
      final surahNames = <int, String>{
        for (final surah in repository.surahs) surah.id: surah.name,
      };

      final pageRows = _glyphData!.entries
          .where((entry) {
            final value = entry.value;
            return value is Map &&
                value['page_number'] is num &&
                (value['page_number'] as num).toInt() == page;
          })
          .map((entry) => Map<String, dynamic>.from(entry.value as Map))
          .toList()
        ..sort((a, b) {
          final s = (a['surah'] as num).toInt();
          final t = (b['surah'] as num).toInt();
          if (s != t) return s.compareTo(t);
          return (a['ayah'] as num).toInt().compareTo(
                (b['ayah'] as num).toInt(),
              );
        });

      if (pageRows.isEmpty) {
        throw StateError('لا توجد آيات مرتبطة بالصفحة $page في بيانات QCF4.');
      }

      final verseGlyphs = <_VerseGlyphs>[];
      for (final row in pageRows) {
        final surahId = (row['surah'] as num).toInt();
        final ayah = (row['ayah'] as num).toInt();
        final key = '$surahId:$ayah';
        final existing = verseLookup[key];
        final rawText = (row['text'] ?? '').toString();
        final codePoints = rawText.runes.where((cp) => !_isWhitespace(cp)).toList();

        if (codePoints.isEmpty) {
          throw StateError('نص الرموز فارغ للآية $key في الصفحة $page.');
        }

        final verse = Verse(
          id: existing?.id ?? (row['id'] as num?)?.toInt() ?? 0,
          surahId: surahId,
          surahName: existing?.surahName ?? surahNames[surahId] ?? 'سورة $surahId',
          text: existing?.text ?? '',
          page: page,
          juz: existing?.juz ?? 1,
          num: ayah,
        );
        verseGlyphs.add(_VerseGlyphs(verse, codePoints));
      }

      final expectedGlyphs = lineLengths.fold<int>(0, (sum, value) => sum + value);
      final actualGlyphs = verseGlyphs.fold<int>(
        0,
        (sum, verse) => sum + verse.codePoints.length,
      );
      if (expectedGlyphs != actualGlyphs) {
        throw StateError(
          'فشل التحقق من الصفحة $page: خريطة السطور تتوقع $expectedGlyphs رمزًا، '
          'لكن بيانات الآيات تحتوي على $actualGlyphs.',
        );
      }

      final lines = <Qcf4PageLine>[];
      var verseIndex = 0;
      var tokenOffset = 0;

      for (var lineIndex = 0; lineIndex < lineCodePoints.length; lineIndex++) {
        final expectedLine = lineCodePoints[lineIndex];
        final lineLength = lineLengths[lineIndex];
        while (verseIndex < verseGlyphs.length &&
            verseGlyphs[verseIndex].codePoints.isEmpty) {
          verseIndex++;
          tokenOffset = 0;
        }

        Verse? surahStart;
        if (verseIndex < verseGlyphs.length &&
            tokenOffset == 0 &&
            verseGlyphs[verseIndex].verse.num == 1) {
          surahStart = verseGlyphs[verseIndex].verse;
        }

        var remaining = lineLength;
        final lineGlyphs = <Qcf4PageGlyph>[];

        while (remaining > 0) {
          if (verseIndex >= verseGlyphs.length) {
            throw StateError('انتهت رموز الآيات قبل اكتمال سطور الصفحة $page.');
          }

          final source = verseGlyphs[verseIndex];
          final available = source.codePoints.length - tokenOffset;
          final take = min(remaining, available);

          for (var i = 0; i < take; i++) {
            final codePoint = source.codePoints[tokenOffset + i];
            final expectedCodePoint = expectedLine[lineGlyphs.length];
            if (codePoint != expectedCodePoint) {
              throw StateError(
                'عدم تطابق رمز الصفحة $page في السطر ' +
                    (lineIndex + 1).toString() +
                    '، الموضع ' +
                    (lineGlyphs.length + 1).toString() +
                    '.',
              );
            }
            lineGlyphs.add(
              Qcf4PageGlyph(
                codePoint: codePoint,
                verse: source.verse,
              ),
            );
          }

          tokenOffset += take;
          remaining -= take;

          if (tokenOffset >= source.codePoints.length) {
            verseIndex++;
            tokenOffset = 0;
          }
        }

        lines.add(Qcf4PageLine(glyphs: lineGlyphs, surahStart: surahStart));
      }

      if (verseIndex != verseGlyphs.length || tokenOffset != 0) {
        throw StateError('يوجد فائض في رموز الصفحة $page بعد بناء سطورها.');
      }

      return Qcf4MushafPage(
        pageNumber: page,
        fontFamily: fontFamilyForPage(page),
        lines: lines,
        firstVerse: verseGlyphs.first.verse,
        juz: verseGlyphs.first.verse.juz,
      );
    } catch (_) {
      _pageLoads.remove(page);
      rethrow;
    }
  }

  static bool _isWhitespace(int codePoint) =>
      codePoint == 0x09 ||
      codePoint == 0x0A ||
      codePoint == 0x0D ||
      codePoint == 0x20 ||
      codePoint == 0xA0;

  Future<void> _ensureQcf4Data() {
    if (_glyphData != null && _pageMap != null) {
      return Future.value();
    }
    return _dataLoad ??= _loadQcf4Data();
  }

  Future<void> _loadQcf4Data() async {
    try {
      final directory = await _getCacheDirectory();
      final glyphFile = File('${directory.path}/qpc-v4-ayah-by-ayah-glyphs.json');
      final pageMapFile = File('${directory.path}/qcf4hafs_page_map.json');

      final glyphRaw = await _readCachedOrDownload(
        glyphFile,
        Uri.parse(_glyphDataUrl),
      );
      final pageMapRaw = await _readCachedOrDownload(
        pageMapFile,
        Uri.parse(_pageMapUrl),
      );

      final glyphDecoded = jsonDecode(glyphRaw);
      final pageMapDecoded = jsonDecode(pageMapRaw);
      if (glyphDecoded is! Map || pageMapDecoded is! Map) {
        throw const FormatException('صيغة بيانات QCF4 غير متوقعة.');
      }

      _glyphData = Map<String, dynamic>.from(glyphDecoded);
      _pageMap = Map<String, dynamic>.from(pageMapDecoded);
      if (!_pageMap!.containsKey('604') || !_pageMap!.containsKey('1')) {
        throw const FormatException('خريطة صفحات QCF4 غير مكتملة.');
      }
    } catch (_) {
      _dataLoad = null;
      rethrow;
    }
  }

  Future<String> _readCachedOrDownload(File file, Uri uri) async {
    if (await file.exists()) {
      final cached = await file.readAsString();
      if (cached.isNotEmpty) return cached;
    }

    final response = await _client.get(uri).timeout(const Duration(seconds: 45));
    if (response.statusCode != 200) {
      throw HttpException(
        'تعذر تحميل بيانات المصحف (HTTP ${response.statusCode}).',
        uri: uri,
      );
    }

    final body = utf8.decode(response.bodyBytes);
    await file.parent.create(recursive: true);
    await file.writeAsString(body, flush: true);
    return body;
  }

  Future<void> _loadPageFont(int page) {
    if (_loadedFontPages.contains(page)) return Future.value();
    return _fontLoads.putIfAbsent(page, () async {
      try {
        final directory = await _getCacheDirectory();
        final fileName = 'Elgharib-QCF4-H${page.toString().padLeft(3, '0')}.ttf';
        final fontFile = File('${directory.path}/fonts/$fileName');
        Uint8List bytes;

        if (await fontFile.exists()) {
          bytes = await fontFile.readAsBytes();
        } else {
          bytes = await _extractFontFromArchive(fileName);
          await fontFile.parent.create(recursive: true);
          await fontFile.writeAsBytes(bytes, flush: true);
        }

        final family = fontFamilyForPage(page);
        final loader = FontLoader(family);
        loader.addFont(
          Future<ByteData>.value(ByteData.sublistView(bytes)),
        );
        await loader.load();
        _loadedFontPages.add(page);
      } catch (_) {
        _fontLoads.remove(page);
        rethrow;
      }
    });
  }

  Future<Uint8List> _extractFontFromArchive(String fileName) async {
    final entries = await _loadZipDirectory();
    final entry = entries[fileName];
    if (entry == null) {
      throw StateError('ملف الخط $fileName غير موجود داخل الحزمة المرفوعة.');
    }

    final localHeader = await _getRange(
      entry.localHeaderOffset,
      entry.localHeaderOffset + 29,
    );
    final header = ByteData.sublistView(localHeader);
    if (header.getUint32(0, Endian.little) != 0x04034b50) {
      throw const FormatException('ترويسة ملف الخط داخل ZIP غير صالحة.');
    }

    final fileNameLength = header.getUint16(26, Endian.little);
    final extraLength = header.getUint16(28, Endian.little);
    final dataOffset = entry.localHeaderOffset + 30 + fileNameLength + extraLength;

    final compressed = await _getRange(
      dataOffset,
      dataOffset + entry.compressedSize - 1,
    );

    late Uint8List output;
    switch (entry.compressionMethod) {
      case 0:
        output = compressed;
        break;
      case 8:
        output = Uint8List.fromList(
          ZLibDecoder(raw: true).convert(compressed),
        );
        break;
      default:
        throw UnsupportedError(
          'طريقة ضغط ZIP غير مدعومة: ${entry.compressionMethod}.',
        );
    }

    if (output.length != entry.uncompressedSize) {
      throw const FormatException('حجم ملف الخط بعد فك الضغط غير مطابق.');
    }
    return output;
  }

  Future<Map<String, _ZipEntry>> _loadZipDirectory() async {
    if (_zipEntries != null) return _zipEntries!;

    final head = await _client.head(_fontArchiveUri).timeout(
          const Duration(seconds: 30),
        );
    if (head.statusCode < 200 || head.statusCode >= 300) {
      throw HttpException('تعذر الوصول إلى حزمة خطوط QCF4.');
    }

    final archiveSize = int.tryParse(head.headers['content-length'] ?? '');
    if (archiveSize == null || archiveSize < 22) {
      throw const FormatException('حجم حزمة الخطوط غير معروف.');
    }

    final tailStart = max(0, archiveSize - 65557);
    final tail = await _getRange(tailStart, archiveSize - 1);
    final eocdOffset = _findLastSignature(tail, 0x06054b50);
    if (eocdOffset < 0 || eocdOffset + 22 > tail.length) {
      throw const FormatException('تعذر العثور على نهاية فهرس ZIP.');
    }

    final tailData = ByteData.sublistView(tail);
    final centralSize = tailData.getUint32(eocdOffset + 12, Endian.little);
    final centralOffset = tailData.getUint32(eocdOffset + 16, Endian.little);
    if (centralSize == 0xffffffff || centralOffset == 0xffffffff) {
      throw UnsupportedError('حزم ZIP ذات فهرس ZIP64 غير مدعومة.');
    }

    final centralDirectory = await _getRange(
      centralOffset,
      centralOffset + centralSize - 1,
    );
    final data = ByteData.sublistView(centralDirectory);
    final entries = <String, _ZipEntry>{};
    var offset = 0;

    while (offset + 46 <= centralDirectory.length) {
      if (data.getUint32(offset, Endian.little) != 0x02014b50) break;

      final method = data.getUint16(offset + 10, Endian.little);
      final compressedSize = data.getUint32(offset + 20, Endian.little);
      final uncompressedSize = data.getUint32(offset + 24, Endian.little);
      final nameLength = data.getUint16(offset + 28, Endian.little);
      final extraLength = data.getUint16(offset + 30, Endian.little);
      final commentLength = data.getUint16(offset + 32, Endian.little);
      final localOffset = data.getUint32(offset + 42, Endian.little);

      final nameStart = offset + 46;
      final nameEnd = nameStart + nameLength;
      if (nameEnd > centralDirectory.length) {
        throw const FormatException('اسم ملف غير مكتمل داخل فهرس ZIP.');
      }
      final name = ascii.decode(
        centralDirectory.sublist(nameStart, nameEnd),
        allowInvalid: true,
      );

      if (name.endsWith('.ttf') && name.startsWith('Elgharib-QCF4-H')) {
        entries[name] = _ZipEntry(
          compressionMethod: method,
          compressedSize: compressedSize,
          uncompressedSize: uncompressedSize,
          localHeaderOffset: localOffset,
        );
      }

      offset = nameEnd + extraLength + commentLength;
    }

    if (entries.length != 604) {
      throw FormatException(
        'حزمة الخطوط لا تحتوي على 604 ملفات TTF؛ الموجود ${entries.length}.',
      );
    }

    _zipEntries = entries;
    return entries;
  }

  int _findLastSignature(Uint8List bytes, int signature) {
    if (bytes.length < 4) return -1;
    final data = ByteData.sublistView(bytes);
    for (var offset = bytes.length - 22; offset >= 0; offset--) {
      if (data.getUint32(offset, Endian.little) == signature) return offset;
    }
    return -1;
  }

  Future<Uint8List> _getRange(int start, int end) async {
    if (start < 0 || end < start) {
      throw RangeError('نطاق تنزيل غير صالح: $start-$end');
    }
    final response = await _client
        .get(
          _fontArchiveUri,
          headers: {'Range': 'bytes=$start-$end'},
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode != 206) {
      throw HttpException(
        'خادم الخطوط لم يدعم التنزيل الجزئي (HTTP ${response.statusCode}).',
      );
    }

    final expectedLength = end - start + 1;
    if (response.bodyBytes.length != expectedLength) {
      throw const FormatException('استجابة تنزيل الخط غير مكتملة.');
    }
    return response.bodyBytes;
  }

  Future<Directory> _getCacheDirectory() {
    return _cacheDirectory ??= getApplicationSupportDirectory().then(
      (root) async {
        final directory = Directory('${root.path}/qcf4_hafs');
        await directory.create(recursive: true);
        return directory;
      },
    );
  }
}
