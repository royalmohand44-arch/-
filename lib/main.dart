import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'app_state.dart';
import 'screens/splash_screen.dart';
import 'services/audio_service.dart';
import 'services/cache_service.dart';
import 'services/data_repository.dart';
import 'services/notification_service.dart';
import 'services/prayer_service.dart';
import 'services/qibla_service.dart';
import 'services/settings_service.dart';
import 'services/update_service.dart';
import 'services/widget_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Edge-to-edge system bars
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );

  final settings = SettingsService();
  await settings.init();

  final cache = CacheService();
  await cache.init();

  final repo = DataRepository(cache);
  await repo.loadAll();

  final prayer = PrayerService(settings, cache);
  final notifications = NotificationService();
  await notifications.init();

  final audio = AudioService();
  await audio.init();

  final qibla = QiblaService();
  final updates = UpdateService();

  // Schedule prayer notifications & refresh native home screen widget without blocking startup
  notifications.scheduleDailyPrayers(
    settings: settings,
    prayerService: prayer,
  );
  WidgetService.updatePrayerWidget(
    settings: settings,
    prayerService: prayer,
  );
  // Check & download compatible Shorebird OTA patches in background (non-blocking)
  updates.checkAndDownloadInBackground();

  final services = AppServices(
    settings: settings,
    cache: cache,
    repo: repo,
    prayer: prayer,
    notifications: notifications,
    audio: audio,
    qibla: qibla,
    updates: updates,
  );

  runApp(AppScope(services: services, child: const TaaaApp()));
}

class TaaaApp extends StatelessWidget {
  const TaaaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppServices.of(context).settings;

    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        return MaterialApp(
          title: 'طاعة',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.build(settings.palette, false),
          darkTheme: AppTheme.build(settings.palette, true),
          themeMode: settings.dark ? ThemeMode.dark : ThemeMode.light,
          // Force Arabic RTL globally, true edge-to-edge transparent bars & hide noisy scrollbars
          builder: (context, child) {
            final isDark = settings.dark;
            final overlay = SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness:
                  isDark ? Brightness.light : Brightness.dark,
              statusBarBrightness:
                  isDark ? Brightness.dark : Brightness.light,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarDividerColor: Colors.transparent,
              systemNavigationBarIconBrightness:
                  isDark ? Brightness.light : Brightness.dark,
              systemStatusBarContrastEnforced: false,
              systemNavigationBarContrastEnforced: false,
            );
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: overlay,
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: ScrollConfiguration(
                  behavior: const _NoScrollbarBehavior(),
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            );
          },
          home: const SplashScreen(),
        );
      },
    );
  }
}

class _NoScrollbarBehavior extends MaterialScrollBehavior {
  const _NoScrollbarBehavior();

  @override
  Widget buildScrollbar(
      BuildContext context, Widget child, ScrollableDetails details) {
    return child;
  }
}
