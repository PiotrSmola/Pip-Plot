// Plan editor gestures: taps open beds in both modes, while drawing, moving
// and resizing happen only in edit mode.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_snapshot.dart';
import 'package:pip_plot/main.dart';
import 'package:pip_plot/ui/plan/garden_map.dart';

GardenSnapshot oneBedSnapshot() => GardenSnapshot(
  plots: [
    const Plot(
      id: 1,
      name: 'Za domem',
      gridColumns: 12,
      gridRows: 12,
      cellCm: 50,
    ),
  ],
  seasons: [const Season(id: 1, plotId: 1, harvestYear: 2026)],
  places: [const Place(id: 1, plotId: 1)],
  beds: [
    const Bed(
      id: 1,
      seasonId: 1,
      placeId: 1,
      name: 'Herbs',
      x: 1,
      y: 1,
      width: 3,
      height: 2,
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
    await tester.tapAt(const Offset(125, 85));
    expect(taps, [1]);
  });
}
