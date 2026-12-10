// Exercises the calendar, the atlas shortcut and the history sheets in the app.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pip_plot/data/calendar_day.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_repository.dart';
import 'package:pip_plot/data/grid.dart';

import 'app_flow_test.dart' show loadGuide, openOverflow, pumpApp;
import 'planning_history_flow_test.dart' show tapLabel;

void main() {
  testWidgets('Calendar shows a task series and can skip one date', (
    tester,
  ) async {
    final db = await pumpApp(tester, await loadGuide(tester));
    final repo = GardenRepository(db);
    final now = DateTime.now();
    final monday = shiftDay(now, 1 - now.weekday);
    final season = await repo.addPlot('Kitchen garden', now.year);
    final bed = await repo.saveBed(
      seasonId: season,
      name: 'Bed',
      rect: const GridRect(0, 0, 2, 1),
    );
    await repo.saveTask(
      seasonId: season,
      bedId: bed,
      kind: WorkKind.water,
      day: dayKey(monday),
      note: 'Greenhouse',
      repeatEvery: 7,
      repeatUntil: dayKey(shiftDay(monday, 7)),
    );
    await tester.pumpAndSettle();
    await openOverflow(tester, 'Calendar');
    expect(find.text('Recurring task'), findsOneWidget);
    final menu = find.byWidgetPredicate(
      (w) => w.runtimeType.toString().startsWith('PopupMenuButton<'),
    );
    await tester.tap(menu.first);
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Skip this date');
    expect(
      (await repo.loadSnapshot()).tasks.single.day,
      dayKey(shiftDay(monday, 7)),
    );
    expect(find.text('Recurring task'), findsNothing);
    await tester.tap(find.byTooltip('Next week'));
    await tester.pumpAndSettle();
    expect(find.text('Recurring task'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A scheduled task from the atlas keeps the crop guidance', (
    tester,
  ) async {
    final db = await pumpApp(tester, await loadGuide(tester));
    final repo = GardenRepository(db);
    final season = await repo.addPlot('Kitchen garden', DateTime.now().year);
    final bed = await repo.saveBed(
      seasonId: season,
      name: 'Bed',
      rect: const GridRect(0, 0, 2, 1),
    );
    await tester.pumpAndSettle();
    await openOverflow(tester, 'Crop guide');
    await tapLabel(tester, 'Carrot');
    await tapLabel(tester, 'Plan work from atlas');
    await tapLabel(tester, 'Save');
    final task = (await repo.loadSnapshot()).tasks.single;
    expect(task.bedId, bed);
    expect(task.kind, WorkKind.sow);
    expect(task.note, startsWith('Carrot · '));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'The plan opens family history and saves an observation from its bed',
    (tester) async {
      final db = await pumpApp(tester, await loadGuide(tester));
      final repo = GardenRepository(db);
      final season = await repo.addPlot('Garden', 2025);
      final old = await repo.saveBed(
        seasonId: season,
        name: 'By the gate',
        rect: const GridRect(0, 0, 4, 3),
      );
      await repo.sow(
        bedId: old,
        cropId: 'potato',
        customName: null,
        variety: '',
        day: '2025-04-04',
      );
      await repo.startNextSeason(season);
      final bed = (await repo.loadSnapshot()).currentBeds.single;
      await repo.sow(
        bedId: bed.id,
        cropId: 'tomato',
        customName: null,
        variety: 'Roma',
        day: '2026-05-04',
      );
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Plan');
      final target = find.textContaining('By the gate').first;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Crop rotation history');
      expect(
        find.textContaining('Solanaceae · nightshade family'),
        findsNWidgets(2),
      );
      expect(find.text('2025'), findsOneWidget);
      await tester.tapAt(const Offset(20, 12));
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Plant observations');
      await tapLabel(tester, 'Add observation');
      final note = find.widgetWithText(TextFormField, 'Notes');
      await tester.ensureVisible(note);
      await tester.enterText(note, 'Flowers opened');
      await tapLabel(tester, 'Save');
      expect(find.textContaining('Flowers opened'), findsOneWidget);
      expect((await repo.loadSnapshot()).observations.single.bedId, bed.id);
      expect(tester.takeException(), isNull);
    },
  );
}
