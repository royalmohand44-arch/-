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

  static AppColors of(AppPalette palette, bool dark) {
    if (!dark) {
      switch (palette) {
        case AppPalette.emerald:
          return const AppColors(
            bg: Color(0xFFF4F4F6),
            card: Color(0xFFFFFFFF),
            text: Color(0xFF1B1C20),
            muted: Color(0xFF686C75),
            line: Color(0xFFE2E4E9),
            main: Color(0xFF2A2C32),
            soft: Color(0xFFEAEBEF),
            gold: Color(0xFFC29648),
            isDark: false,
          );
        case AppPalette.royal:
          return const AppColors(
            bg: Color(0xFFF4F4F6),
            card: Color(0xFFFFFFFF),
            text: Color(0xFF1B1C20),
            muted: Color(0xFF686C75),
            line: Color(0xFFE2E4E9),
            main: Color(0xFF1D4E89),
            soft: Color(0xFFE6EFF9),
            gold: Color(0xFFC29B38),
            isDark: false,
          );
        case AppPalette.amber:
          return const AppColors(
            bg: Color(0xFFF4F4F6),
            card: Color(0xFFFFFFFF),
            text: Color(0xFF1B1C20),
            muted: Color(0xFF686C75),
            line: Color(0xFFE2E4E9),
            main: Color(0xFF9A5B13),
            soft: Color(0xFFFBF1E2),
            gold: Color(0xFFC29648),
            isDark: false,
          );
        case AppPalette.plum:
          return const AppColors(
            bg: Color(0xFFF4F4F6),
            card: Color(0xFFFFFFFF),
            text: Color(0xFF1B1C20),
            muted: Color(0xFF686C75),
            line: Color(0xFFE2E4E9),
            main: Color(0xFF6A3D7A),
            soft: Color(0xFFF2EAF5),
            gold: Color(0xFFC29648),
            isDark: false,
          );
      }
    } else {
      switch (palette) {
        case AppPalette.emerald:
          return const AppColors(
            bg: Color(0xFF1A1B1E),
            card: Color(0xFF24262B),
            text: Color(0xFFF2F3F5),
            muted: Color(0xFFA4A9B3),
            line: Color(0xFF34373E),
            main: Color(0xFFE0E3E8),
            soft: Color(0xFF2E3138),
            gold: Color(0xFFE8C57A),
            isDark: true,
          );
        case AppPalette.royal:
          return const AppColors(
            bg: Color(0xFF1A1B1E),
            card: Color(0xFF24262B),
            text: Color(0xFFF2F3F5),
            muted: Color(0xFFA4A9B3),
            line: Color(0xFF34373E),
            main: Color(0xFF90C2FA),
            soft: Color(0xFF1F2B3D),
            gold: Color(0xFFF0CF7B),
            isDark: true,
          );
        case AppPalette.amber:
          return const AppColors(
            bg: Color(0xFF1A1B1E),
            card: Color(0xFF24262B),
            text: Color(0xFFF2F3F5),
            muted: Color(0xFFA4A9B3),
            line: Color(0xFF34373E),
            main: Color(0xFFF0B86C),
            soft: Color(0xFF382C1D),
            gold: Color(0xFFE8C57A),
            isDark: true,
          );
        case AppPalette.plum:
          return const AppColors(
            bg: Color(0xFF1A1B1E),
            card: Color(0xFF24262B),
            text: Color(0xFFF2F3F5),
            muted: Color(0xFFA4A9B3),
            line: Color(0xFF34373E),
            main: Color(0xFFD1A3E2),
            soft: Color(0xFF332638),
            gold: Color(0xFFE8C57A),
            isDark: true,
          );
      }
    }
  }
}

class AppGradients {
  /// Living soft-obsidian gradient (dark) or pearlescent alabaster gradient (light)
  /// so surfaces feel vibrant and dimensional rather than flat solid tones.
  static LinearGradient scaffold(AppColors c) => LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        stops: const [0.0, 0.45, 1.0],
        colors: c.isDark
            ? const [
                Color(0xFF2A2D35),
                Color(0xFF1C1E23),
                Color(0xFF131418),
              ]
            : const [
                Color(0xFFFAFAFC),
                Color(0xFFF1F2F6),
                Color(0xFFE7EAF0),
              ],
      );

  static LinearGradient card(AppColors c) => LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: c.isDark
            ? const [
                Color(0xFF2B2E36),
                Color(0xFF202227),
              ]
            : const [
                Color(0xFFFFFFFF),
                Color(0xFFF6F7FA),
              ],
      );

  static LinearGradient obsidianHero() => const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        stops: [0.0, 0.52, 1.0],
        colors: [
          Color(0xFF32353E),
          Color(0xFF212328),
          Color(0xFF15161A),
        ],
      );
}

class AppTheme {
  static ThemeData build(AppPalette palette, bool dark) {
    final c = AppColors.of(palette, dark);
    final scheme = ColorScheme(
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: c.main,
      onPrimary: dark ? const Color(0xFF1A1B1E) : Colors.white,
      secondary: c.gold,
      onSecondary: Colors.white,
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
          foregroundColor: dark ? const Color(0xFF081322) : Colors.white,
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
    final brightness = Theme.of(this).brightness;
    final primary = Theme.of(this).colorScheme.primary;
    final dark = brightness == Brightness.dark;
    if (primary.toARGB32() == 0xFF1D4E89 || primary.toARGB32() == 0xFF90C2FA) {
      return AppColors.of(AppPalette.royal, dark);
    }
    if (primary.toARGB32() == 0xFF9A5B13 || primary.toARGB32() == 0xFFF0B86C) {
      return AppColors.of(AppPalette.amber, dark);
    }
    if (primary.toARGB32() == 0xFF6A3D7A || primary.toARGB32() == 0xFFD1A3E2) {
      return AppColors.of(AppPalette.plum, dark);
    }
    return AppColors.of(AppPalette.emerald, dark);
  }
}
