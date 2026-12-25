import 'dart:async';
import 'dart:io';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import '../data/adhan_voices.dart';

class AudioService extends ChangeNotifier {
  final AudioPlayer _player = AudioPlayer();

  String? currentTitle;
  String? currentSubtitle;
  String? currentId;
  /// Currently playing ayah key `"surah:ayah"`, or null if not playing an ayah.
  String? playingAyahKey;
  /// Invoked when an individual ayah finishes so the reader can auto-advance.
  VoidCallback? onAyahCompleted;
  bool isAzan = false;
  bool isPlaying = false;
  bool isLoading = false;
  Duration position = Duration.zero;
  Duration duration = Duration.zero;

  final Set<String> downloadedVoices = {kDefaultAdhanId};
  final Map<String, int> downloadProgress = {};

  /// Downloaded Quran surah keys: "<reciterId>:<surahId>"
  final Set<String> downloadedSurahs = {};
  final Map<String, int> surahDownloadProgress = {};

  /// Sleep timer state
  Timer? _sleepTimer;
  Timer? _sleepTicker;
  DateTime? sleepEndsAt;

  Duration? get sleepRemaining {
    if (sleepEndsAt == null) return null;
    final left = sleepEndsAt!.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  Future<void> init() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
    } catch (_) {}

    _player.playingStream.listen((playing) {
      isPlaying = playing;
      notifyListeners();
    });
    _player.processingStateStream.listen((state) {
      isLoading = state == ProcessingState.loading ||
          state == ProcessingState.buffering;
      if (state == ProcessingState.completed) {
        final hadAyahCallback = playingAyahKey != null && onAyahCompleted != null;
        isPlaying = false;
        isAzan = false;
        position = Duration.zero;
        if (hadAyahCallback) {
          final cb = onAyahCompleted;
          playingAyahKey = null;
          notifyListeners();
          cb?.call();
          return;
        }
        playingAyahKey = null;
      }
      notifyListeners();
    });
    _player.positionStream.listen((pos) {
      position = pos;
      notifyListeners();
    });
    _player.durationStream.listen((dur) {
      duration = dur ?? Duration.zero;
      notifyListeners();
    });

