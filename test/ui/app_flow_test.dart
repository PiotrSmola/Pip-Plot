// End-to-end widget flows on an in-memory database: first launch offline
// with the palette picker, creating a plot and a bed, sowing from the crop
// guide and the Polish UI.
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_repository.dart';
import 'package:pip_plot/data/providers.dart';
import 'package:pip_plot/main.dart';
import 'package:pip_plot/ui/common/garden_bars.dart';
import 'package:pip_plot/guide/crop_guide.dart';

Future<CropGuide> loadGuide(WidgetTester tester) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final data = await tester.runAsync(
    () => rootBundle.loadString('assets/guide/crops.json'),
  );
  return CropGuide.parse(data!);
}

Future<void> goTo(WidgetTester tester, String label) async {
  final inDock = find.descendant(
    of: find.byType(GardenDock),
    matching: find.text(label),
  );
  if (inDock.evaluate().isEmpty) {
    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(Drawer), matching: find.text(label)),
    );
  } else {
    await tester.tap(inDock);
  }
  await tester.pumpAndSettle();
}

Future<GardenDatabase> pumpApp(WidgetTester tester, CropGuide guide) async {
  final db = GardenDatabase(NativeDatabase.memory());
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
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  return db;
}

void main() {
  testWidgets(
    'Fresh offline launch, create a plot, add a bed and sow from the atlas',
    (tester) async {
      final guide = await loadGuide(tester);
      final db = await pumpApp(tester, guide);
      Future<void> tap(String label) async {
        Scrollable.ensureVisible(
          tester.element(find.text(label).last),
          alignment: .5,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      expect(find.text('Welcome to Pip & Plot'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Start planning'), 300);
      await tap('Start planning');
      expect(
        (await GardenRepository(db).loadSnapshot()).preferences.palette,
        GardenPalette.summer,
      );
      await tap('Create a plot');
      await tester.enterText(find.byType(TextFormField).first, 'Za domem');
      await tap('Save');
      await tap('Add a place');
      await tester.enterText(find.byType(TextFormField).first, 'Przy płocie');
      await tap('Save');
      await goTo(tester, 'Crop guide');
      await tester.scrollUntilVisible(
        find.text('Carrot'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tap('Carrot');
      await tester.scrollUntilVisible(
        find.text('Add to a place'),
        400,
        scrollable: find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tap('Add to a place');
      await tap('Save');
      final snapshot = await GardenRepository(db).loadSnapshot();
      expect(
        snapshot.activePlanting(snapshot.currentBeds.single.id)?.cropId,
        'carrot',
      );
      expect(snapshot.jobs.single.kind, WorkKind.sow);
      await goTo(tester, 'Journal');
      expect(find.textContaining('Przy płocie'), findsWidgets);
      await goTo(tester, 'Plan');
      expect(find.text('Przy płocie · Carrot'), findsOneWidget);
    },
  );

  testWidgets(
    'Polish settings and guide are available on first load without a plot',
    (tester) async {
      final guide = await loadGuide(tester);
      final db = GardenDatabase(NativeDatabase.memory());
      await GardenRepository(db).setLanguage('pl');
      await GardenRepository(db).setPalette(GardenPalette.autumn);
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
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await db.close();
      });
      expect(find.text('Załóż działkę'), findsOneWidget);
      await goTo(tester, 'Atlas');
      await tester.enterText(find.byType(TextField), 'winter wheat');
      await tester.pumpAndSettle();
      expect(find.text('Pszenica ozima'), findsOneWidget);
      expect(find.text('Marchew'), findsNothing);
    },
  );
}
