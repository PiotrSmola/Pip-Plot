// Visual screenshot tests, skipped unless SCREENSHOTS=1: render the seeded
// app with the bundled fonts on phone, landscape, tablet and foldable sizes,
// in English and Polish, every palette in light and dark, 200% text, the
// first-launch picker, settings and the "More" drawer, plus a sheet of all
// seasonal scenes; write PNG files to build/screenshots and fail on any
// Flutter layout overflow.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_repository.dart';
import 'package:pip_plot/data/grid.dart';
import 'package:pip_plot/data/providers.dart';
import 'package:pip_plot/main.dart';
import 'package:pip_plot/ui/common/garden_bars.dart';
import 'package:pip_plot/ui/common/season_scene.dart';
import 'package:pip_plot/guide/crop_guide.dart';

final screenshotsEnabled = Platform.environment['SCREENSHOTS'] == '1';
const outputDirectory = 'build/screenshots';

class Device {
  const Device(this.name, this.size, this.pixelRatio, {this.features});

  final String name;
  final Size size;
  final double pixelRatio;
  final List<ui.DisplayFeature>? features;
}

const phone = Device('phone', Size(412, 915), 2.625);
const smallPhone = Device('small_phone', Size(360, 640), 3);
const landscape = Device('landscape', Size(915, 412), 2.625);
const tablet = Device('tablet', Size(1280, 800), 2);
const foldableSize = Size(1768 / 2.6, 2208 / 2.6);
final foldable = Device(
  'foldable',
  foldableSize,
  2.6,
  features: [
    ui.DisplayFeature(
      bounds: Rect.fromLTWH(foldableSize.width / 2, 0, 0, foldableSize.height),
      type: ui.DisplayFeatureType.fold,
      state: ui.DisplayFeatureState.postureFlat,
    ),
  ],
);
final foldableBook = Device(
  'foldable_book',
  foldableSize,
  2.6,
  features: [
    ui.DisplayFeature(
      bounds: Rect.fromLTWH(
        foldableSize.width / 2 - 10,
        0,
        20,
        foldableSize.height,
      ),
      type: ui.DisplayFeatureType.hinge,
      state: ui.DisplayFeatureState.postureHalfOpened,
    ),
  ],
);

enum Screen {
  plan(Icons.grid_view_outlined),
  journal(Icons.menu_book_outlined),
  harvests(Icons.shopping_basket_outlined),
  guide(Icons.eco_outlined),
  placeSheet(Icons.grid_view_outlined),
  picker(Icons.grid_view_outlined),
  settings(Icons.grid_view_outlined),
  more(Icons.grid_view_outlined);

  const Screen(this.icon);

  final IconData icon;
}

class Shot {
  const Shot(
    this.device,
    this.language,
    this.screen, {
    this.dark = false,
    this.textScale = 1,
    this.palette = GardenPalette.summer,
  });

  final Device device;
  final String language;
  final Screen screen;
  final bool dark;
  final double textScale;
  final GardenPalette palette;

  String get name => [
    device.name,
    language,
    if (palette != GardenPalette.summer && screen != Screen.picker)
      palette.name,
    if (dark) 'dark',
    if (textScale != 1) 'text${(textScale * 100).round()}',
    switch (screen) {
      Screen.placeSheet => 'place_sheet',
      _ => screen.name,
    },
  ].join('_');
}

