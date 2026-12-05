// Visual identity inspired by a printed garden map: ivory paper, dark green
// ink, moss buttons, DM Sans for the interface and Source Serif for titles.
import 'package:material_ui/material_ui.dart';

import '../data/garden_database.dart' show GardenPalette;

const ink = Color(0xff20382d);
const moss = Color(0xff315c40);
const paper = Color(0xfffaf8ef);
const line = Color(0xffd5d9c9);
const cardPaper = Color(0xfffffdf7);
const serifFamily = 'Source Serif 3';

const bedColors = [
  Color(0xffc7cfaa),
  Color(0xffdfbf86),
  Color(0xffdba998),
  Color(0xffa9c5b0),
];

ThemeData buildTheme({
  Brightness brightness = Brightness.light,
  GardenPalette? palette,
}) {
  final dark = brightness == Brightness.dark;
  final background = dark ? const Color(0xff171f19) : paper;
  final foreground = dark ? const Color(0xffe6eee0) : ink;
  final card = dark ? const Color(0xff222d24) : cardPaper;
  final outline = dark ? const Color(0xff465347) : line;
  final (container, onContainer) = switch ((palette, dark)) {
    (GardenPalette.spring, false) => (const Color(0xffe6edcd), ink),
    (GardenPalette.spring, true) => (
      const Color(0xff3d482b),
      const Color(0xffeef4dd),
    ),
    (GardenPalette.summer, false) => (const Color(0xffd5e8d2), ink),
    (GardenPalette.summer, true) => (
      const Color(0xff304735),
      const Color(0xffe1f3df),
    ),
    (GardenPalette.autumn, false) => (const Color(0xfff2dfb6), ink),
    (GardenPalette.autumn, true) => (
      const Color(0xff514124),
      const Color(0xffffefcb),
    ),
    _ => (null, null),
  };
  final colors = ColorScheme.fromSeed(
    seedColor: moss,
    brightness: brightness,
    primary: dark ? const Color(0xffa4cba9) : moss,
    surface: background,
    onSurface: foreground,
    outlineVariant: outline,
    secondaryContainer: container,
    onSecondaryContainer: onContainer,
  );
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'DM Sans',
    scaffoldBackgroundColor: background,
    colorScheme: colors,
    cardTheme: CardThemeData(
      color: card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: outline),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: foreground,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: background,
      indicatorColor:
          container ??
          (dark ? colors.secondaryContainer : const Color(0xffdee7ce)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineMedium: TextStyle(
        fontFamily: serifFamily,
        fontSize: 36,
        height: 1.13,
        color: foreground,
      ),
      headlineSmall: TextStyle(
        fontFamily: serifFamily,
        fontSize: 27,
        color: foreground,
      ),
      titleLarge: TextStyle(
        fontFamily: serifFamily,
        fontSize: 22,
        color: foreground,
      ),
    ),
  );
}
