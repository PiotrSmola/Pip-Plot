// Widget tests of the overview tab on an in-memory database: it is the
// default tab with a season summary and short lists, details and sources
// open on tap, lists collapse to three rows, the day follows resume and
// midnight, sowing chips open the crop card and send winter wheat to its
// harvest season, 200% text on a small phone fits with TalkBack labels,
// Polish texts and the first steps of an empty garden.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_repository.dart';
import 'package:pip_plot/data/grid.dart';
import 'package:pip_plot/data/providers.dart';
import 'package:pip_plot/guide/crop_guide.dart';
import 'package:pip_plot/main.dart';
import 'package:pip_plot/ui/overview/overview_tab.dart';

late CropGuide guide;

Future<void> seed(
  GardenRepository repository, {
  String? language,
  int extraJobs = 0,
}) async {
  final season = await repository.addPlot('Za domem', 2026);
  final fence = await repository.saveBed(
    seasonId: season,
    name: 'Przy płocie',
    rect: const GridRect(0, 0, 3, 2),
  );
  final corner = await repository.saveBed(
    seasonId: season,
    name: 'Narożnik',
    rect: const GridRect(4, 0, 3, 2),
  );
  await repository.saveBed(
    seasonId: season,
    name: 'Wolne',
    rect: const GridRect(0, 4, 3, 2),
  );
  final carrot = await repository.sow(
    bedId: fence,
    cropId: 'carrot',
    customName: null,
    variety: 'Nantejska',
    day: '2026-04-12',
  );
  await repository.sow(
    bedId: corner,
    cropId: null,
    customName: 'Topinambur',
    variety: '',
    day: '2026-08-31',
  );
  await repository.recordHarvest(
    plantingId: carrot,
    day: '2026-08-20',
    amount: 1.5,
    unit: HarvestUnit.kg,
    moisture: null,
    note: '',
  );
  await repository.saveJob(
    seasonId: season,
    kind: WorkKind.water,
    day: '2026-09-05',
    note: 'Po upale',
    bedIds: [fence, corner],
  );
  for (var day = 1; day <= extraJobs; day++) {
    await repository.saveJob(
      seasonId: season,
      kind: WorkKind.weed,
      day: '2026-07-${day.toString().padLeft(2, '0')}',
      note: '',
      bedIds: [fence],
    );
  }
  if (language != null) await repository.setLanguage(language);
}

Future<GardenDatabase> pumpOverview(
  WidgetTester tester, {
  bool seeded = true,
  String? language,
  int extraJobs = 0,
  String Function()? today,
  Size size = const Size(412, 915),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = GardenDatabase(NativeDatabase.memory());
  final repository = GardenRepository(db);
  await tester.runAsync(() async {
    if (seeded) {
      await seed(repository, language: language, extraJobs: extraJobs);
    } else if (language != null) {
      await repository.setLanguage(language);
    }
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        cropGuideProvider.overrideWith((ref) async => guide),
        overviewTodayProvider.overrideWith(
          (ref) => today == null ? '2026-09-10' : today(),
        ),
      ],
      child: const PipPlot(),
    ),
  );
  await settle(tester);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  return db;
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await settle(tester);
  await tester.tap(finder);
  await settle(tester);
}

Future<void> closeSheet(WidgetTester tester) async {
  await tester.tapAt(const Offset(200, 20));
  await settle(tester);
}

