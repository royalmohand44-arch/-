import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Saved preference enum preserved for backwards compatibility with existing
/// user settings. All values resolve to the official TAA'A Sapphire & Navy
/// visual identity.
enum AppPalette { emerald, royal, amber, plum }

/// Official TAA'A Brand Color System.
///
/// Primary palette (exact hex values):
/// - Sapphire Blue: `#1B3A73`
/// - Deep Navy:     `#0A1631`
/// - Soft Sky:      `#D8E2F0`
/// - Bright Silver: `#B9BFCB`
///
/// Surface hierarchy tones below are strictly tonal blends of those 4 official
/// colors — zero foreign hue families.
class TaaaBrand {
  const TaaaBrand._();

  // Official 4 core brand colors
  static const Color sapphireBlue = Color(0xFF1B3A73);
  static const Color deepNavy = Color(0xFF0A1631);
  static const Color softSky = Color(0xFFD8E2F0);
  static const Color brightSilver = Color(0xFFB9BFCB);

  // Surface hierarchy (strictly blends of the 4 official Sapphire & Navy colors)
  /// Dark mode card surface (Deep Navy blended 28% toward Sapphire Blue).
  static const Color darkCard = Color(0xFF0F2044);

  /// Dark mode elevated surface / active sheet (Deep Navy blended 56% toward Sapphire Blue).
  static const Color darkCardElevated = Color(0xFF142A56);

  /// Dark mode deepest background edge for calm atmospheric gradient.
  static const Color darkAbyss = Color(0xFF071024);

  // Deep Trench — Official unified diagonal screen background (Dark Mode)
  static const Color deepTrenchStart = Color(0xFF0F2027);
  static const Color deepTrenchMid = Color(0xFF203A43);
  static const Color deepTrenchEnd = Color(0xFF2C5364);

  // Optional secondary accent gradients (available for subtle touches only;
  // do NOT override the 4 core Sapphire & Navy component colors).
  static const Color crystalFallsStart = Color(0xFF2193B0);
  static const Color crystalFallsEnd = Color(0xFF6DD5ED);
  static const Color blueSteelStart = Color(0xFF00416A);
  static const Color blueSteelEnd = Color(0xFFE4E5E6);

  /// Dark mode hairline border (Bright Silver @ 22% alpha).
  static const Color darkLine = Color(0x38B9BFCB);

  /// Light mode elevated card surface (Soft Sky subtly lifted for gentle contrast).
  static const Color lightCard = Color(0xFFECF1F8);

  /// Light mode secondary surface (Soft Sky blended toward Bright Silver).
  static const Color lightSoft = Color(0xFFC9D2DF);

  /// Light mode secondary ink (Sapphire Blue blended toward Bright Silver, >6:1 on Soft Sky).
  static const Color lightMuted = Color(0xFF3E5273);

  /// Light mode hairline border (exact Bright Silver).
  static const Color lightLine = brightSilver;

  // Functional feedback colors (used exclusively for errors/destructive states)
  static const Color errorLight = Color(0xFF9F2A2A);
  static const Color errorDark = Color(0xFFE58A8A);
}

/// Centralized font family registry for TAA'A.
///
/// NOTE: `AzaharDisplay` currently points to **29LT Azahar Display AL TN Trial Black**
/// (copyright 2024 29Letters Type Foundry S.L. — *Trial license only*).
/// Swap the asset path in `pubspec.yaml` with the licensed production font
/// file before commercial/public store release.
abstract final class AppFonts {
  static const String body = 'Tajawal';
  static const String display = 'AzaharDisplay';
  static const String quran = 'UthmanicHafs';
}

/// Centralized Display typography styles using `29LT Azahar Display Black`.
///
/// Kept intentionally at `FontWeight.normal` (the font file itself is already
/// OS/2 weight 900 / Black) to prevent Android faux-bolding/smearing, with
/// generous line-height (`1.26–1.34`) so Arabic diacritics & ascenders breathe.
abstract final class AppTextStyles {
  static TextStyle splashBrand(Color color) => TextStyle(
        fontFamily: AppFonts.display,
        fontSize: 40,
        fontWeight: FontWeight.normal,
        height: 1.26,
        color: color,
      );

  static TextStyle screenTitle(Color color, {double size = 21}) => TextStyle(
        fontFamily: AppFonts.display,
        fontSize: size,
        fontWeight: FontWeight.normal,
        height: 1.30,
        color: color,
      );

  static TextStyle sectionHeading(Color color, {double size = 16.5}) =>
      TextStyle(
        fontFamily: AppFonts.display,
        fontSize: size,
        fontWeight: FontWeight.normal,
        height: 1.34,
        color: color,
      );

  static TextStyle cardTitle(
    Color color, {
    double size = 15.5,
    List<Shadow>? shadows,
  }) =>
      TextStyle(
        fontFamily: AppFonts.display,
        fontSize: size,
        fontWeight: FontWeight.normal,
        height: 1.32,
        color: color,
        shadows: shadows,
      );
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

  /// Exact Sapphire Blue for primary CTAs, hero accents & active badges.
  Color get sapphire => TaaaBrand.sapphireBlue;

  /// Exact Deep Navy.
  Color get deepNavy => TaaaBrand.deepNavy;

  /// Exact Soft Sky.
  Color get softSky => TaaaBrand.softSky;

  /// Exact Bright Silver.
  Color get silver => TaaaBrand.brightSilver;

  /// High-contrast foreground on Sapphire Blue / Deep Navy surfaces.
  Color get onSapphire => TaaaBrand.softSky;

