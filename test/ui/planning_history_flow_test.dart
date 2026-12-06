// Exercises collection creation, task completion, photo attachment and overflow comparisons.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_device.dart';
import 'package:pip_plot/data/garden_repository.dart';
import 'package:pip_plot/data/grid.dart';
import 'package:pip_plot/ui/journal/job_photos.dart';
import 'package:pip_plot/ui/plan/garden_map.dart';

import '../data/planning_history_test.dart' show samplePhoto;
import 'app_flow_test.dart' show loadGuide, openOverflow, pumpApp;

Future<void> tapLabel(WidgetTester tester, String label) async {
  final target = find.text(label).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('A flower collection uses a list and records work with a photo', (
    tester,
  ) async {
    final guide = await loadGuide(tester);
    final db = await pumpApp(tester, guide);
    final repository = GardenRepository(db);
    final channel = tester.binding.defaultBinaryMessenger;
    channel.setMockMethodCallHandler(gardenDevice, (call) async {
      expect(call.method, 'photo');
      return samplePhoto();
    });
    addTearDown(() => channel.setMockMethodCallHandler(gardenDevice, null));

    await tapLabel(tester, 'Create a plant collection');
    await tester.enterText(find.byType(TextFormField).first, 'Patio');
    await tapLabel(tester, 'Save');
    await tapLabel(tester, 'Plants');
    expect(find.byType(GardenMap), findsNothing);
    await tapLabel(tester, 'Add a plant');
    await tester.enterText(
      find.byType(TextFormField).first,
      'Outside the window',
    );
    await tapLabel(tester, 'Save');
    await tapLabel(tester, 'Outside the window');
    await tapLabel(tester, 'Plan work here');
    await tapLabel(tester, 'Save');
    await tapLabel(tester, 'Tasks');
    expect(find.text('Outside the window'), findsOneWidget);
    await tapLabel(tester, 'Record as done');
    expect(find.text('Work recorded in the journal.'), findsOneWidget);

    await tapLabel(tester, 'Journal');
    await tapLabel(tester, 'Watering');
    final photoButton = find.text('Choose an image');
    await tester.scrollUntilVisible(
      photoButton,
      300,
      scrollable: find
          .descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tapLabel(tester, 'Choose an image');
    await tapLabel(tester, 'Save');
    expect(find.byType(JobPhotoImage), findsOneWidget);
    final saved = await repository.loadSnapshot();
    expect(saved.selectedPlot!.ornamental, isTrue);
    expect(saved.tasks.single.completedDay, isNotNull);
    final recorded = saved.jobs.singleWhere(
      (job) => job.kind == WorkKind.water,
    );
    expect(saved.photoIdsOf(recorded.id), hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Season comparison from the right drawer separates kilograms and pieces',
    (tester) async {
      final guide = await loadGuide(tester);
      final db = await pumpApp(tester, guide);
      final repository = GardenRepository(db);
      final first = await repository.addPlot('Kitchen garden', 2025);
      final bed = await repository.saveBed(
        seasonId: first,
        name: 'Bed',
        rect: const GridRect(0, 0, 1, 1),
      );
      final old = await repository.sow(
        bedId: bed,
        cropId: 'tomato',
        customName: null,
        variety: 'Roma',
        day: '2025-05-01',
      );
      await repository.recordHarvest(
        plantingId: old,
        day: '2025-07-14',
        amount: 1250,
        unit: HarvestUnit.g,
        moisture: null,
        note: '',
      );
      final second = await repository.startNextSeason(first);
      final newBed = (await repository.loadSnapshot())
          .bedsOfSeason(second)
          .single
          .id;
      final newer = await repository.sow(
        bedId: newBed,
        cropId: 'tomato',
        customName: null,
        variety: 'Roma',
        day: '2026-04-28',
      );
      await repository.recordHarvest(
        plantingId: newer,
        day: '2026-07-10',
        amount: 16,
        unit: HarvestUnit.pcs,
        moisture: null,
        note: '',
      );
      await tester.pumpAndSettle();
      await openOverflow(tester, 'Compare seasons');
      expect(find.text('1.25 kg'), findsOneWidget);
      expect(find.text('16 pieces'), findsOneWidget);
      expect(find.text('First harvest'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );
}
