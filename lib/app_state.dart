import 'package:flutter/material.dart';
import 'services/audio_service.dart';
import 'services/cache_service.dart';
import 'services/data_repository.dart';
import 'services/notification_service.dart';
import 'services/prayer_service.dart';
import 'services/qibla_service.dart';
import 'services/settings_service.dart';
import 'services/update_service.dart';

class AppServices {
  final SettingsService settings;
  final CacheService cache;
  final DataRepository repo;
  final PrayerService prayer;
  final NotificationService notifications;
  final AudioService audio;
  final QiblaService qibla;
  final UpdateService updates;

  AppServices({
    required this.settings,
    required this.cache,
    required this.repo,
    required this.prayer,
    required this.notifications,
    required this.audio,
    required this.qibla,
    required this.updates,
  });

  static AppServices of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!.services;
  }
}

class AppScope extends InheritedWidget {
  final AppServices services;

  const AppScope({
    super.key,
    required this.services,
    required super.child,
  });

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      oldWidget.services != services;
}