  /// Semantic card-level surface elevation step.
  Color get cardElevated =>
      isDark ? TaaaBrand.darkCardElevated : TaaaBrand.lightSoft;

  /// Semantic error color reserved solely for destructive actions & errors.
  Color get error => isDark ? TaaaBrand.errorDark : TaaaBrand.errorLight;

  static const AppColors _light = AppColors(
    bg: TaaaBrand.softSky,
    card: TaaaBrand.lightCard,
    text: TaaaBrand.deepNavy,
    muted: TaaaBrand.lightMuted,
    line: TaaaBrand.lightLine,
    main: TaaaBrand.sapphireBlue,
    soft: TaaaBrand.lightSoft,
    gold: TaaaBrand.sapphireBlue,
    isDark: false,
  );

  static const AppColors _dark = AppColors(
    bg: TaaaBrand.deepNavy,
    card: TaaaBrand.darkCard,
    text: TaaaBrand.softSky,
    muted: TaaaBrand.brightSilver,
    line: TaaaBrand.darkLine,
    main: TaaaBrand.softSky,
    soft: TaaaBrand.sapphireBlue,
    gold: TaaaBrand.softSky,
    isDark: true,
  );

  static AppColors of(AppPalette palette, bool dark) {
    return dark ? _dark : _light;
  }
}

class AppGradients {
  /// **Deep Trench** — Unified calm diagonal background for Dark Mode
  /// (`topRight → bottomLeft`: `#0F2027 → #203A43 → #2C5364`).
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

  /// Optional subtle accent gradient (Crystal Falls).
  static const LinearGradient crystalFalls = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [
      TaaaBrand.crystalFallsStart,
      TaaaBrand.crystalFallsEnd,
    ],
  );

  /// Optional calm secondary gradient (Blue Steel).
  static const LinearGradient blueSteel = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [
      TaaaBrand.blueSteelStart,
      TaaaBrand.blueSteelEnd,
    ],
  );

  /// Primary screen background gradient:
  /// - Dark Mode: **Deep Trench** (`#0F2027 → #203A43 → #2C5364`).
  /// - Light Mode: Original **Soft Sky** gradient (never forces dark background).
  static LinearGradient scaffold(AppColors c) => c.isDark
      ? deepTrench
      : const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          stops: [0.0, 0.52, 1.0],
          colors: [
            Color(0xFFE8EEF7),
            TaaaBrand.softSky,
            Color(0xFFCBD4E3),
          ],
        );

  static LinearGradient card(AppColors c) => LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: c.isDark
            ? const [
                TaaaBrand.darkCardElevated,
                TaaaBrand.darkCard,
              ]
            : const [
                Color(0xFFF3F6FB),
                TaaaBrand.lightCard,
              ],
      );

  static LinearGradient obsidianHero() => const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        stops: [0.0, 0.50, 1.0],
        colors: [
          TaaaBrand.sapphireBlue,
          Color(0xFF11264F),
          TaaaBrand.deepNavy,
        ],
      );

  static LinearGradient sapphireAction() => const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0xFF23478A),
          TaaaBrand.sapphireBlue,
        ],
      );
}

class AppTheme {
  static ThemeData build(AppPalette palette, bool dark) {
    final c = AppColors.of(palette, dark);
    final errorColor = c.error;
    final scheme = ColorScheme(
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: TaaaBrand.sapphireBlue,
      onPrimary: TaaaBrand.softSky,
      secondary: dark ? TaaaBrand.brightSilver : TaaaBrand.deepNavy,
      onSecondary: dark ? TaaaBrand.deepNavy : TaaaBrand.softSky,
      error: errorColor,
      onError: dark ? TaaaBrand.deepNavy : TaaaBrand.softSky,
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
          dark ? TaaaBrand.deepTrenchStart : c.bg,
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
        titleTextStyle: AppTextStyles.screenTitle(c.text, size: 20),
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
        backgroundColor: c.card,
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
        backgroundColor: c.card,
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
            dark ? TaaaBrand.sapphireBlue : TaaaBrand.deepNavy,
        contentTextStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: TaaaBrand.softSky,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.card,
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
        selectedColor: TaaaBrand.sapphireBlue,
        disabledColor: c.soft,
        secondarySelectedColor: TaaaBrand.sapphireBlue,
        labelStyle: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: c.text,
        ),
        secondaryLabelStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: TaaaBrand.softSky,
        ),
        side: BorderSide(color: c.line),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TaaaBrand.softSky;
          }
          return dark ? TaaaBrand.brightSilver : TaaaBrand.sapphireBlue;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TaaaBrand.sapphireBlue;
          }
          return c.cardElevated;
        }),
        trackOutlineColor: WidgetStateProperty.all(c.line),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TaaaBrand.sapphireBlue;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(TaaaBrand.softSky),
        side: BorderSide(color: c.muted, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: dark ? TaaaBrand.softSky : TaaaBrand.sapphireBlue,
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
          backgroundColor: TaaaBrand.sapphireBlue,
          foregroundColor: TaaaBrand.softSky,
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
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: TaaaBrand.sapphireBlue,
          foregroundColor: TaaaBrand.softSky,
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
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: dark ? TaaaBrand.softSky : TaaaBrand.sapphireBlue,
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
        backgroundColor: TaaaBrand.sapphireBlue,
        foregroundColor: TaaaBrand.softSky,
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
            color: dark ? TaaaBrand.softSky : TaaaBrand.sapphireBlue,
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