final shots = [
  for (final language in ['en', 'pl'])
    for (final screen in mainScreens) Shot(phone, language, screen),
  Shot(phone, 'en', Screen.plan, dark: true),
  Shot(phone, 'en', Screen.journal, dark: true),
  Shot(phone, 'en', Screen.placeSheet, dark: true),
  for (final language in ['en', 'pl'])
    for (final screen in [Screen.plan, Screen.journal, Screen.placeSheet])
      Shot(phone, language, screen, textScale: 2),
  for (final screen in [Screen.plan, Screen.journal, Screen.placeSheet])
    Shot(landscape, 'en', screen),
  for (final screen in [Screen.plan, Screen.journal, Screen.harvests])
    Shot(tablet, 'pl', screen),
  for (final screen in [Screen.plan, Screen.journal, Screen.placeSheet])
    Shot(foldable, 'en', screen),
  Shot(foldableBook, 'pl', Screen.placeSheet),
  for (final screen in mainScreens)
    Shot(smallPhone, 'pl', screen, textScale: 2),
  for (final palette in GardenPalette.values)
    for (final dark in [false, true]) ...[
      Shot(phone, 'en', Screen.plan, palette: palette, dark: dark),
      Shot(phone, 'pl', Screen.journal, palette: palette, dark: dark),
    ],
  Shot(phone, 'en', Screen.picker),
  Shot(phone, 'pl', Screen.picker, dark: true),
  Shot(smallPhone, 'pl', Screen.picker, textScale: 2),
  Shot(phone, 'pl', Screen.settings, palette: GardenPalette.spring),
  Shot(phone, 'en', Screen.settings, dark: true),
  Shot(smallPhone, 'pl', Screen.more, textScale: 2),
  Shot(landscape, 'pl', Screen.plan, palette: GardenPalette.autumn, dark: true),
];

const mainScreens = [
  Screen.plan,
  Screen.journal,
  Screen.harvests,
  Screen.guide,
  Screen.placeSheet,
];

bool fontsLoaded = false;

