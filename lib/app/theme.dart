// Visual identity: three seasonal palettes (spring, summer, autumn) in light
// and dark variants, Atkinson Hyperlegible Next for the interface, Alegreya
// for display and headline text, and the garden colours used by the plan,
// the floating bars and the seasonal illustrations.
import 'package:material_ui/material_ui.dart';

import '../data/garden_database.dart';

const sansFamily = 'Atkinson Hyperlegible Next';
const serifFamily = 'Alegreya';
const defaultPalette = GardenPalette.summer;

class PaletteTones {
  const PaletteTones({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.tertiary,
    required this.onTertiary,
    required this.surface,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.containers,
    required this.chrome,
    required this.beds,
  });

  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color tertiary;
  final Color onTertiary;
  final Color surface;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;
  final List<Color> containers;
  final Color chrome;
  final List<Color> beds;
}

const _springLight = PaletteTones(
  primary: Color(0xff8c3a62),
  onPrimary: Color(0xffffffff),
  primaryContainer: Color(0xfff5d3e3),
  onPrimaryContainer: Color(0xff3d0c25),
  secondary: Color(0xff4b6f36),
  onSecondary: Color(0xffffffff),
  secondaryContainer: Color(0xffdcecc9),
  onSecondaryContainer: Color(0xff15300a),
  tertiary: Color(0xff8a5410),
  onTertiary: Color(0xffffffff),
  surface: Color(0xfffbf6f3),
  onSurface: Color(0xff33232e),
  onSurfaceVariant: Color(0xff5e4a56),
  outline: Color(0xff85707c),
  outlineVariant: Color(0xffe8d6de),
  containers: [
    Color(0xfffffdfc),
    Color(0xfff9eef1),
    Color(0xfff5e7ec),
    Color(0xfff1e0e7),
    Color(0xffecd9e1),
  ],
  chrome: Color(0xfff6e4ec),
  beds: [
    Color(0xffdccbea),
    Color(0xfff3c9d3),
    Color(0xfff2e3a6),
    Color(0xffc9e3c3),
    Color(0xffc8ddee),
  ],
);

const _springDark = PaletteTones(
  primary: Color(0xfff3a8cb),
  onPrimary: Color(0xff50102f),
  primaryContainer: Color(0xff6e2a4b),
  onPrimaryContainer: Color(0xffffd9e8),
  secondary: Color(0xffa9d58e),
  onSecondary: Color(0xff1c3a0b),
  secondaryContainer: Color(0xff34502a),
  onSecondaryContainer: Color(0xffcdefb7),
  tertiary: Color(0xfff0c36c),
  onTertiary: Color(0xff402a00),
  surface: Color(0xff1c171d),
  onSurface: Color(0xfff1e5ec),
  onSurfaceVariant: Color(0xffd3c0cb),
  outline: Color(0xff9e8b96),
  outlineVariant: Color(0xff4b3e46),
  containers: [
    Color(0xff161217),
    Color(0xff231d24),
    Color(0xff282128),
    Color(0xff322a32),
    Color(0xff3d343c),
  ],
  chrome: Color(0xff30272f),
  beds: [
    Color(0xff4b3d5c),
    Color(0xff5c3442),
    Color(0xff575027),
    Color(0xff2f4c34),
    Color(0xff2d465b),
  ],
);

const _summerLight = PaletteTones(
  primary: Color(0xff315c40),
  onPrimary: Color(0xffffffff),
  primaryContainer: Color(0xffcfe6c9),
  onPrimaryContainer: Color(0xff0f2a18),
  secondary: Color(0xff5a692d),
  onSecondary: Color(0xffffffff),
  secondaryContainer: Color(0xffe2e8c4),
  onSecondaryContainer: Color(0xff1e2606),
  tertiary: Color(0xff8a4f2a),
  onTertiary: Color(0xffffffff),
  surface: Color(0xfffaf8ef),
  onSurface: Color(0xff20382d),
  onSurfaceVariant: Color(0xff4a5e50),
  outline: Color(0xff75806f),
  outlineVariant: Color(0xffd5d9c9),
  containers: [
    Color(0xfffffdf7),
    Color(0xfff3f3e6),
    Color(0xffeeefe0),
    Color(0xffe8eada),
    Color(0xffe2e5d3),
  ],
  chrome: Color(0xffe5ecd9),
  beds: [
    Color(0xffc7cfaa),
    Color(0xffdfbf86),
    Color(0xffdba998),
    Color(0xffa9c5b0),
    Color(0xffbbd3da),
  ],
);

