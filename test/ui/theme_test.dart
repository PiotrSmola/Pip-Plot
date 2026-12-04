// Theme and chrome tests: every palette in light and dark has readable
// contrast and the right fonts, the first launch shows the palette picker and
// saves the choice, the theme mode follows the brightness preference, and the
// dock exposes selected tabs and moves the rest into the "More" drawer.
import 'package:drift/native.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pip_plot/app/home_screen.dart';
import 'package:pip_plot/app/theme.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_repository.dart';
import 'package:pip_plot/data/providers.dart';
import 'package:pip_plot/guide/crop_guide.dart';
import 'package:pip_plot/main.dart';
import 'package:pip_plot/ui/common/garden_bars.dart';

import '../screenshots/screenshots_test.dart' show loadFonts;

double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return ((la > lb ? la : lb) + .05) / ((la > lb ? lb : la) + .05);
}

Future<(GardenDatabase, CropGuide)> start(
  WidgetTester tester, {
  Size size = const Size(412, 915),
  double textScale = 1,
  GardenPalette? palette = GardenPalette.summer,
  bool realFonts = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final guide = await tester.runAsync(() async {
    if (realFonts) await loadFonts();
    return CropGuide.parse(
      await rootBundle.loadString('assets/guide/crops.json'),
    );
  });
  final db = GardenDatabase(NativeDatabase.memory());
  final repository = GardenRepository(db);
  await repository.setLanguage('en');
  if (palette != null) await repository.setPalette(palette);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        cropGuideProvider.overrideWith((ref) async => guide!),
      ],
      child: const PipPlot(),
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  return (db, guide!);
}

Finder dockLabel(String label) =>
    find.descendant(of: find.byType(GardenDock), matching: find.text(label));

