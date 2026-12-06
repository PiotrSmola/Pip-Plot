// Home navigation remains reachable in compact, landscape and hinged layouts.
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pip_plot/app/garden_dock.dart';

import 'app_flow_test.dart' show loadGuide, openOverflow, pumpApp;

void main() {
  testWidgets('Full-width bars stay fixed during guide scrolling', (
    tester,
  ) async {
    final guide = await loadGuide(tester);
    tester.view.physicalSize = const Size(412, 700);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
    await pumpApp(tester, guide);
    final dock = find.descendant(
      of: find.byType(GardenDock),
      matching: find.byType(GardenBarSurface),
    );
    final header = find.ancestor(
      of: find.text('Pip & Plot'),
      matching: find.byType(GardenBarSurface),
    );
    final headerRect = tester.getRect(header);
    final dockRect = tester.getRect(dock);
    expect(headerRect.left, 0);
    expect(headerRect.right, 412);
    expect(headerRect.top, 0);
    expect(dockRect.left, 0);
    expect(dockRect.right, 412);
    expect(dockRect.bottom, 700);
    expect(tester.getTopLeft(find.text('Pip & Plot')).dy, greaterThan(24));
    expect(tester.getBottomLeft(find.text('Overview').last).dy, lessThan(680));
    expect(
      find.descendant(of: dock, matching: find.byType(InkWell)),
      findsNWidgets(5),
    );
    expect(
      find.descendant(of: dock, matching: find.text('Crop guide')),
      findsNothing,
    );
    await openOverflow(tester, 'Crop guide');
    final list = find.byType(ListView);
    final viewport = tester.getRect(list);
    expect(tester.widget<ListView>(list).clipBehavior, Clip.none);
    expect(viewport.top, greaterThanOrEqualTo(headerRect.bottom));
    expect(viewport.bottom, lessThanOrEqualTo(dockRect.top));
    final search = find.byType(TextField);
    expect(
      tester.getTopLeft(search).dy,
      greaterThanOrEqualTo(headerRect.bottom),
    );
    await tester.drag(list, const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(search).dy, lessThan(headerRect.bottom));
    expect(tester.getRect(header), headerRect);
    expect(tester.getRect(dock), dockRect);
    await tester.ensureVisible(search);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(search).dy,
      greaterThanOrEqualTo(headerRect.bottom),
    );
    expect(tester.takeException(), isNull);
  });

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
      final moreLabel = find.text('More');
      final colors = Theme.of(tester.element(moreLabel)).colorScheme;
      final moreSurface = find
          .ancestor(of: moreLabel, matching: find.byType(Material))
          .first;
      expect(tester.widget<Material>(moreSurface).color, colors.primary);
      expect(tester.widget<Text>(moreLabel).style?.color, colors.onPrimary);
      expect(find.byType(Drawer).hitTestable(), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Polish dock and journal labels fit at 200% text', (
    tester,
  ) async {
    final guide = await loadGuide(tester);
    final font = FontLoader('DM Sans')
      ..addFont(rootBundle.load('assets/fonts/DMSans.ttf'));
    await tester.runAsync(font.load);
    tester.view.physicalSize = const Size(360, 640);
    tester.platformDispatcher.localesTestValue = const [Locale('pl')];
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pumpApp(tester, guide);

    final overview = find.descendant(
      of: find.byType(GardenDock),
      matching: find.text('Przegląd'),
    );
    final style = tester.widget<Text>(overview).style;
    final painter = TextPainter(
      text: TextSpan(text: 'Przegląd', style: style),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.linear(2),
    )..layout();
    expect(tester.getSize(overview).width, greaterThanOrEqualTo(painter.width));
    painter.dispose();
    await tester.tap(find.text('Więcej'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Dziennik'));
    await tester.pumpAndSettle();
    final places = find.text('Wszystkie miejsca');
    expect(tester.widget<Text>(places).maxLines, 2);
    expect(tester.getSize(places).height, greaterThan(48));
    expect(tester.takeException(), isNull);
  });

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
