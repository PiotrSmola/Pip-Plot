// Home navigation remains reachable in compact, landscape and hinged layouts.
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pip_plot/app/garden_dock.dart';

import 'app_flow_test.dart' show loadGuide, pumpApp;

void main() {
  testWidgets(
    'A narrow screen at 200% keeps Plan and reveals the guide in More',
    (tester) async {
      final guide = await loadGuide(tester);
      tester.view.physicalSize = const Size(360, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, guide);

      expect(find.text('Plan'), findsOneWidget);
      expect(find.text('Crop guide'), findsNothing);
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Crop guide'));
      await tester.pumpAndSettle();
      expect(find.text('Crop guide'), findsOneWidget);
      expect(find.byType(Drawer).hitTestable(), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('A short landscape screen places destinations in a rail', (
    tester,
  ) async {
    final guide = await loadGuide(tester);
    tester.view.physicalSize = const Size(915, 412);
    await pumpApp(tester, guide);

    final rail = find.byType(NavigationRail);
    expect(rail, findsOneWidget);
    expect(find.byType(GardenDock), findsNothing);
    await tester.tap(
      find.descendant(
        of: rail,
        matching: find.byIcon(Icons.grid_view_outlined),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Garden plan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('The dock and content stay to one side of a foldable hinge', (
    tester,
  ) async {
    final guide = await loadGuide(tester);
    tester.view.physicalSize = const Size(680, 850);
    tester.view.displayFeatures = const [
      ui.DisplayFeature(
        bounds: Rect.fromLTWH(330, 0, 20, 850),
        type: ui.DisplayFeatureType.hinge,
        state: ui.DisplayFeatureState.postureHalfOpened,
      ),
    ];
    await pumpApp(tester, guide);
    expect(
      tester.getRect(find.byType(GardenDock)).right,
      lessThanOrEqualTo(330),
    );
    expect(
      tester.getRect(find.text('Overview').first).right,
      lessThanOrEqualTo(330),
    );
    expect(tester.takeException(), isNull);
  });
}
