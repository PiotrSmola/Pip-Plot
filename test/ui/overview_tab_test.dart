// Widget tests of the overview tab on an in-memory database: it is the
// default tab, shows harvest windows without claiming certainty, custom crops,
// sowing ages with quick actions, recent work, Polish texts, TalkBack labels
// and the first steps of an empty garden.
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

Future<void> seed(GardenRepository repository, {String? language}) async {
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
  if (language != null) await repository.setLanguage(language);
}

Future<GardenDatabase> pumpOverview(
  WidgetTester tester, {
  bool seeded = true,
  String? language,
}) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = GardenDatabase(NativeDatabase.memory());
  final repository = GardenRepository(db);
  await tester.runAsync(() async {
    if (seeded) {
      await seed(repository, language: language);
    } else if (language != null) {
      await repository.setLanguage(language);
    }
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        cropGuideProvider.overrideWith((ref) async => guide),
        overviewTodayProvider.overrideWithValue('2026-09-10'),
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

  testWidgets('Overview is the default tab and summarises the season', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpOverview(tester);
    expect(find.text('Overview'), findsWidgets);
    expect(find.text('Today, Thu, Sep 10'), findsOneWidget);
    expect(find.text('Ready to harvest?'), findsOneWidget);
    expect(find.text('Carrot · Nantejska'), findsOneWidget);
    expect(find.text('May be ready'), findsWidgets);
    expect(
      find.textContaining('Harvest window open according to the guide'),
      findsWidgets,
    );
    expect(find.textContaining('151 days since sowing'), findsWidgets);
    expect(find.text('1 harvest recorded'), findsOneWidget);
    expect(find.text('Topinambur'), findsWidgets);
    expect(
      find.text('Custom crop: only the days since sowing are shown.'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Growing: 2'), findsOneWidget);
    expect(find.bySemanticsLabel('May be ready: 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Free places: 1'), findsOneWidget);
    expect(find.text('Since the last sowing'), findsOneWidget);
    expect(find.text('Nothing sown here yet'), findsOneWidget);
    await tester.ensureVisible(find.text('Po upale'));
    expect(find.text('Recent work'), findsOneWidget);
    expect(find.text('This month in the guide'), findsOneWidget);
    expect(find.text('Crop notes'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('Quick actions open the harvest and work forms', (tester) async {
    await pumpOverview(tester);
    await tapVisible(
      tester,
      find.bySemanticsLabel('Record harvest: Carrot, Przy płocie'),
    );
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Quantity'),
      ),
      findsOneWidget,
    );
    await closeSheet(tester);
    expect(find.byType(BottomSheet), findsNothing);
    await tapVisible(tester, find.bySemanticsLabel('Add work: Narożnik'));
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Type of work'),
      ),
      findsOneWidget,
    );
    await closeSheet(tester);
    await tapVisible(tester, find.bySemanticsLabel('Record sowing: Wolne'));
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Crop'),
      ),
      findsOneWidget,
    );
    await closeSheet(tester);
  });

  testWidgets('The plan stays one tap away', (tester) async {
    await pumpOverview(tester);
    await tester.tap(find.text('Plan').last);
    await settle(tester);
    expect(find.text('Garden plan'), findsOneWidget);
    expect(find.text('Ready to harvest?'), findsNothing);
  });

  testWidgets('Polish overview', (tester) async {
    await pumpOverview(tester, language: 'pl');
    expect(find.text('Przegląd'), findsWidgets);
    expect(find.text('Czy już zbierać?'), findsOneWidget);
    expect(find.text('Marchew · Nantejska'), findsOneWidget);
    expect(find.text('Może być gotowe'), findsWidgets);
    expect(find.textContaining('151 dni od siewu'), findsWidgets);
    expect(find.text('Od ostatniego siewu'), findsOneWidget);
  });

  testWidgets('An empty garden leads to the first plot and place', (
    tester,
  ) async {
    await pumpOverview(tester, seeded: false);
    expect(find.text('Your garden starts here'), findsOneWidget);
    expect(find.text('Ready to harvest?'), findsNothing);
    await tapVisible(tester, find.text('Create a plot'));
    await tester.enterText(find.byType(TextFormField).first, 'Za domem');
    await tapVisible(tester, find.text('Save'));
    expect(
      find.text(
        'Add a place on the plan, then your season summary appears here.',
      ),
      findsOneWidget,
    );
    await tapVisible(tester, find.text('Add a place'));
    await tester.enterText(find.byType(TextFormField).first, 'Przy płocie');
    await tapVisible(tester, find.text('Save'));
    expect(
      find.text(
        'Nothing is growing yet. Record your first sowing to follow it here.',
      ),
      findsOneWidget,
    );
    expect(find.text('Nothing sown here yet'), findsOneWidget);
  });
}
