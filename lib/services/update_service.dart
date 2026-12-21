import 'package:flutter/foundation.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';
import '../app_info.dart';

/// User-facing state for Shorebird OTA updates inside TAA'A.
enum AppUpdateState {
  idle,
  unavailable,
  checking,
  upToDate,
  downloading,
  restartRequired,
  offlineOrError,
}

/// Thin, non-blocking wrapper around the official [ShorebirdUpdater].
///
/// Design guarantees:
/// - Zero parallel OTA mechanism: delegates all patch checks & downloads
///   exclusively to Shorebird.
/// - Never blocks app startup or splash screen (fire-and-forget async calls).
/// - Fails silently on offline / debug / non-Shorebird builds.
/// - Never shows repetitive restart banners within the same session.
class UpdateService extends ChangeNotifier {
  final ShorebirdUpdater _updater = ShorebirdUpdater();

  AppUpdateState _state = AppUpdateState.idle;
  int? _currentPatchNumber;
  int? _nextPatchNumber;
  String? _statusMessage;
  bool _restartNoticeDismissed = false;
  bool _isBusy = false;

  AppUpdateState get state => _state;
  int? get currentPatchNumber => _currentPatchNumber;
  int? get nextPatchNumber => _nextPatchNumber;
  String? get statusMessage => _statusMessage;
  bool get isBusy => _isBusy;
  bool get isShorebirdAvailable => !kDebugMode && _updater.isAvailable;

  /// True only once per session after a patch is downloaded and awaiting restart.
  bool get shouldShowRestartBanner =>
      _state == AppUpdateState.restartRequired && !_restartNoticeDismissed;

  String get versionLabel {
    final base = 'الإصدار ${AppInfo.version} (${AppInfo.buildNumber})';
    if (_currentPatchNumber != null) {
      return '$base • تحديث داخلي #$_currentPatchNumber';
    }
    return base;
  }

  void dismissRestartBanner() {
    _restartNoticeDismissed = true;
    notifyListeners();
  }

  /// Non-blocking check & background download executed after app startup.
  Future<void> checkAndDownloadInBackground() async {
    if (_isBusy) return;
    if (!isShorebirdAvailable) {
      _state = AppUpdateState.unavailable;
      _statusMessage = null;
      notifyListeners();
      return;
    }

    _isBusy = true;
    try {
      final current = await _updater.readCurrentPatch();
      _currentPatchNumber = current?.number;

      _state = AppUpdateState.checking;
      notifyListeners();

      final status = await _updater.checkForUpdate(track: UpdateTrack.stable);
      switch (status) {
        case UpdateStatus.upToDate:
          _state = AppUpdateState.upToDate;
          _statusMessage = 'تطبيقك محدّث إلى آخر إصدار داخلي.';
        case UpdateStatus.restartRequired:
          _state = AppUpdateState.restartRequired;
          _statusMessage =
              'تم تنزيل تحديث جاهز — أعد فتح التطبيق لتطبيقه.';
          await _refreshNextPatch();
        case UpdateStatus.outdated:
          _state = AppUpdateState.downloading;
          _statusMessage = 'جاري تنزيل تحديث صغير في الخلفية…';
          notifyListeners();
          await _updater.update(track: UpdateTrack.stable);
          _state = AppUpdateState.restartRequired;
          _statusMessage =
              'تم تنزيل التحديث بنجاح — أعد فتح التطبيق لتطبيقه.';
          await _refreshNextPatch();
        case UpdateStatus.unavailable:
          _state = AppUpdateState.unavailable;
          _statusMessage = null;
      }
    } catch (_) {
      // Never disturb the user during silent background startup checks.
      _state = AppUpdateState.offlineOrError;
      _statusMessage = null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Explicit user-triggered update check from Settings.
  Future<void> checkManually() async {
    if (_isBusy) return;
    if (!isShorebirdAvailable) {
      _state = AppUpdateState.unavailable;
      _statusMessage =
          'هذه النسخة غير مرتبطة بعد بـ Shorebird OTA (تُحدّث حالياً عبر ملف APK).';
      notifyListeners();
      return;
    }

    _isBusy = true;
    _state = AppUpdateState.checking;
    _statusMessage = 'جاري فحص التحديثات…';
    notifyListeners();

    try {
      final current = await _updater.readCurrentPatch();
      _currentPatchNumber = current?.number;

      final status = await _updater.checkForUpdate(track: UpdateTrack.stable);
      switch (status) {
        case UpdateStatus.upToDate:
          _state = AppUpdateState.upToDate;
          _statusMessage = 'لا توجد تحديثات داخلية جديدة حالياً.';
        case UpdateStatus.restartRequired:
          _state = AppUpdateState.restartRequired;
          _restartNoticeDismissed = false;
          _statusMessage =
              'يوجد تحديث جاهز بالفعل — أعد فتح التطبيق لتطبيقه.';
          await _refreshNextPatch();
        case UpdateStatus.outdated:
          _state = AppUpdateState.downloading;
          _statusMessage = 'جاري تنزيل التحديث الداخلي…';
          notifyListeners();
          await _updater.update(track: UpdateTrack.stable);
          _state = AppUpdateState.restartRequired;
          _restartNoticeDismissed = false;
          _statusMessage =
              'اكتمل تنزيل التحديث — أعد فتح التطبيق لتطبيقه.';
          await _refreshNextPatch();
        case UpdateStatus.unavailable:
          _state = AppUpdateState.unavailable;
          _statusMessage = 'التحديثات الداخلية غير متاحة لهذه النسخة.';
      }
    } catch (_) {
      _state = AppUpdateState.offlineOrError;
      _statusMessage =
          'تعذر الاتصال بخادم التحديثات. التطبيق يعمل بشكل طبيعي دون إنترنت.';
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> _refreshNextPatch() async {
    try {
      final next = await _updater.readNextPatch();
      _nextPatchNumber = next?.number;
    } catch (_) {}
  }
}
