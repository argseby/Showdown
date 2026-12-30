import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Text of the interface. Bundled (see `assets/fonts/` and NOTICE): the app
/// makes no external requests, so no font may come from a CDN.
const String uiFont = 'Inter';

/// Page titles.
const String headingFont = 'Manrope';

/// Chip amounts, codes and key caps: every digit is equally wide, so an
/// amount does not shift while it counts.
const String monoFont = 'SourceCodePro';

/// Gives 6 px on buttons and inputs (`radiusMd`), 8 px on cards (`radiusLg`).
const double _radius = 0.5;

const TextStyle _heading = TextStyle(
  fontFamily: headingFont,
  fontFamilyFallback: [uiFont],
  fontWeight: FontWeight.w600,
);

const Typography _typography = Typography.geist(
  sans: TextStyle(fontFamily: uiFont),
  mono: TextStyle(fontFamily: monoFont),
  inlineCode: TextStyle(
    fontFamily: monoFont,
    fontSize: 14,
    fontWeight: FontWeight.w600,
  ),
);

/// Neutral greys with one green. `primary` is the green that reads as text,
/// icon or ring on the surfaces; filled buttons use [AppColors.primarySolid].
///
/// The surfaces and borders are opaque on purpose: several widgets replace
/// the alpha of a scheme colour, which would undo a translucent one.
const ColorScheme _darkColors = ColorScheme(
  brightness: Brightness.dark,
  background: Color(0xFF131413),
  foreground: Color(0xFFEDEFEE),
  card: Color(0xFF181A19),
  cardForeground: Color(0xFFEDEFEE),
  popover: Color(0xFF1B1D1C),
  popoverForeground: Color(0xFFEDEFEE),
  primary: Color(0xFF4ACD8B),
  primaryForeground: Color(0xFF0B1A12),
  secondary: Color(0xFF1E201F),
  secondaryForeground: Color(0xFFEDEFEE),
  muted: Color(0xFF262827),
  mutedForeground: Color(0xFF989A99),
  accent: Color(0xFF262827),
  accentForeground: Color(0xFFEDEFEE),
  // Lighter than the fill of a destructive button, because this one is
  // also the colour of small error text.
  destructive: Color(0xFFE5706B),
  border: Color(0xFF282A29),
  input: Color(0xFF353736),
  ring: Color(0xFF4ACD8B),
  chart1: Color(0xFF2662D9),
  chart2: Color(0xFF2EB88A),
  chart3: Color(0xFFE88C30),
  chart4: Color(0xFFAF57DB),
  chart5: Color(0xFFE23670),
);

const ColorScheme _lightColors = ColorScheme(
  brightness: Brightness.light,
  background: Color(0xFFFDFDFD),
  foreground: Color(0xFF030303),
  card: Color(0xFFFFFFFF),
  cardForeground: Color(0xFF030303),
  popover: Color(0xFFFFFFFF),
  popoverForeground: Color(0xFF030303),
  primary: Color(0xFF0E7E4E),
  primaryForeground: Color(0xFFFAFCFB),
  secondary: Color(0xFFFFFFFF),
  secondaryForeground: Color(0xFF030303),
  muted: Color(0xFFF1F2F2),
  mutedForeground: Color(0xFF696969),
  accent: Color(0xFFF1F2F2),
  accentForeground: Color(0xFF030303),
  destructive: Color(0xFFAB413E),
  border: Color(0xFFEAEAEA),
  input: Color(0xFFDADADA),
  ring: Color(0xFF2FBA78),
  chart1: Color(0xFFE76E50),
  chart2: Color(0xFF2A9D90),
  chart3: Color(0xFF274754),
  chart4: Color(0xFFE8C468),
  chart5: Color(0xFFF4A462),
);

/// The colours the kit's [ColorScheme] has no slot for.
class AppColors {
  const AppColors._({
    required this.primarySolid,
    required this.primarySolidHover,
    required this.primarySolidForeground,
    required this.destructiveSolid,
    required this.destructiveSolidHover,
    required this.destructiveSolidForeground,
    required this.warning,
  });

  /// Fill of a button that commits to something, and what is written on it.
  final Color primarySolid;
  final Color primarySolidHover;
  final Color primarySolidForeground;

  /// Fill of a button that destroys something, and what is written on it.
  final Color destructiveSolid;
  final Color destructiveSolidHover;
  final Color destructiveSolidForeground;

  /// Text that points out something to correct.
  final Color warning;

  static const _dark = AppColors._(
    primarySolid: Color(0xFF006338),
    primarySolidHover: Color(0xFF007342),
    primarySolidForeground: Color(0xFFEDEFEE),
    destructiveSolid: Color(0xFFB54A46),
    destructiveSolidHover: Color(0xFFA5403C),
    destructiveSolidForeground: Color(0xFFFFF9F8),
    warning: Color(0xFFF2AF48),
  );

  static const _light = AppColors._(
    primarySolid: Color(0xFF0E7E4E),
    primarySolidHover: Color(0xFF0B6B42),
    primarySolidForeground: Color(0xFFFAFCFB),
    destructiveSolid: Color(0xFFAB413E),
    destructiveSolidHover: Color(0xFF973633),
    destructiveSolidForeground: Color(0xFFFFF9F8),
    warning: Color(0xFFAC5800),
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _dark : _light;
}

final ThemeData lightTheme = ThemeData(
  colorScheme: _lightColors,
  radius: _radius,
  typography: _withHeadings,
);

/// The default look; the light one follows the system or the menu.
final ThemeData darkTheme = ThemeData.dark(
  colorScheme: _darkColors,
  radius: _radius,
  typography: _withHeadings,
);

final Typography _withHeadings = _typography.copyWith(
  h1: () => _typography.h1.merge(_heading),
  h2: () => _typography.h2.merge(_heading),
  h3: () => _typography.h3.merge(_heading),
  h4: () => _typography.h4.merge(_heading),
);

/// Follows the system by default; the top bar toggle switches explicitly
/// and the choice is remembered across reloads.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const _key = 'pref:theme';

  @override
  ThemeMode build() {
    SharedPreferences.getInstance().then((p) {
      switch (p.getString(_key)) {
        case 'light':
          state = ThemeMode.light;
        case 'dark':
          state = ThemeMode.dark;
      }
    }).ignore();
    return ThemeMode.system;
  }

  void set(ThemeMode mode) {
    state = mode;
    SharedPreferences.getInstance()
        .then((p) => p.setString(_key, mode.name))
        .ignore();
  }

  /// Flips to the opposite of what is currently rendered.
  void toggle(Brightness current) {
    set(current == Brightness.dark ? ThemeMode.light : ThemeMode.dark);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
