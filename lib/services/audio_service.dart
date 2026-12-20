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
  bool isAzan = false;
  bool isPlaying = false;
  bool isLoading = false;
  Duration position = Duration.zero;
  Duration duration = Duration.zero;

  final Set<String> downloadedVoices = {kDefaultAdhanId};
  final Map<String, int> downloadProgress = {};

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
        isPlaying = false;
        isAzan = false;
        position = Duration.zero;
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

  Future<void> playStream({
    required String id,
    required String title,
    required String subtitle,
    required String url,
  }) async {
    try {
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

  Future<void> stop() async {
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
    _player.dispose();
    super.dispose();
  }
}