Future<void> loadFonts() async {
  if (fontsLoaded) return;
  final manifest = jsonDecode(
    await rootBundle.loadString('FontManifest.json'),
  ) as List<dynamic>;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(entry['family'] as String);
    for (final font in (entry['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
  fontsLoaded = true;
}

Future<void> seedGarden(GardenRepository repository) async {
  final season = await repository.addPlot('Za domem', 2026);
  Future<int> bed(String name, GridRect rect) =>
      repository.saveBed(seasonId: season, name: name, rect: rect);
  Future<int> sow(
    int bedId,
    String cropId,
    String day, {
    String variety = '',
  }) => repository.sow(
    bedId: bedId,
    cropId: cropId,
    customName: null,
    variety: variety,
    day: day,
  );
  Future<void> harvest(
    int planting,
    String day,
    double amount,
    HarvestUnit unit, {
    double? moisture,
    String note = '',
  }) => repository.recordHarvest(
    plantingId: planting,
    day: day,
    amount: amount,
    unit: unit,
    moisture: moisture,
    note: note,
  );

  final fence = await bed('Przy płocie', const GridRect(0, 0, 5, 2));
  final second = await bed('Grządka 2', const GridRect(0, 3, 3, 3));
  final field = await bed('Pole', const GridRect(4, 3, 8, 5));
  final herbs = await bed('Zioła', const GridRect(0, 7, 3, 3));
  final window = await bed('Pod oknem', const GridRect(6, 0, 6, 2));

  final wheat = await sow(field, 'winter_wheat', '2025-10-01');
  final carrot = await sow(fence, 'carrot', '2026-04-12', variety: 'Nantejska');
  final radish = await sow(second, 'radish', '2026-04-05');
  final tomato = await sow(window, 'tomato', '2026-05-18', variety: 'Malinowy');
  await harvest(radish, '2026-05-08', 24, HarvestUnit.pcs);
  await harvest(radish, '2026-05-12', 350, HarvestUnit.g);
  await repository.finishPlanting(radish, '2026-05-12');
  final bean = await sow(second, 'bush_bean', '2026-05-20');
  await harvest(carrot, '2026-07-20', 1.2, HarvestUnit.kg);
  await harvest(carrot, '2026-08-05', 850, HarvestUnit.g);
  await harvest(bean, '2026-07-28', 640, HarvestUnit.g);
  await harvest(tomato, '2026-08-10', 12, HarvestUnit.pcs);
  await harvest(
    wheat,
    '2026-07-25',
    4.8,
    HarvestUnit.kg,
    moisture: 14.5,
    note: 'Sucho, kłosy pełne',
  );

  await repository.saveJob(
    seasonId: season,
    kind: WorkKind.water,
    day: '2026-06-14',
    note: 'Po upale',
    bedIds: [fence, second],
  );
  await repository.saveJob(
    seasonId: season,
    kind: WorkKind.weed,
    day: '2026-05-02',
    note: '',
    bedIds: [field],
  );
  await repository.saveJob(
    seasonId: season,
    kind: WorkKind.feed,
    day: '2026-06-01',
    note: 'Kompost',
    bedIds: [window],
  );
  await repository.saveJob(
    seasonId: season,
    kind: WorkKind.custom,
    day: '2026-06-20',
    note: 'Ściółkowanie słomą',
    bedIds: [herbs, fence],
  );
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final pixelRatio = tester.view.devicePixelRatio;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File('$outputDirectory/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
  });
}

Future<void> renderShot(WidgetTester tester, Shot shot) async {
  final device = shot.device;
  tester.view.physicalSize = device.size * device.pixelRatio;
  tester.view.devicePixelRatio = device.pixelRatio;
  if (device.features case final features?) {
    tester.view.displayFeatures = features;
  }
  tester.platformDispatcher.localesTestValue = [Locale(shot.language)];
  tester.platformDispatcher.textScaleFactorTestValue = shot.textScale;
  tester.platformDispatcher.platformBrightnessTestValue = shot.dark
      ? Brightness.dark
      : Brightness.light;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final guide = await tester.runAsync(() async {
    await loadFonts();
    return CropGuide.parse(
      await rootBundle.loadString('assets/guide/crops.json'),
    );
  });
  final db = GardenDatabase(NativeDatabase.memory());
  final repository = GardenRepository(db);
  await seedGarden(repository);
  await repository.setLanguage(shot.language);
  await repository.setBrightness(
    shot.dark ? BrightnessMode.dark : BrightnessMode.light,
  );
  if (shot.screen != Screen.picker) await repository.setPalette(shot.palette);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });

  final boundaryKey = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: boundaryKey,
      child: ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          cropGuideProvider.overrideWith((ref) async => guide!),
        ],
        child: const PipPlot(),
      ),
    ),
  );
  await settle(tester);
  if (shot.screen == Screen.picker) {
    await capture(tester, boundaryKey, shot.name);
    return;
  }
  final inDock = find.descendant(
    of: find.byType(GardenDock),
    matching: find.byIcon(shot.screen.icon),
  );
  if (inDock.evaluate().isNotEmpty) {
    await tester.tap(inDock);
  } else {
    await tester.tap(find.byIcon(Icons.more_horiz));
    await settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(Drawer),
        matching: find.byIcon(shot.screen.icon),
      ),
    );
  }
  await settle(tester);
  if (shot.screen == Screen.settings) {
    await tester.tap(find.byIcon(Icons.tune).first);
    await settle(tester);
  }
  if (shot.screen == Screen.more) {
    await tester.tap(find.byIcon(Icons.more_horiz));
    await settle(tester);
  }
  if (shot.screen == Screen.placeSheet) {
    final bed = find.textContaining('Przy płocie').first;
    Scrollable.ensureVisible(tester.element(bed), alignment: .5);
    await settle(tester);
    await tester.tap(bed);
    await settle(tester);
  }
  await capture(tester, boundaryKey, shot.name);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  group(
    'Screenshots',
    skip: screenshotsEnabled ? false : 'Set SCREENSHOTS=1 to render them',
    () {
      testWidgets('scenes', (tester) async {
        tester.view.physicalSize = const Size(960, 1200);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final key = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: Column(
              textDirection: TextDirection.ltr,
              children: [
                for (final palette in GardenPalette.values)
                  Expanded(
                    child: Row(
                      textDirection: TextDirection.ltr,
                      children: [
                        for (final dark in [false, true])
                          Expanded(
                            child: SeasonScene(palette: palette, dark: dark),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
        await capture(tester, key, 'scenes');
      });
      for (final shot in shots) {
        testWidgets(shot.name, (tester) async {
          await renderShot(tester, shot);
          final error = tester.takeException();
          expect(
            error,
            isNull,
            reason: '${shot.name} reported a layout error: $error',
          );
        });
      }
    },
  );
}