const _summerDark = PaletteTones(
  primary: Color(0xff9ed3a8),
  onPrimary: Color(0xff07391a),
  primaryContainer: Color(0xff22502f),
  onPrimaryContainer: Color(0xffbaf0c4),
  secondary: Color(0xffc6d49a),
  onSecondary: Color(0xff2d3507),
  secondaryContainer: Color(0xff414c1c),
  onSecondaryContainer: Color(0xffe2f0b4),
  tertiary: Color(0xfff0b48d),
  onTertiary: Color(0xff4a2208),
  surface: Color(0xff121a15),
  onSurface: Color(0xffe2ebdf),
  onSurfaceVariant: Color(0xffbccabd),
  outline: Color(0xff87958a),
  outlineVariant: Color(0xff39463d),
  containers: [
    Color(0xff0d140f),
    Color(0xff1a231d),
    Color(0xff1e2821),
    Color(0xff28332b),
    Color(0xff323e36),
  ],
  chrome: Color(0xff223127),
  beds: [
    Color(0xff3a4a2c),
    Color(0xff574722),
    Color(0xff563a30),
    Color(0xff2a4a3b),
    Color(0xff2b4650),
  ],
);

const _autumnLight = PaletteTones(
  primary: Color(0xff85500e),
  onPrimary: Color(0xffffffff),
  primaryContainer: Color(0xfff6dda8),
  onPrimaryContainer: Color(0xff2e1a00),
  secondary: Color(0xff7a4e2d),
  onSecondary: Color(0xffffffff),
  secondaryContainer: Color(0xfff0dcc8),
  onSecondaryContainer: Color(0xff2e1606),
  tertiary: Color(0xff5a6629),
  onTertiary: Color(0xffffffff),
  surface: Color(0xfffbf5e7),
  onSurface: Color(0xff3b2a14),
  onSurfaceVariant: Color(0xff64513a),
  outline: Color(0xff8a7660),
  outlineVariant: Color(0xffe5d6b9),
  containers: [
    Color(0xfffffcf4),
    Color(0xfff7eedb),
    Color(0xfff3e8d2),
    Color(0xffeee2c8),
    Color(0xffe8dbbe),
  ],
  chrome: Color(0xfff3e3c0),
  beds: [
    Color(0xffebd18c),
    Color(0xffe2ae86),
    Color(0xffcdc891),
    Color(0xffefe1b6),
    Color(0xffd7a194),
  ],
);

const _autumnDark = PaletteTones(
  primary: Color(0xfff0be5e),
  onPrimary: Color(0xff402a00),
  primaryContainer: Color(0xff5e4211),
  onPrimaryContainer: Color(0xffffdfa4),
  secondary: Color(0xffe6be9c),
  onSecondary: Color(0xff44270f),
  secondaryContainer: Color(0xff5b3d24),
  onSecondaryContainer: Color(0xffffdcc2),
  tertiary: Color(0xffc7d08e),
  onTertiary: Color(0xff2c3300),
  surface: Color(0xff1c1610),
  onSurface: Color(0xfff1e6d3),
  onSurfaceVariant: Color(0xffd5c4ac),
  outline: Color(0xffa08f78),
  outlineVariant: Color(0xff4a3e2f),
  containers: [
    Color(0xff17120c),
    Color(0xff241d15),
    Color(0xff292119),
    Color(0xff332a20),
    Color(0xff3e3429),
  ],
  chrome: Color(0xff32291d),
  beds: [
    Color(0xff5b4620),
    Color(0xff5e3a22),
    Color(0xff474a2b),
    Color(0xff51472f),
    Color(0xff5b322c),
  ],
);

