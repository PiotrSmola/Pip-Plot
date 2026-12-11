// Visual screenshot tests, skipped unless SCREENSHOTS=1: render the seeded
// app with the bundled fonts on phone, landscape, tablet and foldable sizes,
// in English and Polish, dark mode and 200% text, write PNG files to
// build/screenshots and fail on any Flutter layout overflow.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pip_plot/app/garden_dock.dart';
import 'package:pip_plot/data/calendar_day.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_repository.dart';
import 'package:pip_plot/data/grid.dart';
import 'package:pip_plot/data/providers.dart';
import 'package:pip_plot/main.dart';
import 'package:pip_plot/guide/crop_guide.dart';
import 'package:pip_plot/ui/common/garden_icons.dart';
import 'package:pip_plot/ui/overview/overview_tab.dart';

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
const galleryPhone = Device('gallery', Size(412, 915), 1.5);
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
  welcome(Icons.home_outlined),
  more(Icons.more_horiz),
  settings(Icons.home_outlined),
  styles(Icons.home_outlined),
  seasons(Icons.home_outlined),
  crop(Icons.eco_outlined),
  places(Icons.grid_view_outlined),
  tasks(Icons.checklist_outlined),
  calendar(Icons.calendar_month_outlined),
  seeds(Icons.inventory_2_outlined),
  rotation(Icons.grid_view_outlined),
  rotationPreview(Icons.grid_view_outlined),
  observations(Icons.grid_view_outlined),
  compare(Icons.compare_arrows),
  ornamental(Icons.grid_view_outlined),
  overview(Icons.home_outlined),
  plan(Icons.grid_view_outlined),
  journal(Icons.menu_book_outlined),
  harvests(Icons.shopping_basket_outlined),
  guide(Icons.eco_outlined),
  placeSheet(Icons.grid_view_outlined),
  largeField(Icons.grid_view_outlined),
  largeFieldEdit(Icons.grid_view_outlined),
  plotForm(Icons.grid_view_outlined);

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
    this.palette,
    this.guideGroup,
  });

  final Device device;
  final String language;
  final Screen screen;
  final bool dark;
  final double textScale;
  final GardenPalette? palette;
  final CropGroup? guideGroup;

  String get name => [
    device.name,
    language,
    if (dark) 'dark',
    if (palette case final value?) value.name,
    if (textScale != 1) 'text${(textScale * 100).round()}',
    switch (screen) {
      Screen.placeSheet => 'place_sheet',
      Screen.largeField => 'large_field',
      Screen.largeFieldEdit => 'large_field_edit',
      Screen.plotForm => 'plot_form',
      _ => screen.name,
    },
    if (guideGroup case final group?) group.name,
  ].join('_');
}

