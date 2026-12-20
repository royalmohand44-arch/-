import 'package:flutter/material.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';
import '../widgets/floating_pill_nav.dart';
import '../widgets/mini_audio_bar.dart';
import '../widgets/update_dialog.dart';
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

class _MainShellState extends State<MainShell> {
  int _index = 0;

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

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () async {
      final update = await UpdateService.checkLatest();
      if (mounted && update != null) {
        showDialog(
          context: context,
          builder: (_) => UpdateDialog(info: update),
        );
      }
    });
  }

  void _setTab(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isTablet = width >= 720;
    final c = context.appColors;

    final pages = [
      HomeScreen(onSwitchTab: _setTab),
      const PrayerScreen(),
      const QuranScreen(),
      const AdhkarScreen(),
      const MoreScreen(),
    ];

    if (isTablet) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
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
            VerticalDivider(width: 1, color: c.line),
            Expanded(
              child: Stack(
                children: [
                  IndexedStack(index: _index, children: pages),
                  const Align(
                    alignment: Alignment.bottomCenter,
                    child: SafeArea(child: MiniAudioBar()),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(index: _index, children: pages),
          Align(
            alignment: Alignment.bottomCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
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
    );
  }
}
