import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Saved preference enum preserved for backwards compatibility with existing
/// user settings. All values resolve to the unified TAA'A Deep Trench identity.
enum AppPalette { emerald, royal, amber, plum }

/// Official TAA'A Gradient Identity System.
///
/// 1. **DEEP TRENCH** (Primary unified diagonal background — top-right to bottom-left):
///    - Start:  `#0F2027`
///    - Middle: `#203A43`
///    - End:    `#2C5364`
///
/// 2. **CRYSTAL FALLS** (Prominent interactive elements & luminous accents):
///    - Start:  `#2193B0`
///    - End:    `#6DD5ED`
///
/// 3. **BLUE STEEL** (Secondary cards, surfaces, calm elements & light-mode harmony):
///    - Start:  `#00416A`
///    - End:    `#E4E5E6`
class TaaaBrand {
  const TaaaBrand._();

  // 1. Deep Trench (unified canvas)
  static const Color deepTrenchStart = Color(0xFF0F2027);
  static const Color deepTrenchMid = Color(0xFF203A43);
  static const Color deepTrenchEnd = Color(0xFF2C5364);

  // 2. Crystal Falls (interactive highlights & luminous touches)
  static const Color crystalFallsStart = Color(0xFF2193B0);
  static const Color crystalFallsEnd = Color(0xFF6DD5ED);

  // 3. Blue Steel (secondary surfaces, calm structure & light mode)
  static const Color blueSteelStart = Color(0xFF00416A);
  static const Color blueSteelEnd = Color(0xFFE4E5E6);

  // Derived calm surface hierarchy (strictly tonal blends of the 3 official palettes)
  /// Dark mode quiet card surface over Deep Trench.
  static const Color darkCard = Color(0xFF162B34);

  /// Dark mode elevated card / active container surface.
  static const Color darkCardElevated = Color(0xFF1F3C47);

  /// Dark mode secondary muted ink (high legibility on #0F2027 -> #2C5364).
  static const Color darkMuted = Color(0xFFB4C6CE);

  /// Dark mode crisp hairline border (Blue Steel End @ 18% alpha).
  static const Color darkLine = Color(0x2EE4E5E6);

  /// Light mode top scaffold lift (airy cool steel, derived from #E4E5E6).
  static const Color lightBgTop = Color(0xFFF4F7F9);

  /// Light mode mid scaffold tone.
  static const Color lightBgMid = Color(0xFFECEFF1);

  /// Light mode card surface (gentle clean elevation over #E4E5E6).
  static const Color lightCard = Color(0xFFF6F8FA);

  /// Light mode secondary surface / soft badge fill.
  static const Color lightSoft = Color(0xFFD5E0E6);

  /// Light mode hairline border.
  static const Color lightLine = Color(0xFFC2CFD6);

  /// Light mode secondary text (Deep Trench End — 6.4:1 contrast on #E4E5E6).
  static const Color lightMuted = deepTrenchEnd;

  // Functional feedback colors (reserved exclusively for errors/destructive states)
  static const Color errorLight = Color(0xFF9F2A2A);
  static const Color errorDark = Color(0xFFE58A8A);
}

