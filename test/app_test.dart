import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pip_plot/data/garden.dart';
import 'package:pip_plot/data/providers.dart';
import 'package:pip_plot/main.dart';

Future<Guide> loadGuide(WidgetTester tester) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final data = await tester.runAsync(
    () => rootBundle.loadString('assets/guide/crops.json'),
  );
  final json = jsonDecode(data!);
  return Guide(List<Entry>.from(json['crops']), json['source']);
}

void main() {
  testWidgets(
    'Fresh offline launch, create a plot, add a bed and sow from the atlas',
    (tester) async {
      final guide = await loadGuide(tester);
      final db = GardenDb(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            guideProvider.overrideWith((ref) async => guide),
          ],
          child: const PipPlot(),
        ),
      );
      await tester.pumpAndSettle();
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
      await tap('Crop guide');
      await tap('Carrot');
      await tap('Add to a place');
      await tap('Save');
      final s = await db.snapshot();
      expect(s.active(s.beds.single['id'])?['crop'], 'carrot');
      expect(s.all('jobs').single['kind'], 'sow');
      await tap('Journal');
      expect(find.textContaining('Przy płocie'), findsWidgets);
    },
  );
  testWidgets(
    'Polish settings and guide are available on first load without a plot',
    (tester) async {
      final guide = await loadGuide(tester);
      final db = GardenDb(NativeDatabase.memory());
      await db.language('pl');
      addTearDown(db.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            guideProvider.overrideWith((ref) async => guide),
          ],
          child: const PipPlot(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Załóż działkę'), findsOneWidget);
      await tester.tap(find.text('Atlas').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'winter wheat');
      await tester.pumpAndSettle();
      expect(find.text('Pszenica ozima'), findsOneWidget);
      expect(find.text('Marchew'), findsNothing);
    },
  );
}
