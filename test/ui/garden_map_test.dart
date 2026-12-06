// Plan editor gestures: taps open beds in both modes, while drawing, moving
// and resizing happen only in edit mode; non-square and large plots keep hit
// testing exact while the view pans and zooms.
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_snapshot.dart';
import 'package:pip_plot/main.dart';
import 'package:pip_plot/ui/plan/garden_map.dart';

GardenSnapshot oneBedSnapshot({
  int columns = 12,
  int rows = 12,
  Rectangle<int> bed = const Rectangle(1, 1, 3, 2),
}) => GardenSnapshot(
  plots: [
    Plot(
      id: 1,
      name: 'Za domem',
      ornamental: false,
      gridColumns: columns,
      gridRows: rows,
      cellCm: 50,
    ),
  ],
  seasons: [const Season(id: 1, plotId: 1, harvestYear: 2026)],
  places: [const Place(id: 1, plotId: 1)],
  beds: [
    Bed(
      id: 1,
      seasonId: 1,
      placeId: 1,
      name: 'Herbs',
      x: bed.left,
      y: bed.top,
      width: bed.width,
      height: bed.height,
    ),
  ],
  plantings: const [],
  jobs: const [],
  jobTargets: const [],
  harvests: const [],
  preferences: const Preference(
    id: 1,
    seasonId: 1,
    brightness: BrightnessMode.system,
  ),
);

class MapProbe {
  final taps = <int>[];
  final draws = <Rectangle<int>>[];
  final moves = <Rectangle<int>>[];
  final controller = GardenMapController();