/// Unified corner radius scale across TAA'A.
class AppRadii {
  const AppRadii._();

  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double pill = 999;
}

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

  /// Crystal Falls luminous accent start (`#2193B0`).
  Color get crystalStart => TaaaBrand.crystalFallsStart;

  /// Crystal Falls luminous accent end (`#6DD5ED`).
  Color get crystalEnd => TaaaBrand.crystalFallsEnd;

  /// Blue Steel deep structural anchor (`#00416A`).
  Color get steelDark => TaaaBrand.blueSteelStart;

  /// Blue Steel airy light tone (`#E4E5E6`).
  Color get steelLight => TaaaBrand.blueSteelEnd;

  /// High-contrast foreground on Crystal Falls gradient/buttons.
  Color get onCrystal => TaaaBrand.deepTrenchStart;

  /// High-contrast foreground on Blue Steel dark surfaces.
  Color get onSteelDark => TaaaBrand.blueSteelEnd;

  /// Semantic card-level surface elevation step.
  Color get cardElevated =>
      isDark ? TaaaBrand.darkCardElevated : TaaaBrand.lightSoft;

  /// Semantic error color reserved solely for destructive actions & errors.
  Color get error => isDark ? TaaaBrand.errorDark : TaaaBrand.errorLight;

  static const AppColors _light = AppColors(
    bg: TaaaBrand.blueSteelEnd,
    card: TaaaBrand.lightCard,
    text: TaaaBrand.deepTrenchStart,
    muted: TaaaBrand.lightMuted,
    line: TaaaBrand.lightLine,
    main: TaaaBrand.blueSteelStart,
    soft: TaaaBrand.lightSoft,
    gold: TaaaBrand.crystalFallsStart,
    isDark: false,
  );

  static const AppColors _dark = AppColors(
    bg: TaaaBrand.deepTrenchMid,
    card: TaaaBrand.darkCard,
    text: TaaaBrand.blueSteelEnd,
    muted: TaaaBrand.darkMuted,
    line: TaaaBrand.darkLine,
    main: TaaaBrand.crystalFallsEnd,
    soft: TaaaBrand.darkCardElevated,
    gold: TaaaBrand.crystalFallsEnd,
    isDark: true,
  );

  static AppColors of(AppPalette palette, bool dark) {
    return dark ? _dark : _light;
  }
}

class AppGradients {
  /// **Deep Trench** — Official unified diagonal background (top-right → bottom-left)
  /// with balanced distribution across all three signature stops.
  static const LinearGradient deepTrench = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    stops: [0.0, 0.50, 1.0],
    colors: [
      TaaaBrand.deepTrenchStart,
      TaaaBrand.deepTrenchMid,
      TaaaBrand.deepTrenchEnd,
    ],
  );

  /// **Crystal Falls** — Reserved for prominent interactive elements & CTAs.
  static const LinearGradient crystalFalls = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [
      TaaaBrand.crystalFallsStart,
      TaaaBrand.crystalFallsEnd,
    ],
  );

  /// **Blue Steel** — Calm structural gradient for secondary surfaces & highlights.
  static const LinearGradient blueSteel = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [
      TaaaBrand.blueSteelStart,
      TaaaBrand.blueSteelEnd,
    ],
  );

  /// Airy light-mode scaffold gradient harmonized with Blue Steel (`#E4E5E6`).
  static const LinearGradient lightCanvas = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    stops: [0.0, 0.50, 1.0],
    colors: [
      TaaaBrand.lightBgTop,
      TaaaBrand.lightBgMid,
      TaaaBrand.blueSteelEnd,
    ],
  );

  /// Theme-aware primary scaffold gradient.
  static LinearGradient scaffold(AppColors c) =>
      c.isDark ? deepTrench : lightCanvas;

  /// Calm card surface gradient (kept understated so Deep Trench stays primary).
  static LinearGradient card(AppColors c) => LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: c.isDark
            ? const [
                Color(0xFF1A323D),
                Color(0xFF13252D),
              ]
            : const [
                Color(0xFFFAFBFD),
                TaaaBrand.lightCard,
              ],
      );

  /// Hero card gradient anchored in Blue Steel Dark + Deep Trench.
  static LinearGradient obsidianHero() => const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        stops: [0.0, 0.52, 1.0],
        colors: [
          TaaaBrand.blueSteelStart,
          TaaaBrand.deepTrenchMid,
          TaaaBrand.deepTrenchStart,
        ],
      );

  /// Primary interactive button gradient (Crystal Falls).
  static LinearGradient primaryAction(AppColors c) => c.isDark
      ? crystalFalls
      : const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            TaaaBrand.blueSteelStart,
            TaaaBrand.crystalFallsStart,
          ],
        );
}

