import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pip_plot/data/garden.dart';
import 'package:pip_plot/data/providers.dart';
import 'package:pip_plot/l10n/strings.dart';
import 'package:pip_plot/screens/plan.dart';

void main() {
  testWidgets('Drawing, moving and resizing are confined to edit mode', (
    tester,
  ) async {
    final s = GardenState({
      'preferences': [
        {'id': 1, 'season': 1},
      ],
      'seasons': [
        {'id': 1, 'plot': 1, 'year': 2026},
      ],
      'beds': [
        {
          'id': 1,
          'season': 1,
          'place': 1,
          'name': 'Herbs',
          'x': 1,
          'y': 1,
          'w': 3,
          'h': 2,
        },
      ],
      'plants': [],
    });
    final moves = <Rectangle<int>>[],
        draws = <Rectangle<int>>[],
        taps = <int>[];
    Future<void> mount(bool edit) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: Strings.localizationsDelegates,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox.square(
                dimension: 360,
                child: GardenMap(
                  key: ValueKey(edit),
                  state: s,
                  guide: const Guide([], {}),
                  editing: edit,
                  onBed: (b) => taps.add(b['id']),
                  onDraw: draws.add,
                  onMove: (_, r) => moves.add(r),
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
}
