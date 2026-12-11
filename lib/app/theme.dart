// Garden stationery shared by the app, with warm paper, botanical inks,
// seasonal washes and a distinct after-dark palette.
import 'package:material_ui/material_ui.dart';

import '../data/garden_database.dart' show GardenPalette;

const ink = Color(0xff183c32);
const moss = Color(0xff20604a);
const paper = Color(0xfffaf8ef);
const line = Color(0xffd9dcce);
const cardPaper = Color(0xfffffef8);
const serifFamily = 'Source Serif 3';

const bedColors = [
  Color(0xffbfd19f),
  Color(0xfff0cc8b),
  Color(0xffe6ad92),
  Color(0xff9ecfb1),
  Color(0xffdfd4a9),
  Color(0xffe9ad9e),
];

ThemeData buildTheme({
  Brightness brightness = Brightness.light,
  GardenPalette? palette,
}) {
  final dark = brightness == Brightness.dark;
  final background = dark ? const Color(0xff132320) : paper;
  final foreground = dark ? const Color(0xfff2f3df) : ink;
  final card = dark ? const Color(0xff20342e) : cardPaper;
  final outline = dark ? const Color(0xff41584c) : line;
  final primary = dark ? const Color(0xffa5dab1) : moss;
  final secondary = dark ? const Color(0xffc2cfc0) : const Color(0xff4c6157);
  final (day, night) = switch (palette) {
    GardenPalette.spring => (const Color(0xffe4edcf), const Color(0xff384935)),
    GardenPalette.autumn => (const Color(0xfff6e5c4), const Color(0xff51412a)),
    _ => (const Color(0xffdfeddb), const Color(0xff304c3b)),
  };
  final container = dark ? night : day;
  final colors = ColorScheme.fromSeed(
    seedColor: moss,
    brightness: brightness,
    primary: primary,
    onPrimary: dark ? const Color(0xff11382b) : Colors.white,
    primaryContainer: dark ? const Color(0xff2e5144) : const Color(0xffd8ecd9),
    onPrimaryContainer: foreground,
    surface: background,
    onSurface: foreground,
    onSurfaceVariant: secondary,
    outlineVariant: outline,
    secondaryContainer: container,
    onSecondaryContainer: foreground,
    surfaceContainerLow: card,
    surfaceContainerHigh: dark
        ? const Color(0xff2c413a)
        : const Color(0xffeef0e2),
  );
  final radius = BorderRadius.circular(15);
  final border = OutlineInputBorder(
    borderRadius: radius,
    borderSide: BorderSide(color: Color.lerp(outline, secondary, .32)!),
  );
  final button = FilledButton.styleFrom(
    shape: RoundedRectangleBorder(borderRadius: radius),
    minimumSize: const Size(48, 50),
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    textStyle: const TextStyle(
      fontFamily: 'DM Sans',
      fontSize: 15,
      fontWeight: FontWeight.w600,
    ),
  );
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'DM Sans',
    scaffoldBackgroundColor: background,
    colorScheme: colors,
    cardTheme: CardThemeData(
      color: card.withValues(alpha: .975),
      margin: const EdgeInsets.symmetric(vertical: 5),
      elevation: 1,
      surfaceTintColor: Colors.transparent,
      shadowColor: dark ? Colors.black38 : const Color(0x35223b24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: outline),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: background,
      modalBackgroundColor: background,
      dragHandleColor: colors.outline.withValues(alpha: .55),
      dragHandleSize: const Size(40, 4),
      surfaceTintColor: Colors.transparent,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: foreground,
      scrolledUnderElevation: 0,
    ),
    drawerTheme: DrawerThemeData(backgroundColor: background),
    dividerTheme: DividerThemeData(color: outline, thickness: 1),
    chipTheme: ChipThemeData(
      backgroundColor: card,
      selectedColor: primary,
      checkmarkColor: colors.onPrimary,
      labelStyle: TextStyle(
        fontFamily: 'DM Sans',
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: foreground,
      ),
      side: BorderSide(color: outline),
      shape: const StadiumBorder(),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: card,
      indicatorColor: container,
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14),
      minVerticalPadding: 12,
      horizontalTitleGap: 12,
      titleTextStyle: TextStyle(
        fontFamily: 'DM Sans',
        fontWeight: FontWeight.w600,
        fontSize: 16,
        color: foreground,
        height: 1.3,
      ),
      subtitleTextStyle: TextStyle(
        fontFamily: 'DM Sans',
        fontSize: 14,
        color: secondary,
        height: 1.45,
      ),
      iconColor: secondary,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      border: border,
      enabledBorder: border,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      floatingLabelStyle: TextStyle(
        color: foreground,
        fontWeight: FontWeight.w600,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(style: button),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: button.copyWith(
        backgroundColor: WidgetStatePropertyAll(card.withValues(alpha: .93)),
        side: WidgetStatePropertyAll(
          BorderSide(color: Color.lerp(outline, primary, .5)!),
        ),
      ),
    ),
  );
  TextStyle display(double size) => TextStyle(
    fontFamily: serifFamily,
    fontSize: size,
    height: 1.16,
    fontWeight: FontWeight.w600,
    letterSpacing: -size * .025,
    color: foreground,
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineMedium: display(35),
      headlineSmall: display(28),
      titleLarge: display(23),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: foreground,
      ),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(
        height: 1.43,
        letterSpacing: 0,
        color: foreground,
      ),
      bodySmall: base.textTheme.bodySmall?.copyWith(
        fontSize: 13,
        letterSpacing: 0,
        color: secondary,
      ),
    ),
  );
}