final appScreens = Screen.values.where(
  (screen) => ![
    Screen.welcome,
    Screen.more,
    Screen.settings,
    Screen.styles,
    Screen.seasons,
    Screen.crop,
    Screen.places,
    Screen.tasks,
    Screen.calendar,
    Screen.seeds,
    Screen.rotation,
    Screen.rotationPreview,
    Screen.observations,
    Screen.compare,
    Screen.ornamental,
  ].contains(screen),
);
final shots = [
  for (final language in ['en', 'pl'])
    for (final palette in GardenPalette.values)
      for (final dark in [false, true])
        Shot(
          galleryPhone,
          language,
          Screen.welcome,
          palette: palette,
          dark: dark,
        ),
  for (final language in ['en', 'pl'])
    for (final screen in appScreens) Shot(phone, language, screen),
  Shot(phone, 'pl', Screen.overview, palette: GardenPalette.autumn),
  Shot(phone, 'pl', Screen.more, palette: GardenPalette.summer),
  for (final screen in [
    Screen.settings,
    Screen.styles,
    Screen.seasons,
    Screen.crop,
    Screen.places,
  ])
    Shot(phone, 'pl', screen, palette: GardenPalette.spring),
  Shot(smallPhone, 'pl', Screen.more, dark: true, textScale: 2),
  Shot(smallPhone, 'pl', Screen.settings, dark: true, textScale: 2),
  Shot(smallPhone, 'pl', Screen.crop, dark: true, textScale: 2),
  for (final screen in [
    Screen.overview,
    Screen.more,
    Screen.compare,
    Screen.tasks,
    Screen.calendar,
    Screen.harvests,
    Screen.seeds,
    Screen.ornamental,
    Screen.settings,
    Screen.crop,
  ])
    Shot(phone, 'en', screen, palette: GardenPalette.autumn, dark: true),
  Shot(phone, 'pl', Screen.plan, palette: GardenPalette.summer),
  Shot(phone, 'pl', Screen.journal, palette: GardenPalette.spring),
  Shot(phone, 'pl', Screen.tasks, palette: GardenPalette.summer),
  Shot(phone, 'pl', Screen.calendar, palette: GardenPalette.spring),
  Shot(phone, 'pl', Screen.seeds, palette: GardenPalette.autumn),
  Shot(phone, 'pl', Screen.harvests, palette: GardenPalette.autumn),
  Shot(phone, 'pl', Screen.ornamental, palette: GardenPalette.spring),
  Shot(phone, 'pl', Screen.guide, palette: GardenPalette.spring),
  Shot(phone, 'pl', Screen.overview, palette: GardenPalette.summer, dark: true),
  Shot(phone, 'pl', Screen.calendar, palette: GardenPalette.spring, dark: true),
  Shot(phone, 'pl', Screen.guide, palette: GardenPalette.autumn, dark: true),
  Shot(phone, 'pl', Screen.plan, palette: GardenPalette.summer, dark: true),
  Shot(smallPhone, 'pl', Screen.welcome, palette: GardenPalette.spring),
  Shot(
    smallPhone,
    'pl',
    Screen.welcome,
    palette: GardenPalette.summer,
    dark: true,
    textScale: 2,
  ),
  Shot(phone, 'pl', Screen.tasks),
  Shot(phone, 'pl', Screen.calendar),
  Shot(smallPhone, 'pl', Screen.calendar, dark: true, textScale: 2),
  Shot(phone, 'pl', Screen.seeds),
  Shot(smallPhone, 'pl', Screen.seeds, dark: true, textScale: 2),
  Shot(phone, 'pl', Screen.rotation),
  Shot(phone, 'pl', Screen.rotationPreview),
  Shot(phone, 'pl', Screen.observations),
  Shot(smallPhone, 'pl', Screen.tasks, dark: true, textScale: 2),
  Shot(phone, 'pl', Screen.compare),
  Shot(phone, 'pl', Screen.ornamental),
  Shot(phone, 'en', Screen.plan, dark: true),
  Shot(phone, 'en', Screen.journal, dark: true),
  Shot(phone, 'en', Screen.guide, dark: true),
  Shot(phone, 'en', Screen.guide, guideGroup: CropGroup.fruitTree),
  for (final group in CropGroup.values)
    for (final dark in [false, true])
      Shot(phone, 'pl', Screen.guide, dark: dark, guideGroup: group),
  Shot(
    smallPhone,
    'pl',
    Screen.guide,
    textScale: 2,
    guideGroup: CropGroup.meadow,
  ),
  Shot(phone, 'en', Screen.placeSheet, dark: true),
  for (final language in ['en', 'pl'])
    for (final screen in [
      Screen.overview,
      Screen.plan,
      Screen.journal,
      Screen.placeSheet,
    ])
      Shot(phone, language, screen, textScale: 2),
  for (final screen in [Screen.plan, Screen.journal, Screen.placeSheet])
    Shot(landscape, 'en', screen),
  for (final screen in [Screen.plan, Screen.journal, Screen.harvests])
    Shot(tablet, 'pl', screen),
  for (final screen in [Screen.plan, Screen.journal, Screen.placeSheet])
    Shot(foldable, 'en', screen),
  Shot(foldableBook, 'pl', Screen.placeSheet),
  for (final screen in appScreens) Shot(smallPhone, 'pl', screen, textScale: 2),
  Shot(landscape, 'en', Screen.largeField),
];

bool screenshotAssetsLoaded = false;