PaletteTones paletteTones(GardenPalette palette, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return switch (palette) {
    GardenPalette.spring => dark ? _springDark : _springLight,
    GardenPalette.summer => dark ? _summerDark : _summerLight,
    GardenPalette.autumn => dark ? _autumnDark : _autumnLight,
  };
}

ThemeMode themeModeOf(BrightnessMode mode) => switch (mode) {
  BrightnessMode.system => ThemeMode.system,
  BrightnessMode.light => ThemeMode.light,
  BrightnessMode.dark => ThemeMode.dark,
};

class GardenColors extends ThemeExtension<GardenColors> {
  const GardenColors({
    required this.palette,
    required this.dark,
    required this.beds,
    required this.bedOutline,
    required this.chrome,
    required this.chromeBorder,
    required this.chromeShadows,
    required this.plotGround,
    required this.plotGrid,
  });

  final GardenPalette palette;
  final bool dark;
  final List<Color> beds;
  final Color bedOutline;
  final Color chrome;
  final Color chromeBorder;
  final List<BoxShadow> chromeShadows;
  final Color plotGround;
  final Color plotGrid;

  static final _fallback = {
    for (final brightness in Brightness.values)
      brightness: buildTheme(brightness: brightness).extension<GardenColors>()!,
  };

  static GardenColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<GardenColors>() ?? _fallback[theme.brightness]!;
  }

  Color bed(int placeId) => beds[placeId % beds.length];

  @override
  GardenColors copyWith({
    GardenPalette? palette,
    bool? dark,
    List<Color>? beds,
    Color? bedOutline,
    Color? chrome,
    Color? chromeBorder,
    List<BoxShadow>? chromeShadows,
    Color? plotGround,
    Color? plotGrid,
  }) => GardenColors(
    palette: palette ?? this.palette,
    dark: dark ?? this.dark,
    beds: beds ?? this.beds,
    bedOutline: bedOutline ?? this.bedOutline,
    chrome: chrome ?? this.chrome,
    chromeBorder: chromeBorder ?? this.chromeBorder,
    chromeShadows: chromeShadows ?? this.chromeShadows,
    plotGround: plotGround ?? this.plotGround,
    plotGrid: plotGrid ?? this.plotGrid,
  );

  @override
  GardenColors lerp(GardenColors? other, double t) {
    if (other == null) return this;
    final end = t < .5 ? this : other;
    return GardenColors(
      palette: end.palette,
      dark: end.dark,
      beds: [
        for (var i = 0; i < beds.length && i < other.beds.length; i++)
          Color.lerp(beds[i], other.beds[i], t)!,
      ],
      bedOutline: Color.lerp(bedOutline, other.bedOutline, t)!,
      chrome: Color.lerp(chrome, other.chrome, t)!,
      chromeBorder: Color.lerp(chromeBorder, other.chromeBorder, t)!,
      chromeShadows: BoxShadow.lerpList(chromeShadows, other.chromeShadows, t)!,
      plotGround: Color.lerp(plotGround, other.plotGround, t)!,
      plotGrid: Color.lerp(plotGrid, other.plotGrid, t)!,
    );
  }
}

