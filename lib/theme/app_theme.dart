import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum AppPalette { emerald, royal, amber, plum }

class AppColors {
  final Color bg;
  final Color card;
  final Color text;
  final Color muted;
  final Color line;
  final Color main;
  final Color soft;
  final Color gold;
  final bool isDark;

  const AppColors({
    required this.bg,
    required this.card,
    required this.text,
    required this.muted,
    required this.line,
    required this.main,
    required this.soft,
    required this.gold,
    required this.isDark,
  });

  /// The TAA'A Sapphire identity is shared by every legacy palette value.
  /// [palette] remains in the API so existing saved preferences stay compatible.
  static AppColors of(AppPalette palette, bool dark) {
    if (dark) {
      return const AppColors(
        bg: Color(0xFF0A1631),
        card: Color(0xFF11264A),
        text: Color(0xFFD8E2F0),
        muted: Color(0xFFB9BFCB),
        line: Color(0xFF334A70),
        main: Color(0xFF1B3A73),
        soft: Color(0xFF172D52),
        gold: Color(0xFFB9BFCB),
        isDark: true,
      );
    }
    return const AppColors(
      bg: Color(0xFFD8E2F0),
      card: Color(0xFFF5F7FB),
      text: Color(0xFF0A1631),
      muted: Color(0xFF52627B),
      line: Color(0xFFB9BFCB),
      main: Color(0xFF1B3A73),
      soft: Color(0xFFE8EEF7),
      gold: Color(0xFFB9BFCB),
      isDark: false,
    );
  }
}

class AppGradients {
  /// Deep sapphire atmosphere for dark mode and a cool sky wash for light mode.
  static LinearGradient scaffold(AppColors c) => LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        stops: const [0.0, 0.52, 1.0],
        colors: c.isDark
            ? const [
                Color(0xFF142B52),
                Color(0xFF0D1F40),
                Color(0xFF0A1631),
              ]
            : const [
                Color(0xFFEAF0F8),
                Color(0xFFD8E2F0),
                Color(0xFFC9D6E8),
              ],
      );

  static LinearGradient card(AppColors c) => LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: c.isDark
            ? const [
                Color(0xFF1A345F),
                Color(0xFF102345),
              ]
            : const [
                Color(0xFFFFFFFF),
                Color(0xFFF0F4FA),
              ],
      );

  static LinearGradient obsidianHero() => const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        stops: [0.0, 0.52, 1.0],
        colors: [
          Color(0xFF1B3A73),
          Color(0xFF10264D),
          Color(0xFF0A1631),
        ],
      );
}

class AppTheme {
  static ThemeData build(AppPalette palette, bool dark) {
    final c = AppColors.of(palette, dark);
    final scheme = ColorScheme(
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: c.main,
      onPrimary: Colors.white,
      secondary: c.gold,
      onSecondary: const Color(0xFF0A1631),
      error: const Color(0xFFC0392B),
      onError: Colors.white,
      surface: c.card,
      onSurface: c.text,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: dark ? Brightness.dark : Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.bg,
      fontFamily: 'Tajawal',
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        foregroundColor: c.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          statusBarBrightness: dark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarDividerColor: Colors.transparent,
          systemNavigationBarIconBrightness:
              dark ? Brightness.light : Brightness.dark,
          systemStatusBarContrastEnforced: false,
          systemNavigationBarContrastEnforced: false,
        ),
        titleTextStyle: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: c.text,
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _SmoothPageTransitionsBuilder(),
          TargetPlatform.iOS: _SmoothPageTransitionsBuilder(),
        },
      ),
      cardTheme: CardThemeData(
        color: c.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: c.line),
        ),
      ),
      dividerColor: c.line,
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.main,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Tajawal',
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.text,
          side: BorderSide(color: c.line),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Tajawal',
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.card,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: c.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: c.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: c.main, width: 1.5),
        ),
      ),
    );
  }
}

class _SmoothPageTransitionsBuilder extends PageTransitionsBuilder {
  const _SmoothPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(-0.04, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get appColors {
    final dark = Theme.of(this).brightness == Brightness.dark;
    return AppColors.of(AppPalette.royal, dark);
  }
}