  Future<void> mount(
    WidgetTester tester,
    GardenSnapshot snapshot, {
    required bool editing,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 400,
              child: GardenMap(
                controller: controller,
                snapshot: snapshot,
                labelOf: (bed) => bed.name,
                editing: editing,
                onBedTap: (bed) => taps.add(bed.id),
                onDraw: draws.add,
                onMove: (_, rect) => moves.add(rect),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }
}

void main() {
  testWidgets('Drawing, moving and resizing are confined to edit mode', (
    tester,
  ) async {
    final snapshot = oneBedSnapshot();
    final moves = <Rectangle<int>>[];
    final draws = <Rectangle<int>>[];
    final taps = <int>[];
    Future<void> mount(bool edit) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox.square(
                dimension: 360,
                child: GardenMap(
                  key: ValueKey(edit),
                  snapshot: snapshot,
                  labelOf: (bed) => bed.name,
                  editing: edit,
                  onBedTap: (bed) => taps.add(bed.id),
                  onDraw: draws.add,
                  onMove: (_, rect) => moves.add(rect),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await mount(false);
    await tester.tapAt(const Offset(52, 52));
    await tester.pumpAndSettle();
    expect(taps, [1]);
    await tester.dragFrom(const Offset(52, 52), const Offset(60, 0));
    expect(moves, isEmpty);
    await mount(true);
    await tester.dragFrom(const Offset(160, 160), const Offset(60, 30));
    await tester.pumpAndSettle();
    expect(draws.single, const Rectangle(5, 5, 3, 2));
    await tester.dragFrom(const Offset(52, 52), const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(moves.single, const Rectangle(3, 1, 3, 2));
    await tester.dragFrom(const Offset(116, 86), const Offset(30, 30));
    await tester.pumpAndSettle();
    expect(moves.last, const Rectangle(1, 1, 4, 3));
    await tester.dragFrom(const Offset(10, 10), const Offset(60, 60));
    await tester.pumpAndSettle();
    expect(draws.length, 1);
  });

  testWidgets('A tap in view mode on the right edge cell hits the bed', (
    tester,
  ) async {
    final taps = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: Align(
          alignment: Alignment.topLeft,
          child: SizedBox.square(
            dimension: 360,
            child: GardenMap(
              snapshot: oneBedSnapshot(),
              labelOf: (bed) => bed.name,
              editing: false,
              onBedTap: (bed) => taps.add(bed.id),
              onDraw: (_) {},
              onMove: (_, _) {},
            ),
          ),
        ),
      ),
    );
    await tester.tapAt(const Offset(115, 85));
    await tester.tapAt(const Offset(140, 85));
    await tester.tapAt(const Offset(150, 85));
    expect(taps, [1, 1]);
  });

  testWidgets('Taps on a non-square plot hit cells, not the margin', (
    tester,
  ) async {
    final probe = MapProbe();
    await probe.mount(
      tester,
      oneBedSnapshot(columns: 20, rows: 10, bed: const Rectangle(15, 7, 3, 2)),
      editing: false,
    );
    expect(tester.getSize(find.byType(GardenMap)), const Size(400, 240));
    await tester.tapAt(const Offset(305, 165));
    await tester.tapAt(const Offset(355, 195));
    await tester.tapAt(const Offset(305, 10));
    await tester.tapAt(const Offset(395, 215));
    await tester.tapAt(const Offset(270, 165));
    expect(probe.taps, [1, 1]);
    await tester.tapAt(const Offset(285, 165));
    expect(probe.taps, [1, 1, 1]);
  });

  testWidgets('A large field zooms in view mode without moving beds', (
    tester,
  ) async {
    final probe = MapProbe();
    await probe.mount(
      tester,
      oneBedSnapshot(
        columns: 200,
        rows: 100,
        bed: const Rectangle(100, 50, 2, 2),
      ),
      editing: false,
    );
    for (var i = 0; i < 5; i++) {
      probe.controller.zoomIn();
    }
    await tester.pump();
    await tester.tapAt(const Offset(215, 135));
    expect(probe.taps, [1]);
    await tester.dragFrom(const Offset(215, 135), const Offset(-60, 0));
    await tester.pump();
    expect(probe.moves, isEmpty);
    await tester.tapAt(const Offset(155, 135));
    expect(probe.taps, [1, 1]);
    probe.controller.fit();
    await tester.pump();
    await tester.tapAt(const Offset(201, 121));
    expect(probe.taps, [1, 1, 1]);
  });

  testWidgets('Editing a large field keeps 48 dp handles and two fingers pan', (
    tester,
  ) async {
    final probe = MapProbe();
    await probe.mount(
      tester,
      oneBedSnapshot(
        columns: 200,
        rows: 100,
        bed: const Rectangle(100, 50, 2, 2),
      ),
      editing: true,
    );
    final tile = find
        .ancestor(of: find.text('Herbs'), matching: find.byType(DecoratedBox))
        .first;
    expect(
      tester.getSize(tile).width,
      greaterThanOrEqualTo(2 * minEditCellSize - 3),
    );
    await tester.tapAt(const Offset(50, 50));
    expect(probe.taps, [1]);
    await tester.dragFrom(const Offset(50, 50), const Offset(56, 0));
    await tester.pump();
    expect(probe.moves.single, const Rectangle(102, 50, 2, 2));
    await tester.dragFrom(const Offset(150, 150), const Offset(56, 28));
    await tester.pump();
    expect(probe.draws.single, const Rectangle(104, 54, 3, 2));
    await tester.dragFrom(const Offset(105, 105), const Offset(56, 28));
    await tester.pump();
    expect(probe.moves.last, const Rectangle(100, 50, 5, 4));
    await tester.tapAt(const Offset(100, 56));
    expect(probe.taps, [1, 1]);
    final first = await tester.startGesture(const Offset(200, 300));
    final second = await tester.startGesture(
      const Offset(260, 300),
      pointer: 2,
    );
    for (var i = 0; i < 10; i++) {
      await first.moveBy(const Offset(10, 0));
      await second.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    await first.up();
    await second.up();
    await tester.pump();
    expect(probe.draws, hasLength(1));
    expect(probe.moves, hasLength(2));
    await tester.tapAt(const Offset(50, 50));
    expect(probe.taps, [1, 1]);
    await tester.tapAt(const Offset(150, 50));
    expect(probe.taps, [1, 1, 1]);
  });

  testWidgets('A bed filling the view moves only from its label or a hold', (
    tester,
  ) async {
    final probe = MapProbe();
    await probe.mount(
      tester,
      oneBedSnapshot(
        columns: 200,
        rows: 100,
        bed: const Rectangle(100, 50, 20, 20),
      ),
      editing: true,
    );
    await tester.dragFrom(const Offset(120, 100), const Offset(56, 0));
    await tester.pump();
    expect(probe.moves, isEmpty);
    expect(probe.draws, isEmpty);
    final hold = await tester.startGesture(const Offset(120, 100));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    for (var i = 0; i < 4; i++) {
      await hold.moveBy(const Offset(14, 0));
      await tester.pump();
    }
    await hold.up();
    await tester.pump();
    expect(probe.moves.single, const Rectangle(102, 50, 20, 20));
    await tester.dragFrom(const Offset(242, 308), const Offset(28, 0));
    await tester.pump();
    expect(probe.moves.last, const Rectangle(101, 50, 20, 20));
  });

  testWidgets('Beds outside the view keep their TalkBack button', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final probe = MapProbe();
    await probe.mount(
      tester,
      oneBedSnapshot(
        columns: 200,
        rows: 100,
        bed: const Rectangle(189, 90, 3, 2),
      ),
      editing: false,
    );
    final herbs = find.semantics.byLabel('Herbs');
    final button = isSemantics(
      label: 'Herbs',
      isButton: true,
      hasTapAction: true,
      isHidden: false,
    );
    expect(herbs.evaluate().single, button);
    for (var i = 0; i < 5; i++) {
      probe.controller.zoomIn();
    }
    await tester.pump();
    expect(find.text('Herbs'), findsNothing);
    expect(herbs.evaluate().single, button);
    tester.semantics.tap(herbs);
    expect(probe.taps, [1]);
    for (final action in [
      SemanticsAction.scrollLeft,
      SemanticsAction.scrollUp,
    ]) {
      final pan = find.semantics.byAction(action);
      while (pan.evaluate().isNotEmpty) {
        tester.semantics.performAction(pan, action);
        await tester.pump();
      }
    }
    expect(find.text('Herbs'), findsOneWidget);
    semantics.dispose();
  });
}