ColorScheme gardenColorScheme(GardenPalette palette, Brightness brightness) {
  final tones = paletteTones(palette, brightness);
  return ColorScheme.fromSeed(
    seedColor: tones.primary,
    brightness: brightness,
  ).copyWith(
    primary: tones.primary,
    onPrimary: tones.onPrimary,
    primaryContainer: tones.primaryContainer,
    onPrimaryContainer: tones.onPrimaryContainer,
    secondary: tones.secondary,
    onSecondary: tones.onSecondary,
    secondaryContainer: tones.secondaryContainer,
    onSecondaryContainer: tones.onSecondaryContainer,
    tertiary: tones.tertiary,
    onTertiary: tones.onTertiary,
    surface: tones.surface,
    onSurface: tones.onSurface,
    onSurfaceVariant: tones.onSurfaceVariant,
    outline: tones.outline,
    outlineVariant: tones.outlineVariant,
    surfaceContainerLowest: tones.containers[0],
    surfaceContainerLow: tones.containers[1],
    surfaceContainer: tones.containers[2],
    surfaceContainerHigh: tones.containers[3],
    surfaceContainerHighest: tones.containers[4],
    surfaceTint: tones.primary,
  );
}

TextTheme _gardenTextTheme(TextTheme base) {
  TextStyle serif(TextStyle? style, double size, FontWeight weight) =>
      style!.copyWith(
        fontFamily: serifFamily,
        fontSize: size,
        fontWeight: weight,
        height: 1.15,
        letterSpacing: 0,
      );
  TextStyle sans(
    TextStyle? style,
    double size,
    FontWeight weight, {
    double height = 1.35,
  }) => style!.copyWith(
    fontFamily: sansFamily,
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: 0,
  );
  return base.copyWith(
    displayLarge: serif(base.displayLarge, 54, FontWeight.w500),
    displayMedium: serif(base.displayMedium, 44, FontWeight.w500),
    displaySmall: serif(base.displaySmall, 38, FontWeight.w500),
    headlineLarge: serif(base.headlineLarge, 36, FontWeight.w600),
    headlineMedium: serif(base.headlineMedium, 34, FontWeight.w600),
    headlineSmall: serif(base.headlineSmall, 27, FontWeight.w600),
    titleLarge: sans(base.titleLarge, 20, FontWeight.w700, height: 1.25),
    titleMedium: sans(base.titleMedium, 16, FontWeight.w700, height: 1.3),
    titleSmall: sans(base.titleSmall, 14.5, FontWeight.w700, height: 1.3),
    bodyLarge: sans(base.bodyLarge, 16.5, FontWeight.w400),
    bodyMedium: sans(base.bodyMedium, 15, FontWeight.w400),
    bodySmall: sans(base.bodySmall, 13, FontWeight.w400),
    labelLarge: sans(base.labelLarge, 15, FontWeight.w600, height: 1.25),
    labelMedium: sans(base.labelMedium, 13, FontWeight.w600, height: 1.25),
    labelSmall: sans(base.labelSmall, 11.5, FontWeight.w600, height: 1.25),
  );
}

ThemeData buildTheme({
  GardenPalette palette = defaultPalette,
  Brightness brightness = Brightness.light,
}) {
  final scheme = gardenColorScheme(palette, brightness);
  final tones = paletteTones(palette, brightness);
  final dark = brightness == Brightness.dark;
  final garden = GardenColors(
    palette: palette,
    dark: dark,
    beds: tones.beds,
    bedOutline: scheme.primary.withValues(alpha: dark ? .7 : .55),
    chrome: tones.chrome,
    chromeBorder: dark
        ? scheme.outline.withValues(alpha: .35)
        : scheme.outlineVariant.withValues(alpha: .7),
    chromeShadows: dark
        ? const []
        : [
            BoxShadow(
              color: scheme.onSurface.withValues(alpha: .10),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: scheme.onSurface.withValues(alpha: .06),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
    plotGround: scheme.surfaceContainerHigh,
    plotGrid: scheme.outlineVariant,
  );
  final rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: sansFamily,
    scaffoldBackgroundColor: scheme.surface,
    extensions: [garden],
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLowest,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      scrolledUnderElevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: rounded,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      modalBackgroundColor: scheme.surfaceContainerLow,
      dragHandleColor: scheme.outline,
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(left: Radius.circular(24)),
      ),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant),
  );
  return base.copyWith(textTheme: _gardenTextTheme(base.textTheme));
}
