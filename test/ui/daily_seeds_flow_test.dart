// Covers the daily task list, seed inventory, rotation preview and calendar day strip.
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pip_plot/data/calendar_day.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_repository.dart';
import 'package:pip_plot/data/grid.dart';
import 'package:pip_plot/ui/tasks/tasks_tab.dart';

import 'app_flow_test.dart' show loadGuide, openOverflow, pumpApp;
import 'planning_history_flow_test.dart' show tapLabel;

void main() {
  testWidgets('The overview logs due work from the selected season', (
    tester,
  ) async {
    final db = await pumpApp(tester, await loadGuide(tester));
    final repo = GardenRepository(db);
    final now = DateTime.now();
    final season = await repo.addPlot('Garden', now.year);
    final bed = await repo.saveBed(
      seasonId: season,
      name: 'Bed',
      rect: const GridRect(0, 0, 3, 2),
    );
    final other = await repo.addPlot('Other plot', now.year);
    final otherBed = await repo.saveBed(
      seasonId: other,
      name: 'Other bed',
      rect: const GridRect(0, 0, 3, 2),
    );
    for (final (offset, note) in [
      (-1, 'Overdue work'),
      (0, 'Today work'),
      (1, 'Future work'),
    ]) {
      await repo.saveTask(
        seasonId: season,
        bedId: bed,
        kind: WorkKind.water,
        day: dayKey(shiftDay(now, offset)),
        note: note,
      );
    }
    await repo.saveTask(
      seasonId: other,
      bedId: otherBed,
      kind: WorkKind.water,
      day: dayKey(now),
      note: 'Other plot work',
    );
    await repo.selectSeason(season);
    await tester.pumpAndSettle();

    expect(find.text('Today in the garden'), findsOneWidget);
    expect(find.textContaining('Overdue work'), findsOneWidget);
    expect(find.textContaining('Future work'), findsNothing);
    expect(find.textContaining('Other plot work'), findsNothing);
    final card = find.ancestor(
      of: find.textContaining('Today work'),
      matching: find.byType(TaskCard),
    );
    final complete = find.descendant(
      of: card,
      matching: find.text('Record as done'),
    );
    await tester.ensureVisible(complete);
    await tester.tap(complete);
    await tester.pumpAndSettle();
    final completed = await repo.loadSnapshot();
    expect(completed.jobs.single.note, 'Today work');
    expect(
      completed.tasks
          .singleWhere((task) => task.note == 'Today work')
          .completedDay,
      dayKey(now),
    );
    expect(card, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Seeds can be added and their stock edited without a plot', (
    tester,
  ) async {
    final db = await pumpApp(tester, await loadGuide(tester));
    final repo = GardenRepository(db);
    final openMore = find.text('More');
    await tester.tap(openMore);
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Seed inventory');
    await tapLabel(tester, 'Add seed lot');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Variety (optional)'),
      'Nantes',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Purchase year'),
      '2026',
    );
    await tapLabel(tester, 'Save');
    final first = (await repo.loadSnapshot()).seedLots.single;
    expect(first.variety, 'Nantes');
    expect(first.purchaseYear, 2026);
    await tester.tap(find.widgetWithText(ListTile, 'Carrot'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<SeedStock>));
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Running low');
    await tapLabel(tester, 'Save');
    final updated = (await repo.loadSnapshot()).seedLots.single;
    expect((updated.id, updated.stock), (first.id, SeedStock.low));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Rotation preview follows the selected bed and seeds follow the crop',
    (tester) async {
      final db = await pumpApp(tester, await loadGuide(tester));
      final repo = GardenRepository(db);
      final year = DateTime.now().year;
      final first = await repo.addPlot('Garden', year - 1);
      final gate = await repo.saveBed(
        seasonId: first,
        name: 'Gate',
        rect: const GridRect(0, 0, 3, 2),
      );
      await repo.sow(
        bedId: gate,
        cropId: 'potato',
        customName: null,
        variety: '',
        day: '${year - 1}-04-05',
      );
      await repo.startNextSeason(first);
      final second = (await repo.loadSnapshot()).selectedSeason!.id;
      await repo.saveBed(
        seasonId: second,
        name: 'Window',
        rect: const GridRect(3, 0, 3, 2),
      );
      await repo.saveSeedLot(
        cropId: 'tomato',
        customName: null,
        variety: 'Roma',
        purchaseYear: year,
        stock: SeedStock.low,
        note: '',
      );
      await tester.pumpAndSettle();
      await openOverflow(tester, 'Crop guide');
      await tester.enterText(find.byType(TextField), 'Outdoor tomato');
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Outdoor tomato');
      await tapLabel(tester, 'Add to a place');
      expect(
        find.textContaining('same family grew in this bed'),
        findsOneWidget,
      );
      expect(find.textContaining('Potato · Solanaceae'), findsOneWidget);
      expect(find.text('1 of 1 lots in stock'), findsOneWidget);
      await tapLabel(tester, 'Garden · $year · Gate');
      await tapLabel(tester, 'Garden · $year · Window');
      expect(find.textContaining('same family grew in this bed'), findsNothing);
      expect(find.text('1 of 1 lots in stock'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Calendar day counts open the corresponding agenda', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final db = await pumpApp(tester, await loadGuide(tester));
    final repo = GardenRepository(db);
    final now = DateTime.now();
    final sunday = shiftDay(now, 7 - now.weekday);
    final season = await repo.addPlot('Garden', now.year);
    final bed = await repo.saveBed(
      seasonId: season,
      name: 'Bed',
      rect: const GridRect(0, 0, 3, 2),
    );
    for (final kind in [WorkKind.water, WorkKind.weed]) {
      await repo.saveTask(
        seasonId: season,
        bedId: bed,
        kind: kind,
        day: dayKey(sunday),
        note: 'Sunday work',
      );
    }
    await tester.pumpAndSettle();
    await openOverflow(tester, 'Calendar');
    final heading = find.text(DateFormat.MMMMEEEEd('en').format(sunday));
    final before = tester.getTopLeft(heading).dy;
    await tester.tap(find.bySemanticsLabel(RegExp(r' · 2 tasks$')));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(heading).dy, lessThan(before));
    expect(find.textContaining('Sunday work').hitTestable(), findsNWidgets(2));
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
