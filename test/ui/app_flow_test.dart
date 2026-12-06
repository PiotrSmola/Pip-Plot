// End-to-end widget flows on an in-memory database: first launch offline,
// creating a plot and a bed, sowing from the crop guide and the Polish UI.
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_repository.dart';
import 'package:pip_plot/data/providers.dart';
import 'package:pip_plot/main.dart';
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
        await tester.ensureVisible(find.text(label).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      await tap('Create a plot');
      await tester.enterText(find.byType(TextFormField).first, 'Za domem');
      await tap('Save');
      await tap('Add a place');
      await tester.enterText(find.byType(TextFormField).first, 'Przy płocie');
      await tap('Save');
      await openOverflow(tester, 'Crop guide');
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
      await tap('Journal');
      expect(find.textContaining('Przy płocie'), findsWidgets);
      await tap('Plan');
      expect(find.text('Przy płocie · Carrot'), findsOneWidget);
    },
  );

  testWidgets('Unsupported device languages fall back to English', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('ru')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await pumpApp(tester, await loadGuide(tester));
    expect(find.text('Create a plot'), findsOneWidget);
    expect(find.text('Załóż działkę'), findsNothing);
  });

  testWidgets(
    'Polish settings and guide are available on first load without a plot',
    (tester) async {
      final guide = await loadGuide(tester);
      final db = GardenDatabase(NativeDatabase.memory());
      await GardenRepository(db).setLanguage('pl');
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
      await openOverflow(tester, 'Atlas', more: 'Więcej');
      await tester.enterText(find.byType(TextField), 'winter wheat');
      await tester.pumpAndSettle();
      expect(find.text('Pszenica ozima'), findsOneWidget);
      expect(find.text('Marchew'), findsNothing);
    },
  );
  testWidgets('Appearance follows the device and saves the chosen override', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final db = await pumpApp(tester, await loadGuide(tester));
    ThemeData currentTheme() =>
        Theme.of(tester.element(find.byType(Scaffold).first));

    expect(currentTheme().brightness, Brightness.dark);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Follow device'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light').last);
    await tester.pumpAndSettle();
    expect(currentTheme().brightness, Brightness.light);
    expect(currentTheme().scaffoldBackgroundColor, const Color(0xfffaf8ef));
    expect(
      (await GardenRepository(db).loadSnapshot()).preferences.brightness,
      BrightnessMode.light,
    );
  });
}

Future<void> openOverflow(
  WidgetTester tester,
  String label, {
  String more = 'More',
}) async {
  await tester.tap(find.text(more));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ListTile, label));
  await tester.pumpAndSettle();
}