void main() {
  setUpAll(() {
    guide = CropGuide.parse(File('assets/guide/crops.json').readAsStringSync());
  });

  Finder inSheet(Finder finder) =>
      find.descendant(of: find.byType(BottomSheet), matching: finder);

  testWidgets('Overview is the default tab with a summary and short lists', (
    tester,
  ) async {
    await pumpOverview(tester);
    expect(find.text('Overview'), findsWidgets);
    expect(find.text('Today, Thu, Sep 10'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        '2 crops growing · 1 may be ready to harvest · 1 free place · '
        'last work: watering, 5 days ago',
      ),
      findsOneWidget,
    );
    expect(find.text('Crops'), findsOneWidget);
    expect(find.text('May be ready'), findsOneWidget);
    expect(find.text('Open spots'), findsOneWidget);
    expect(find.text('May be ready to harvest'), findsOneWidget);
    expect(find.text('Carrot · Przy płocie'), findsOneWidget);
    expect(find.text('151 days since sowing'), findsOneWidget);
    expect(find.text('Growing'), findsOneWidget);
    expect(find.text('Topinambur · Narożnik'), findsOneWidget);
    expect(find.text('10 days since sowing'), findsOneWidget);
    expect(find.text('Free places'), findsOneWidget);
    expect(find.text('Wolne'), findsOneWidget);
    expect(find.text('not sown yet'), findsOneWidget);
    await tester.ensureVisible(find.text('Watering · 5 days ago'));
    expect(find.text('Sowing · Mon, Aug 31'), findsOneWidget);
    expect(find.textContaining('Show all'), findsNothing);
    await tester.ensureVisible(
      find.text('Winter wheat: sowing September–October'),
    );
    expect(find.text('Crop notes'), findsOneWidget);
    expect(find.textContaining('Carrot: tips'), findsOneWidget);
    expect(find.textContaining('according to the guide'), findsNothing);
    expect(find.textContaining('Source:'), findsNothing);
  });

  testWidgets('A planting opens its window, sources and quick actions', (
    tester,
  ) async {
    await pumpOverview(tester);
    await tapVisible(tester, find.text('Carrot · Przy płocie'));
    expect(
      inSheet(find.text('Harvest window open according to the guide:')),
      findsOneWidget,
    );
    expect(inSheet(find.text('May be ready to harvest')), findsOneWidget);
    expect(
      inSheet(find.textContaining('Source: Metodyka Integrowanej')),
      findsOneWidget,
    );
    expect(inSheet(find.text('1 harvest recorded')), findsOneWidget);
    await tapVisible(tester, inSheet(find.text('Record harvest')));
    expect(inSheet(find.text('Quantity')), findsOneWidget);
    await closeSheet(tester);
    await tapVisible(tester, find.text('Topinambur · Narożnik'));
    expect(inSheet(find.text('Custom crop, no guide data.')), findsOneWidget);
    await tapVisible(tester, inSheet(find.text('Add work')));
    expect(inSheet(find.text('Type of work')), findsOneWidget);
    await closeSheet(tester);
    await tapVisible(tester, find.text('Wolne'));
    expect(inSheet(find.text('Crop')), findsOneWidget);
    await closeSheet(tester);
  });

  testWidgets('Long lists show three rows until expanded', (tester) async {
    await pumpOverview(tester, extraJobs: 3);
    await tester.ensureVisible(find.text('Show all (6)'));
    expect(find.textContaining('Weeding ·'), findsOneWidget);
    await tapVisible(tester, find.text('Show all (6)'));
    expect(find.textContaining('Weeding ·'), findsNWidgets(3));
    expect(find.text('Show less'), findsOneWidget);
  });

  testWidgets('A sowing chip opens the crop card', (tester) async {
    await pumpOverview(tester);
    await tapVisible(
      tester,
      find.text('Winter wheat: sowing September–October'),
    );
    expect(inSheet(find.textContaining('Triticum aestivum')), findsOneWidget);
    await closeSheet(tester);
  });

  testWidgets('Today follows the clock on resume and at midnight', (
    tester,
  ) async {
    var day = '2026-09-10';
    await pumpOverview(tester, today: () => day);
    expect(find.text('Today, Thu, Sep 10'), findsOneWidget);
    day = '2026-11-05';
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(find.text('Today, Thu, Nov 5'), findsOneWidget);
    expect(
      find.textContaining('guide window has passed (Aug–Oct)'),
      findsOneWidget,
    );
    day = '2027-01-10';
    await tester.pump(const Duration(days: 1, seconds: 2));
    await settle(tester);
    expect(find.text('Today, Sun, Jan 10'), findsOneWidget);
    expect(
      find.textContaining('guide window has passed (Aug–Oct 2026)'),
      findsOneWidget,
    );
  });

  testWidgets('Winter wheat from a sowing chip goes to its harvest season', (
    tester,
  ) async {
    final db = await pumpOverview(tester);
    Future<void> sowWheat() async {
      await tapVisible(
        tester,
        find.text('Winter wheat: sowing September–October'),
      );
      await tester.scrollUntilVisible(
        inSheet(find.text('Add to a place')),
        400,
        scrollable: inSheet(find.byType(Scrollable)).first,
      );
      await tapVisible(tester, inSheet(find.text('Add to a place')));
    }

    await sowWheat();
    expect(
      inSheet(
        find.text(
          'Sown now, this crop is harvested in 2027, so it belongs to the '
          '2027 season.',
        ),
      ),
      findsOneWidget,
    );
    expect(inSheet(find.text('Sow in the 2026 season')), findsOneWidget);
    await tapVisible(tester, inSheet(find.text('Copy layout to next season')));
    expect(inSheet(find.text('Za domem · 2027 · Przy płocie')), findsOneWidget);
    await tapVisible(tester, inSheet(find.text('Save')));
    await sowWheat();
    expect(inSheet(find.text('Za domem · 2027 · Narożnik')), findsOneWidget);
    await tapVisible(tester, inSheet(find.text('Save')));
    final snapshot = await tester.runAsync(
      () => GardenRepository(db).loadSnapshot(),
    );
    final wheat = snapshot!.plantings.where((p) => p.cropId == 'winter_wheat');
    expect(wheat.map((p) => p.startDay), ['2026-09-10', '2026-09-10']);
    expect(
      wheat.map((p) => snapshot.season(snapshot.bed(p.bedId)!.seasonId)!),
      everyElement(
        isA<Season>().having((s) => s.harvestYear, 'harvestYear', 2027),
      ),
    );
  });

  testWidgets('Large text on a small phone fits and keeps TalkBack labels', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final semantics = tester.ensureSemantics();
    await pumpOverview(tester, size: const Size(360, 640));
    expect(tester.takeException(), isNull);
    final row = find.text('Carrot · Przy płocie');
    await tester.ensureVisible(row);
    await settle(tester);
    expect(
      tester.getSemantics(row),
      isSemantics(
        label: 'Carrot · Przy płocie\n151 days since sowing',
        isButton: true,
        hasTapAction: true,
      ),
    );
    final chip = find.text('Winter wheat: sowing September–October');
    await tester.ensureVisible(chip);
    await settle(tester);
    expect(
      tester.getSemantics(chip),
      isSemantics(
        label: 'Winter wheat: sowing September–October',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('The plan stays one tap away', (tester) async {
    await pumpOverview(tester);
    await tester.tap(find.text('Plan').last);
    await settle(tester);
    expect(find.text('Garden plan'), findsOneWidget);
    expect(find.text('May be ready to harvest'), findsNothing);
  });

  testWidgets('Polish overview', (tester) async {
    await pumpOverview(tester, language: 'pl');
    expect(find.text('Przegląd'), findsWidgets);
    expect(
      find.bySemanticsLabel(
        '2 uprawy rosną · 1 może być do zbioru · 1 wolne miejsce · '
        'ostatnia praca: podlewanie, 5 dni temu',
      ),
      findsOneWidget,
    );
    expect(find.text('Marchew · Przy płocie'), findsOneWidget);
    expect(find.text('151 dni od siewu'), findsOneWidget);
    expect(find.text('jeszcze bez siewu'), findsOneWidget);
    await tester.ensureVisible(
      find.text('Pszenica ozima: siew wrzesień–październik'),
    );
  });

  testWidgets('Polish harvest windows use the genitive month and the year', (
    tester,
  ) async {
    final db = await pumpOverview(
      tester,
      language: 'pl',
      today: () => '2026-11-05',
    );
    await tester.runAsync(() async {
      final repository = GardenRepository(db);
      final snapshot = await repository.loadSnapshot();
      await repository.sow(
        bedId: snapshot.currentBeds.firstWhere((b) => b.name == 'Wolne').id,
        cropId: 'carrot',
        customName: null,
        variety: '',
        day: '2026-11-02',
      );
    });
    await settle(tester);
    expect(
      find.text('3 dni od siewu · okno zbioru wg przewodnika od czerwca 2027'),
      findsOneWidget,
    );
    expect(
      find.textContaining('okno zbioru wg przewodnika minęło (sie–paź)'),
      findsOneWidget,
    );
  });

  testWidgets('An empty garden leads to the first plot and place', (
    tester,
  ) async {
    await pumpOverview(tester, seeded: false);
    expect(find.text('Your garden starts here'), findsOneWidget);
    await tapVisible(tester, find.text('Create a plot'));
    await tester.enterText(find.byType(TextFormField).first, 'Za domem');
    await tapVisible(tester, find.text('Save'));
    expect(find.text('No places yet.'), findsOneWidget);
    await tapVisible(tester, find.text('Add a place'));
    await tester.enterText(find.byType(TextFormField).first, 'Przy płocie');
    await tapVisible(tester, find.text('Save'));
    expect(find.text('Nothing sown this season.'), findsOneWidget);
    expect(find.text('not sown yet'), findsOneWidget);
  });
}