class AppTheme {
  static ThemeData build(AppPalette palette, bool dark) {
    final c = AppColors.of(palette, dark);
    final scheme = ColorScheme(
      brightness: dark ? Brightness.dark : Brightness.light,
      primary:
          dark ? TaaaBrand.crystalFallsStart : TaaaBrand.blueSteelStart,
      onPrimary:
          dark ? TaaaBrand.deepTrenchStart : TaaaBrand.blueSteelEnd,
      secondary:
          dark ? TaaaBrand.crystalFallsEnd : TaaaBrand.crystalFallsStart,
      onSecondary:
          dark ? TaaaBrand.deepTrenchStart : TaaaBrand.blueSteelEnd,
      error: c.error,
      onError: dark ? TaaaBrand.deepTrenchStart : TaaaBrand.blueSteelEnd,
      surface: c.card,
      onSurface: c.text,
      surfaceContainerHighest: c.cardElevated,
      outline: c.line,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: dark ? Brightness.dark : Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor:
          dark ? TaaaBrand.deepTrenchStart : TaaaBrand.blueSteelEnd,
      fontFamily: 'Tajawal',
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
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
          borderRadius: BorderRadius.circular(AppRadii.lg),
          side: BorderSide(color: c.line),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: dark ? TaaaBrand.deepTrenchMid : TaaaBrand.lightCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.xl),
          side: BorderSide(color: c.line),
        ),
        titleTextStyle: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: c.text,
        ),
        contentTextStyle: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 14,
          color: c.muted,
          height: 1.55,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: dark ? TaaaBrand.deepTrenchMid : TaaaBrand.lightCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadii.xl),
          ),
          side: BorderSide(color: c.line),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor:
            dark ? TaaaBrand.blueSteelStart : TaaaBrand.deepTrenchStart,
        contentTextStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: TaaaBrand.blueSteelEnd,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: dark ? TaaaBrand.deepTrenchMid : TaaaBrand.lightCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          side: BorderSide(color: c.line),
        ),
        textStyle: TextStyle(
          fontFamily: 'Tajawal',
          color: c.text,
          fontSize: 14,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.card,
        selectedColor:
            dark ? TaaaBrand.crystalFallsStart : TaaaBrand.blueSteelStart,
        disabledColor: c.soft,
        secondarySelectedColor:
            dark ? TaaaBrand.crystalFallsStart : TaaaBrand.blueSteelStart,
        labelStyle: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: c.text,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: dark ? TaaaBrand.deepTrenchStart : TaaaBrand.blueSteelEnd,
        ),
        side: BorderSide(color: c.line),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return dark ? TaaaBrand.deepTrenchStart : TaaaBrand.blueSteelEnd;
          }
          return dark ? TaaaBrand.darkMuted : TaaaBrand.blueSteelStart;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return dark
                ? TaaaBrand.crystalFallsEnd
                : TaaaBrand.blueSteelStart;
          }
          return c.cardElevated;
        }),
        trackOutlineColor: WidgetStateProperty.all(c.line),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return dark
                ? TaaaBrand.crystalFallsStart
                : TaaaBrand.blueSteelStart;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(
          dark ? TaaaBrand.deepTrenchStart : TaaaBrand.blueSteelEnd,
        ),
        side: BorderSide(color: c.muted, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color:
            dark ? TaaaBrand.crystalFallsEnd : TaaaBrand.crystalFallsStart,
        linearTrackColor: c.line,
        circularTrackColor: c.line,
      ),
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      dividerColor: c.line,
      iconTheme: IconThemeData(color: c.text),
      listTileTheme: ListTileThemeData(
        iconColor: c.main,
        textColor: c.text,
        subtitleTextStyle: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 12.5,
          color: c.muted,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor:
              dark ? TaaaBrand.crystalFallsStart : TaaaBrand.blueSteelStart,
          foregroundColor:
              dark ? TaaaBrand.deepTrenchStart : TaaaBrand.blueSteelEnd,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Tajawal',
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor:
              dark ? TaaaBrand.crystalFallsStart : TaaaBrand.blueSteelStart,
          foregroundColor:
              dark ? TaaaBrand.deepTrenchStart : TaaaBrand.blueSteelEnd,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Tajawal',
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor:
              dark ? TaaaBrand.crystalFallsEnd : TaaaBrand.blueSteelStart,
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
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor:
            dark ? TaaaBrand.crystalFallsStart : TaaaBrand.blueSteelStart,
        foregroundColor:
            dark ? TaaaBrand.deepTrenchStart : TaaaBrand.blueSteelEnd,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.card,
        hintStyle: TextStyle(color: c.muted, fontFamily: 'Tajawal'),
        labelStyle: TextStyle(color: c.muted, fontFamily: 'Tajawal'),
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
          borderSide: BorderSide(
            color:
                dark ? TaaaBrand.crystalFallsEnd : TaaaBrand.blueSteelStart,
            width: 1.5,
          ),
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
    return dark ? AppColors._dark : AppColors._light;
  }
}