Future<void> loadScreenshotAssets(CropGuide guide) async {
  if (screenshotAssetsLoaded) return;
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
  for (final path in {
    for (final crop in guide.crops) cropIconAsset(crop.id),
    cropIconAsset(null),
    for (final crop in guide.crops) cropBackdropAsset(crop.id),
    cropBackdropAsset(null),
    for (final kind in WorkKind.values) workIconAsset(kind),
  }) {
    final loader = SvgAssetLoader(path);
    await svg.cache.putIfAbsent(
      loader.cacheKey(null),
      () => loader.loadBytes(null),
    );
  }
  screenshotAssetsLoaded = true;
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

Future<void> seedLargeField(GardenRepository repository) async {
  final season = await repository.addPlot(
    'Pole za stodołą',
    2026,
    columns: 160,
    rows: 90,
    cellCm: 100,
  );
  Future<int> bed(String name, GridRect rect) =>
      repository.saveBed(seasonId: season, name: name, rect: rect);
  final wheat = await bed('Pszenica', const GridRect(0, 0, 90, 60));
  final potatoes = await bed('Ziemniaki', const GridRect(92, 0, 68, 40));
  await bed('Warzywnik', const GridRect(92, 42, 20, 12));
  await bed('Szklarnia', const GridRect(114, 42, 6, 3));
  await bed('Sad', const GridRect(0, 62, 60, 28));
  await repository.sow(
    bedId: wheat,
    cropId: 'winter_wheat',
    customName: null,
    variety: '',
    day: '2025-10-01',
  );
  await repository.sow(
    bedId: potatoes,
    cropId: 'potato',
    customName: null,
    variety: '',
    day: '2026-04-20',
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
    final guide = CropGuide.parse(await rootBundle.loadString(cropGuideAsset));
    await loadScreenshotAssets(guide);
    return guide;
  });
  final db = GardenDatabase(NativeDatabase.memory());
  final repository = GardenRepository(db);
  switch (shot.screen) {
    case Screen.largeField || Screen.largeFieldEdit:
      await seedLargeField(repository);
    case Screen.ornamental:
      final season = await repository.addPlot(
        'Rabata przy wejściu',
        2026,
        ornamental: true,
      );
      await repository.addOrnamentalPlant(
        seasonId: season,
        name: 'Pod oknem',
        cropId: 'hydrangea',
        customName: null,
        variety: 'Nikko Blue',
        day: '2026-04-04',
      );
      await repository.addOrnamentalPlant(
        seasonId: season,
        name: 'Przy furtce',
        cropId: 'forsythia',
        customName: null,
        variety: '',
        day: '2026-04-08',
      );
    case Screen.tasks:
      final season = await repository.addPlot('Za domem', 2026);
      final bed = await repository.saveBed(
        seasonId: season,
        name: 'Przy płocie',
        rect: const GridRect(0, 0, 2, 1),
      );
      await repository.saveTask(
        seasonId: season,
        bedId: bed,
        kind: WorkKind.prune,
        day: '2027-04-26',
        note: 'Przyciąć po kwitnieniu',
        reminderMinute: 600,
      );
    case Screen.calendar:
      final now = DateTime.now();
      final monday = shiftDay(now, 1 - now.weekday);
      final season = await repository.addPlot('Za domem', now.year);
      final bed = await repository.saveBed(
        seasonId: season,
        name: 'W szklarni',
        rect: const GridRect(0, 0, 2, 1),
      );
      await repository.saveTask(
        seasonId: season,
        bedId: bed,
        kind: WorkKind.water,
        day: dayKey(monday),
        note: 'Sprawdzić wilgotność podłoża',
        repeatEvery: 2,
        repeatUntil: dayKey(shiftDay(monday, 6)),
      );
    case Screen.overview:
      await seedGarden(repository);
      final snapshot = await repository.loadSnapshot();
      await repository.saveTask(
        seasonId: snapshot.selectedSeason!.id,
        bedId: snapshot.currentBeds.first.id,
        kind: WorkKind.water,
        day: '2026-09-10',
        note: 'Sprawdzić wilgotność podłoża',
      );
    case Screen.seeds:
      for (final (crop, variety, stock, year) in [
        ('carrot', 'Nantejska', SeedStock.inStock, 2026),
        ('tomato', 'Malinowy', SeedStock.low, 2025),
        ('bush_bean', 'Saxa', SeedStock.out, 2026),
      ]) {
        await repository.saveSeedLot(
          cropId: crop,
          customName: null,
          variety: variety,
          purchaseYear: year,
          stock: stock,
          note: '',
        );
      }
    case Screen.rotationPreview:
      final first = await repository.addPlot('Za domem', 2025);
      final bed = await repository.saveBed(
        seasonId: first,
        name: 'Przy płocie',
        rect: const GridRect(0, 0, 4, 3),
      );
      await repository.sow(
        bedId: bed,
        cropId: 'carrot',
        customName: null,
        variety: 'Nantejska',
        day: '2025-04-04',
      );
      await repository.startNextSeason(first);
      await repository.saveSeedLot(
        cropId: 'carrot',
        customName: null,
        variety: 'Nantejska',
        purchaseYear: 2026,
        stock: SeedStock.inStock,
        note: '',
      );
    case Screen.rotation || Screen.observations:
      final first = await repository.addPlot('Za domem', 2025);
      final firstBed = await repository.saveBed(
        seasonId: first,
        name: 'Przy płocie',
        rect: const GridRect(0, 0, 4, 3),
      );
      await repository.startNextSeason(first);
      final secondBed = (await repository.loadSnapshot()).currentBeds.single.id;
      for (final (bed, crop, variety, date, flower, note) in [
        (
          firstBed,
          'bush_bean',
          'Saxa',
          '2025-05-21',
          '2025-06-26',
          'Pierwsze białe kwiaty',
        ),
        (
          secondBed,
          'tomato',
          'Malinowy',
          '2026-05-18',
          '2026-06-12',
          'Pojawiły się pierwsze dwa kwiaty',
        ),
      ]) {
        final plant = await repository.sow(
          bedId: bed,
          cropId: crop,
          customName: null,
          variety: variety,
          day: date,
        );
        await repository.saveObservation(
          bedId: bed,
          plantingId: plant,
          day: flower,
          kind: ObservationKind.flowering,
          note: note,
        );
      }
    case Screen.compare:
      final first = await repository.addPlot('Za domem', 2025);
      final firstBed = await repository.saveBed(
        seasonId: first,
        name: 'Pod oknem',
        rect: const GridRect(0, 0, 2, 1),
      );
      await repository.startNextSeason(first);
      final secondBed = (await repository.loadSnapshot()).currentBeds.single.id;
      for (final (bed, day, harvest, kg) in [
        (firstBed, '2025-05-18', '2025-07-26', 2.4),
        (secondBed, '2026-05-12', '2026-07-20', 3.1),
      ]) {
        final plant = await repository.sow(
          bedId: bed,
          cropId: 'tomato',
          customName: null,
          variety: 'Malinowy',
          day: day,
        );
        await repository.recordHarvest(
          plantingId: plant,
          day: harvest,
          amount: kg,
          unit: HarvestUnit.kg,
          moisture: null,
          note: '',
        );
      }
    case Screen.plotForm || Screen.welcome:
      break;
    default:
      await seedGarden(repository);
  }
  await repository.setLanguage(shot.language);
  if (shot.palette case final palette?) await repository.setPalette(palette);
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
          overviewTodayProvider.overrideWithValue('2026-09-10'),
        ],
        child: const PipPlot(),
      ),
    ),
  );
  await settle(tester);
  final navigation = find.byWidgetPredicate(
    (widget) => widget is GardenDock || widget is NavigationRail,
  );
  Finder destination(Finder root) =>
      find.descendant(of: root, matching: find.byIcon(shot.screen.icon));

  var target = destination(navigation);
  if (target.evaluate().isEmpty) {
    await tester.tap(
      find.descendant(of: navigation, matching: find.byIcon(Icons.more_horiz)),
    );
    await settle(tester);
    target = destination(find.byType(Drawer));
  }
  await tester.ensureVisible(target);
  await tester.tap(target);
  await settle(tester);
  Future<void> tapControl(Finder control) async {
    if (control.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(control);
      await settle(tester);
    }
    await tester.tap(control);
    await settle(tester);
  }

  if (shot.screen == Screen.settings || shot.screen == Screen.styles) {
    await tapControl(find.byIcon(Icons.tune));
    if (shot.screen == Screen.styles) {
      await tapControl(find.byIcon(Icons.palette_outlined));
    }
  }
  if (shot.screen == Screen.seasons) {
    await tapControl(find.byIcon(Icons.location_on_outlined));
  }
  if (shot.screen == Screen.crop) {
    await tapControl(find.text(shot.language == 'pl' ? 'Marchew' : 'Carrot'));
  }
  if (shot.screen == Screen.places) {
    await tapControl(find.byIcon(Icons.format_list_bulleted));
  }
  if (shot.screen == Screen.largeFieldEdit) {
    final edit = find.byIcon(Icons.edit_outlined);
    await tester.ensureVisible(edit);
    await settle(tester);
    await tester.tap(edit);
    await settle(tester);
  }
  if (shot.screen == Screen.plotForm) {
    final create = find.widgetWithIcon(FilledButton, Icons.add);
    await tester.ensureVisible(create);
    await settle(tester);
    await tester.tap(create);
    await settle(tester);
    final fields = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(fields.at(0), 'Za domem');
    await tester.enterText(fields.at(2), '12');
    await tester.enterText(fields.at(3), '8');
    await settle(tester);
  }
  if ([
    Screen.placeSheet,
    Screen.rotation,
    Screen.rotationPreview,
    Screen.observations,
  ].contains(shot.screen)) {
    final bed = find.textContaining('Przy płocie').first;
    await tester.ensureVisible(bed);
    await settle(tester);
    await tester.tap(bed);
    await settle(tester);
    if (shot.screen != Screen.placeSheet) {
      final action = find.text(switch (shot.screen) {
        Screen.rotation => 'Historia płodozmianu',
        Screen.rotationPreview => 'Zapisz siew',
        _ => 'Obserwacje roślin',
      });
      await tester.ensureVisible(action);
      await settle(tester);
      await tester.tap(action);
      await settle(tester);
    }
  }
  if (shot.guideGroup case final group?) {
    final choice = find.byType(ChoiceChip).at(group.index + 1);
    await tester.ensureVisible(choice);
    await settle(tester);
    await tester.tap(choice);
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
