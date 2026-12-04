// Visual identity inspired by a printed garden map: ivory paper, dark green
// ink, moss buttons, DM Sans for the interface and Source Serif for titles.
import 'package:material_ui/material_ui.dart';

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

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'DM Sans',
    scaffoldBackgroundColor: paper,
    colorScheme: ColorScheme.fromSeed(
      seedColor: moss,
      primary: moss,
      surface: paper,
      onSurface: ink,
    ),
    cardTheme: CardThemeData(
      color: cardPaper,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: line),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: paper,
      foregroundColor: ink,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: paper,
      indicatorColor: Color(0xffdee7ce),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cardPaper,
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
      headlineMedium: const TextStyle(
        fontFamily: serifFamily,
        fontSize: 36,
        height: 1.13,
        color: ink,
      ),
      headlineSmall: const TextStyle(
        fontFamily: serifFamily,
        fontSize: 27,
        color: ink,
      ),
      titleLarge: const TextStyle(
        fontFamily: serifFamily,
        fontSize: 22,
        color: ink,
      ),
    ),
  );
}