    await refreshDownloadedVoices();
    await refreshDownloadedSurahs();
  }

  void setSleepTimer(int minutes) {
    cancelSleepTimer();
    if (minutes <= 0) return;
    sleepEndsAt = DateTime.now().add(Duration(minutes: minutes));
    _sleepTimer = Timer(Duration(minutes: minutes), () async {
      await stop();
      cancelSleepTimer();
    });
    _sleepTicker = Timer.periodic(const Duration(seconds: 15), (_) {
      if (sleepEndsAt == null) return;
      notifyListeners();
    });
    notifyListeners();
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTicker?.cancel();
    _sleepTimer = null;
    _sleepTicker = null;
    sleepEndsAt = null;
    notifyListeners();
  }

  Future<Directory> _adhanDir() async {
    final doc = await getApplicationDocumentsDirectory();
    final dir = Directory('${doc.path}/adhan_voices');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<File> _voiceFile(AdhanVoice voice) async {
    final dir = await _adhanDir();
    return File('${dir.path}/${voice.file}');
  }

  Future<Directory> _surahDir(String reciterId) async {
    final doc = await getApplicationDocumentsDirectory();
    final dir = Directory('${doc.path}/quran_surahs/$reciterId');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<File> _surahFile(String reciterId, int surahId) async {
    final dir = await _surahDir(reciterId);
    return File('${dir.path}/${surahId.toString().padLeft(3, '0')}.mp3');
  }

  String surahKey(String reciterId, int surahId) => '$reciterId:$surahId';

  bool isSurahDownloaded(String reciterId, int surahId) =>
      downloadedSurahs.contains(surahKey(reciterId, surahId));

  Future<void> refreshDownloadedSurahs() async {
    downloadedSurahs.clear();
    try {
      final doc = await getApplicationDocumentsDirectory();
      final root = Directory('${doc.path}/quran_surahs');
      if (!await root.exists()) return;
      await for (final recDir in root.list()) {
        if (recDir is! Directory) continue;
        final recId = recDir.path.split(Platform.pathSeparator).last;
        await for (final f in recDir.list()) {
          if (f is! File || !f.path.endsWith('.mp3')) continue;
          if (await f.length() < 4096) continue;
          final base = f.path.split(Platform.pathSeparator).last.replaceAll('.mp3', '');
          final sId = int.tryParse(base);
          if (sId != null) downloadedSurahs.add(surahKey(recId, sId));
        }
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<bool> downloadSurah({
    required String reciterId,
    required int surahId,
    required String url,
  }) async {
    final key = surahKey(reciterId, surahId);
    if (surahDownloadProgress.containsKey(key)) return false;
    surahDownloadProgress[key] = 1;
    notifyListeners();

    File? target;
    try {
      final client = http.Client();
      final req = http.Request('GET', Uri.parse(url));
      final res = await client.send(req).timeout(const Duration(seconds: 60));
      if (res.statusCode != 200) {
        surahDownloadProgress.remove(key);
        notifyListeners();
        client.close();
        return false;
      }
      final total = res.contentLength ?? 0;
      target = await _surahFile(reciterId, surahId);
      final sink = target.openWrite();
      var received = 0;
      await for (final chunk in res.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          surahDownloadProgress[key] =
              ((received / total) * 100).clamp(1, 99).round();
          notifyListeners();
        }
      }
      await sink.flush();
      await sink.close();
      client.close();

      downloadedSurahs.add(key);
      surahDownloadProgress.remove(key);
      notifyListeners();
      return true;
    } catch (_) {
      if (target != null && await target.exists()) {
        try {
          await target.delete();
        } catch (_) {}
      }
      surahDownloadProgress.remove(key);
      notifyListeners();
      return false;
    }
  }

  Future<void> deleteSurah({
    required String reciterId,
    required int surahId,
  }) async {
    final key = surahKey(reciterId, surahId);
    try {
      final f = await _surahFile(reciterId, surahId);
      if (await f.exists()) await f.delete();
      downloadedSurahs.remove(key);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> playSurah({
    required String reciterId,
    required int surahId,
    required String title,
    required String subtitle,
    required String url,
  }) async {
    final id = 'surah:$reciterId:$surahId';
    final key = surahKey(reciterId, surahId);
    if (downloadedSurahs.contains(key)) {
      try {
        final f = await _surahFile(reciterId, surahId);
        if (await f.exists() && await f.length() > 4096) {
          await _player.stop();
          currentId = id;
          currentTitle = title;
          currentSubtitle = '$subtitle • بدون إنترنت';
          isAzan = false;
          notifyListeners();
          await _player.setFilePath(f.path);
          await _player.play();
          return;
        }
      } catch (_) {}
    }
    await playStream(id: id, title: title, subtitle: subtitle, url: url);
  }

  /// Returns the on-device file for a selected downloaded Adhan voice.
  /// A null result means the bundled default voice should be used.
  Future<String?> getAdhanVoicePath(String voiceId) async {
    final voice = findAdhanVoice(voiceId);
    if (voice.bundled) return null;
    try {
      final file = await _voiceFile(voice);
      if (await file.exists() && await file.length() > 1024) return file.path;
    } catch (_) {}
    return null;
  }

  Future<void> refreshDownloadedVoices() async {
    downloadedVoices
      ..clear()
      ..add(kDefaultAdhanId);
    try {
      for (final v in kAdhanVoices) {
        if (v.bundled) continue;
        final f = await _voiceFile(v);
        if (await f.exists() && await f.length() > 1024) {
          downloadedVoices.add(v.id);
        }
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<bool> downloadAdhanVoice(AdhanVoice voice) async {
    if (voice.bundled) return true;
    if (downloadProgress.containsKey(voice.id)) return false;
    downloadProgress[voice.id] = 1;
    notifyListeners();

    try {
      final client = http.Client();
      final req = http.Request('GET', Uri.parse(voice.remoteUrl));
      final res = await client.send(req).timeout(const Duration(seconds: 45));
      if (res.statusCode != 200) {
        downloadProgress.remove(voice.id);
        notifyListeners();
        client.close();
        return false;
      }
      final total = res.contentLength ?? voice.sizeBytes;
      final file = await _voiceFile(voice);
      final sink = file.openWrite();
      var received = 0;
      await for (final chunk in res.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          downloadProgress[voice.id] =
              ((received / total) * 100).clamp(1, 99).round();
          notifyListeners();
        }
      }
      await sink.flush();
      await sink.close();
      client.close();

      downloadedVoices.add(voice.id);
      downloadProgress.remove(voice.id);
      notifyListeners();
      return true;
    } catch (_) {
      downloadProgress.remove(voice.id);
      notifyListeners();
      return false;
    }
  }

  Future<void> deleteAdhanVoice(AdhanVoice voice) async {
    if (voice.bundled) return;
    try {
      final f = await _voiceFile(voice);
      if (await f.exists()) await f.delete();
      downloadedVoices.remove(voice.id);
      if (currentId == 'adhan:${voice.id}') await stop();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> playAdhan(String voiceId) async {
    final voice = findAdhanVoice(voiceId);
    try {
      await _player.stop();
      currentId = 'adhan:${voice.id}';
      currentTitle = 'أذان بصوت ${voice.name}';
      currentSubtitle = 'حَيَّ عَلَى الصَّلَاةِ';
      isAzan = true;
      notifyListeners();

      if (!voice.bundled) {
        final f = await _voiceFile(voice);
        if (await f.exists()) {
          await _player.setFilePath(f.path);
          await _player.play();
          return;
        }
      }
      await _player.setAsset('assets/audio/azan.mp3');
      await _player.play();
    } catch (_) {
      isPlaying = false;
      isAzan = false;
      notifyListeners();
    }
  }

  Future<void> playAyah({
    required int surahId,
    required int ayahNum,
    required String surahName,
    String reciterFolder = 'Alafasy_128kbps',
    String reciterName = 'مشاري راشد العفاسي',
    VoidCallback? onCompleted,
  }) async {
    final s = surahId.toString().padLeft(3, '0');
    final a = ayahNum.toString().padLeft(3, '0');
    final url = 'https://everyayah.com/data/$reciterFolder/$s$a.mp3';
    final key = '$surahId:$ayahNum';
    try {
      onAyahCompleted = null;
      await _player.stop();
      currentId = 'ayah:$key';
      playingAyahKey = key;
      currentTitle = 'سورة $surahName • آية $ayahNum';
      currentSubtitle = reciterName;
      isAzan = false;
      onAyahCompleted = onCompleted;
      notifyListeners();
      await _player.setUrl(url);
      await _player.play();
    } catch (_) {
      isPlaying = false;
      playingAyahKey = null;
      onAyahCompleted = null;
      notifyListeners();
    }
  }

  Future<void> playStream({
    required String id,
    required String title,
    required String subtitle,
    required String url,
  }) async {
    try {
      onAyahCompleted = null;
      playingAyahKey = null;
      await _player.stop();
      currentId = id;
      currentTitle = title;
      currentSubtitle = subtitle;
      isAzan = false;
      notifyListeners();
      await _player.setUrl(url);
      await _player.play();
    } catch (_) {
      isPlaying = false;
      notifyListeners();
    }
  }

  Future<void> togglePlayPause() async {
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  Future<void> seek(Duration to) async {
    await _player.seek(to);
  }

  /// Plays a bundled short asset clip (e.g. a real-voice dhikr preview).
  Future<void> playAssetClip({
    required String id,
    required String assetPath,
    required String title,
    String subtitle = 'حصن المسلم',
  }) async {
    onAyahCompleted = null;
    playingAyahKey = null;
    isAzan = false;
    currentId = id;
    currentTitle = title;
    currentSubtitle = subtitle;
    isLoading = true;
    notifyListeners();
    try {
      await _player.stop();
      await _player.setAsset(assetPath);
      await _player.play();
    } catch (_) {
      isLoading = false;
      isPlaying = false;
      notifyListeners();
    }
  }

  Future<void> stop() async {
    onAyahCompleted = null;
    playingAyahKey = null;
    try {
      await _player.stop();
    } catch (_) {}
    currentId = null;
    currentTitle = null;
    currentSubtitle = null;
    isAzan = false;
    position = Duration.zero;
    duration = Duration.zero;
    notifyListeners();
  }

  @override
  void dispose() {
    cancelSleepTimer();
    _player.dispose();
    super.dispose();
  }
}
