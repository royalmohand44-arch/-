import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../app_state.dart';
import '../services/prayer_service.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';
import '../widgets/adhan_overlay.dart';
import '../widgets/ambient_soft_backdrop.dart';
import '../widgets/floating_pill_nav.dart';
import '../widgets/mini_audio_bar.dart';
import 'adhkar_screen.dart';
import 'home_screen.dart';
import 'more_screen.dart';
import 'prayer_screen.dart';
import 'quran_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _index = 0;
  bool _checkedPendingAdhan = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    final services = AppServices.of(context);
    services.notifications.scheduleIfStale(
      settings: services.settings,
      prayerService: services.prayer,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_checkedPendingAdhan) {
      _checkedPendingAdhan = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _requestInitialPermissionsOnce();
        await _openPendingAdhan();
      });
    }
  }

  /// Automatically requests notifications, exact alarms, and Android overlay
  /// permission once on first launch so the user never has to hunt inside Settings.
  Future<void> _requestInitialPermissionsOnce() async {
    const flagKey = 'taaa_requested_initial_perms_v1';
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(flagKey) == true) return;
      if (!mounted) return;
      final services = AppServices.of(context);
      await services.notifications.requestPermissions();
      if (Platform.isAndroid) {
        const ch = MethodChannel('app.mr1.taaa/overlay');
        final granted =
            await ch.invokeMethod<bool>('canDrawOverlays') ?? false;
        if (!granted) {
          await ch.invokeMethod('requestOverlayPermission');
        }
      }
      await services.notifications.scheduleDailyPrayers(
        settings: services.settings,
        prayerService: services.prayer,
      );
      await prefs.setBool(flagKey, true);
    } catch (_) {}
  }

  Future<void> _openPendingAdhan() async {
    try {
      const ch = MethodChannel('app.mr1.taaa/overlay');
      final data =
          await ch.invokeMapMethod<String, dynamic>('consumePendingAdhan');
      if (!mounted || data == null) return;
      final name = (data['prayerName'] as String?) ?? 'الصلاة';
      final idx = (data['prayerIndex'] as int?) ?? -1;
      final now = DateTime.now();
      Navigator.of(context).push(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => AdhanOverlayScreen(
            prayerName: name,
            prayerIndex: idx,
            timeLabel: PrayerService.formatTime(now),
          ),
        ),
      );
    } catch (_) {}
  }

  static const _navItems = [
    NavItemData(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'الرئيسية',
    ),
    NavItemData(
      icon: Icons.access_time_outlined,
      activeIcon: Icons.access_time_filled_rounded,
      label: 'الصلاة',
    ),
    NavItemData(
      icon: Icons.menu_book_outlined,
      activeIcon: Icons.menu_book_rounded,
      label: 'المصحف',
    ),
    NavItemData(
      icon: Icons.spa_outlined,
      activeIcon: Icons.spa_rounded,
      label: 'الأذكار',
    ),
    NavItemData(
      icon: Icons.grid_view_outlined,
      activeIcon: Icons.grid_view_rounded,
      label: 'المزيد',
    ),
  ];

  void _setTab(int i) {
    if (i == _index) return;
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isTablet = width >= 720;
    final c = context.appColors;
    final topInset = systemTopInset(context);
    final bottomInset = systemBottomInset(context);

    final pages = [
      HomeScreen(onSwitchTab: _setTab),
      const PrayerScreen(),
      const QuranScreen(),
      const AdhkarScreen(),
      const MoreScreen(),
    ];

    // Instant zero-lag tab switching while keeping scroll positions alive
    final animatedPages = IndexedStack(
      index: _index,
      children: pages,
    );

    if (isTablet) {
      return Scaffold(
        backgroundColor: c.bg,
        body: Row(
          children: [
            SafeArea(
              right: false,
              child: NavigationRail(
                selectedIndex: _index,
                onDestinationSelected: _setTab,
                backgroundColor: c.card,
                indicatorColor: c.soft,
                labelType: NavigationRailLabelType.all,
                destinations: _navItems
                    .map(
                      (it) => NavigationRailDestination(
                        icon: Icon(it.icon),
                        selectedIcon: Icon(it.activeIcon, color: c.main),
                        label: Text(it.label),
                      ),
                    )
                    .toList(),
              ),
            ),
            VerticalDivider(width: 1, color: c.line),
            Expanded(
              child: Stack(
                children: [
                  animatedPages,
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: bottomInset + 8),
                      child: const MiniAudioBar(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: c.bg,
      extendBody: true,
      body: AmbientSoftBackdrop(
        child: Stack(
          children: [
            // Main tab views (each reserves dynamic top & bottom clearance)
            animatedPages,

            // Soft status bar / camera cutout gradient scrim (never harsh black)
            if (topInset > 0)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: topInset + 14,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          c.bg.withValues(alpha: 0.45),
                          c.bg.withValues(alpha: 0.16),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            // Soft bottom fade scrim extending all the way under Android nav buttons
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: bottomInset + 110,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        c.bg.withValues(alpha: 0.88),
                        c.bg.withValues(alpha: 0.56),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Floating MiniAudioBar + FloatingPillNav safely above system nav buttons
            Align(
              alignment: Alignment.bottomCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _UpdateReadyBanner(updates: AppServices.of(context).updates),
                  const MiniAudioBar(),
                  FloatingPillNav(
                    currentIndex: _index,
                    onTap: _setTab,
                    items: _navItems,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Subtle, dismissible one-time banner shown when a Shorebird OTA patch has
/// finished downloading and awaits an app restart to take effect.
class _UpdateReadyBanner extends StatelessWidget {
  final UpdateService updates;
  const _UpdateReadyBanner({required this.updates});

  @override
  Widget build(BuildContext context) {
    final c = context.appColors;
    return ListenableBuilder(
      listenable: updates,
      builder: (context, _) {
        if (!updates.shouldShowRestartBanner) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          child: Material(
            color: c.card,
            elevation: 6,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: c.gold.withValues(alpha: 0.55)),
              ),
              child: Row(
                children: [
                  Icon(Icons.system_update_rounded, color: c.gold, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'تحديث جاهز للتطبيق',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: c.text,
                          ),
                        ),
                        Text(
                          'أعد فتح التطبيق لتفعيل أحدث التحسينات.',
                          style: TextStyle(fontSize: 11.5, color: c.muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.close_rounded, color: c.muted, size: 19),
                    onPressed: updates.dismissRestartBanner,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