void main() {
  test('every palette builds readable light and dark themes', () {
    final primaries = <Color>{};
    for (final palette in GardenPalette.values) {
      for (final brightness in Brightness.values) {
        final theme = buildTheme(palette: palette, brightness: brightness);
        final colors = theme.colorScheme;
        final garden = theme.extension<GardenColors>()!;
        final reason = '${palette.name} ${brightness.name}';
        expect(theme.brightness, brightness, reason: reason);
        expect(garden.palette, palette, reason: reason);
        for (final (foreground, background, name) in [
          (colors.onSurface, colors.surface, 'onSurface'),
          (colors.onSurfaceVariant, colors.surface, 'onSurfaceVariant'),
          (colors.onPrimary, colors.primary, 'onPrimary'),
          (colors.onPrimaryContainer, colors.primaryContainer, 'container'),
          (colors.onSecondaryContainer, colors.secondaryContainer, 'chip'),
          (colors.onSurface, colors.surfaceContainerLowest, 'card'),
          (colors.onSurface, garden.chrome, 'bars'),
          (colors.onSurfaceVariant, garden.chrome, 'dock label'),
          (colors.primary, colors.surface, 'primary text'),
          for (final bed in garden.beds) (colors.onSurface, bed, 'bed label'),
        ]) {
          expect(
            contrast(foreground, background),
            greaterThanOrEqualTo(4.5),
            reason: '$reason $name',
          );
        }
        expect(garden.beds.toSet(), hasLength(garden.beds.length));
        expect(garden.chrome, isNot(colors.surface), reason: reason);
        expect(garden.chromeShadows.isEmpty, brightness == Brightness.dark);
        expect(theme.textTheme.headlineMedium!.fontFamily, serifFamily);
        expect(theme.textTheme.headlineSmall!.fontFamily, serifFamily);
        for (final style in [
          theme.textTheme.titleLarge,
          theme.textTheme.titleMedium,
          theme.textTheme.bodyLarge,
          theme.textTheme.bodyMedium,
          theme.textTheme.labelLarge,
          theme.textTheme.labelMedium,
        ]) {
          expect(style!.fontFamily, sansFamily, reason: reason);
        }
        primaries.add(colors.primary);
      }
    }
    expect(primaries, hasLength(6));
  });

  testWidgets('First launch shows the palette picker and saves the choice', (
    tester,
  ) async {
    final (db, _) = await start(tester, palette: null);
    expect(find.text('Welcome to Pip & Plot'), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
    Scrollable.ensureVisible(
      tester.element(find.text('Autumn')),
      alignment: .5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Autumn'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Start planning'), 300);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start planning'));
    await tester.pumpAndSettle();
    final preferences = (await GardenRepository(db).loadSnapshot()).preferences;
    expect(preferences.palette, GardenPalette.autumn);
    expect(preferences.brightness, BrightnessMode.dark);
    expect(find.byType(HomeScreen), findsOneWidget);
    final theme = Theme.of(tester.element(find.byType(HomeScreen)));
    expect(theme.brightness, Brightness.dark);
    expect(theme.extension<GardenColors>()!.palette, GardenPalette.autumn);
  });

  testWidgets('Theme mode follows the brightness preference', (tester) async {
    final (db, _) = await start(tester);
    final repository = GardenRepository(db);
    ThemeMode? mode() =>
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode;
    expect(mode(), ThemeMode.system);
    await repository.setBrightness(BrightnessMode.dark);
    await tester.pumpAndSettle();
    expect(mode(), ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.byType(HomeScreen))).brightness,
      Brightness.dark,
    );
    await repository.setBrightness(BrightnessMode.light);
    await tester.pumpAndSettle();
    expect(mode(), ThemeMode.light);
    await repository.setPalette(GardenPalette.spring);
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(HomeScreen)))
          .extension<GardenColors>()!
          .palette,
      GardenPalette.spring,
    );
  });

  testWidgets('Dock tabs report their selected state and all fit', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await start(tester, realFonts: true);
    expect(find.byIcon(Icons.more_horiz), findsNothing);
    for (final label in ['Plan', 'Journal', 'Harvests', 'Crop guide']) {
      expect(dockLabel(label), findsOneWidget);
      expect(
        tester.getSize(dockLabel(label)).height,
        lessThan(tester.getSize(find.byType(GardenDock)).height),
      );
    }
    expect(
      tester.getSemantics(dockLabel('Plan')),
      isSemantics(
        label: 'Plan',
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(dockLabel('Journal')).getSemanticsData().role,
      SemanticsRole.tab,
    );
    await tester.tap(dockLabel('Journal'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(dockLabel('Journal')),
      isSemantics(isSelected: true),
    );
    expect(
      tester.getSemantics(dockLabel('Plan')),
      isSemantics(isSelected: false, hasSelectedState: true),
    );
    final plan = tester.getRect(
      find
          .ancestor(of: dockLabel('Plan'), matching: find.byType(InkWell))
          .first,
    );
    expect(plan.height, greaterThanOrEqualTo(48));
    expect(plan.width, greaterThanOrEqualTo(48));
    handle.dispose();
  });

  testWidgets('Narrow screen with large text moves tabs into the drawer', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await start(
      tester,
      size: const Size(360, 640),
      textScale: 2,
      realFonts: true,
    );
    final more = find.byIcon(Icons.more_horiz);
    expect(more, findsOneWidget);
    expect(dockLabel('Plan'), findsOneWidget);
    expect(dockLabel('Harvests'), findsNothing);
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('More'), findsWidgets);
    final drawer = find.byType(Drawer);
    expect(drawer, findsOneWidget);
    expect(tester.widget<Drawer>(drawer).semanticLabel, 'More');
    final harvests = find.descendant(
      of: drawer,
      matching: find.text('Harvests'),
    );
    expect(tester.getSize(harvests).height, lessThan(200));
    final tile = find.ancestor(of: harvests, matching: find.byType(ListTile));
    expect(tester.getSize(tile).height, greaterThanOrEqualTo(48));
    await tester.tap(harvests);
    await tester.pumpAndSettle();
    expect(drawer, findsNothing);
    expect(
      tester.getSemantics(dockLabel('More')),
      isSemantics(isSelected: true),
    );
    expect(
      tester.getSemantics(dockLabel('Plan')),
      isSemantics(isSelected: false),
    );
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ListTile>(
            find.ancestor(
              of: find.descendant(of: drawer, matching: find.text('Harvests')),
              matching: find.byType(ListTile),
            ),
          )
          .selected,
      isTrue,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(drawer, findsNothing);
    handle.dispose();
  });
}
