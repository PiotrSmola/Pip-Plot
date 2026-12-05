// Plot creator and editor on an in-memory database: the grid is computed
// from metres with a suggested cell, errors are shown for unusable sizes,
// Polish uses a decimal comma, and resizing refuses to cut off beds while the
// place sheet shows bed sizes in metres.
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_repository.dart';
import 'package:pip_plot/data/garden_snapshot.dart';
import 'package:pip_plot/data/grid.dart';
import 'package:pip_plot/data/providers.dart';
import 'package:pip_plot/guide/crop_guide.dart';
import 'package:pip_plot/main.dart';
import 'package:pip_plot/ui/plan/garden_map.dart';

Future<GardenDatabase> pumpGarden(
  WidgetTester tester, {
  Future<void> Function(GardenRepository repository)? seed,
}) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final guide = CropGuide.parse(
    (await tester.runAsync(
      () => rootBundle.loadString('assets/guide/crops.json'),
    ))!,
  );
  final db = GardenDatabase(NativeDatabase.memory());
  await seed?.call(GardenRepository(db));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        cropGuideProvider.overrideWith((ref) async => guide),
      ],
      child: const PipPlot(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Plan').last);
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  return db;
}

Future<void> tapText(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> typeInto(WidgetTester tester, String label, String text) async {
  final field = find.widgetWithText(TextFormField, label);
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('The plot creator turns metres into a grid and saves it', (
    tester,
  ) async {
    final db = await pumpGarden(tester);
    await tapText(tester, 'Create a plot');
    expect(find.text('24 × 24 cells of 25 cm, 6 × 6 m, 36 m²'), findsOneWidget);
    await typeInto(tester, 'Plot name', 'Pole za stodołą');
    await typeInto(tester, 'Width (m)', '12');
    await typeInto(tester, 'Length (m)', '8');
    expect(
      find.text('24 × 16 cells of 50 cm, 12 × 8 m, 96 m²'),
      findsOneWidget,
    );
    expect(find.text('50 cm · suggested'), findsOneWidget);
    await typeInto(tester, 'Width (m)', '12,5');
    expect(
      find.text('25 × 16 cells of 50 cm, 12.5 × 8 m, 100 m²'),
      findsOneWidget,
    );
    await typeInto(tester, 'Width (m)', 'abc');
    expect(find.text('Enter metres, for example 12 or 2.5'), findsOneWidget);
    expect(find.text('Enter the width and length to see the grid.'), findsOne);
    await typeInto(tester, 'Width (m)', '12.5');
    await tapText(tester, '50 cm · suggested');
    await tapText(tester, '10 cm');
    await typeInto(tester, 'Width (m)', '25');
    expect(
      find.text('At most 200 cells per side. Choose a larger cell.'),
      findsOneWidget,
    );
    await typeInto(tester, 'Width (m)', '12.5');
    await tapText(tester, '10 cm');
    await tapText(tester, '25 cm');
    expect(
      find.text('50 × 32 cells of 25 cm, 12.5 × 8 m, 100 m²'),
      findsOneWidget,
    );
    await tapText(tester, 'Save');
    final plot = (await GardenRepository(db).loadSnapshot()).selectedPlot!;
    expect(
      (plot.name, plot.gridColumns, plot.gridRows, plot.cellCm),
      ('Pole za stodołą', 50, 32, 25),
    );
  });

  testWidgets('Polish sizes use a decimal comma and large fields hectares', (
    tester,
  ) async {
    await pumpGarden(
      tester,
      seed: (repository) => repository.setLanguage('pl'),
    );
    await tapText(tester, 'Załóż działkę');
    await typeInto(tester, 'Szerokość (m)', '12.5');
    await typeInto(tester, 'Długość (m)', '8');
    expect(
      find.text('25 × 16 kratek po 50 cm, 12,5 × 8 m, 100 m²'),
      findsOneWidget,
    );
    await typeInto(tester, 'Szerokość (m)', '250');
    await typeInto(tester, 'Długość (m)', '120');
    expect(
      find.text('25 × 12 kratek po 10 m, 250 × 120 m, 3 ha'),
      findsOneWidget,
    );
  });

  testWidgets('Editing a plot refuses to cut off a bed, then resizes it', (
    tester,
  ) async {
    final db = await pumpGarden(
      tester,
      seed: (repository) async {
        final season = await repository.addPlot('Za domem', 2026);
        await repository.saveBed(
          seasonId: season,
          name: 'Przy płocie',
          rect: const GridRect(8, 0, 3, 2),
        );
      },
    );
    await tester.tap(find.textContaining('Przy płocie').first);
    await tester.pumpAndSettle();
    expect(find.text('1.5 × 1 m, 1.5 m²'), findsOneWidget);
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.location_on_outlined));
    await tester.pumpAndSettle();
    expect(find.text('6 × 6 m, 36 m²'), findsOneWidget);
    await tester.tap(find.byTooltip('Edit plot'));
    await tester.pumpAndSettle();
    await typeInto(tester, 'Width (m)', '5');
    await tapText(tester, 'Save');
    expect(
      find.text(
        'Some places in this or another season would end up outside the '
        'plot. Move them first or keep a larger size.',
      ),
      findsOneWidget,
    );
    await typeInto(tester, 'Width (m)', '5,5');
    await typeInto(tester, 'Plot name', 'Ogród');
    await tapText(tester, 'Save');
    final plot = (await GardenRepository(db).loadSnapshot()).selectedPlot!;
    expect(
      (plot.name, plot.gridColumns, plot.gridRows, plot.cellCm),
      ('Ogród', 11, 12, 50),
    );
  });

  testWidgets('A bed typed in metres rounds up and finds a free rectangle', (
    tester,
  ) async {
    final db = await pumpGarden(
      tester,
      seed: (repository) async {
        final season = await repository.addPlot('Za domem', 2026);
        await repository.saveBed(
          seasonId: season,
          name: 'Existing bed',
          rect: const GridRect(0, 0, 3, 2),
        );
      },
    );
    await tapText(tester, 'Add a place');
    await typeInto(tester, 'Place name', 'New bed');
    await typeInto(tester, 'Width (m)', '7');
    await tapText(tester, 'Save');
    expect(
      find.text('This rectangle does not fit in the free space.'),
      findsOneWidget,
    );
    await typeInto(tester, 'Width (m)', '2,1');
    await typeInto(tester, 'Length (m)', '1,2');
    expect(find.text('2.5 × 1.5 m, 3.75 m²'), findsOneWidget);
    await tapText(tester, 'Save');
    final beds = (await GardenRepository(db).loadSnapshot()).currentBeds;
    expect(
      beds.singleWhere((bed) => bed.name == 'New bed').rect,
      const GridRect(3, 0, 5, 3),
    );
  });

  testWidgets('The previous-season shortcut opens the prior saved layout', (
    tester,
  ) async {
    final db = await pumpGarden(
      tester,
      seed: (repository) async {
        final season = await repository.addPlot('Za domem', 2025);
        await repository.saveBed(
          seasonId: season,
          name: 'Old bed',
          rect: const GridRect(0, 0, 3, 2),
        );
        await repository.startNextSeason(season);
      },
    );
    await tester.tap(find.byIcon(Icons.location_on_outlined));
    await tester.pumpAndSettle();
    await tapText(tester, 'Previous season (2025)');
    final snapshot = await GardenRepository(db).loadSnapshot();
    expect(snapshot.selectedSeason?.harvestYear, 2025);
    expect(snapshot.currentBeds.single.name, 'Old bed');
  });
  testWidgets('Large-field edit controls appear before the drawing area', (
    tester,
  ) async {
    await pumpGarden(
      tester,
      seed: (repository) async {
        await repository.addPlot(
          'North field',
          2026,
          columns: 60,
          rows: 60,
          cellCm: 200,
        );
      },
    );
    await tapText(tester, 'Edit');
    final mapTop = tester.getTopLeft(find.byType(GardenMap)).dy;
    for (final locator in [
      find.byTooltip('Zoom in'),
      find.text('Add a place'),
    ]) {
      expect(tester.getBottomLeft(locator).dy, lessThan(mapTop));
      expect(locator.hitTestable(), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}
