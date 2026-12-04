// Domain rules of the garden repository: succession on one bed, harvest-year
// seasons with autumn sowing, layout copies between seasons, multi-bed jobs
// and separate mass and count totals.
import 'package:async/async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_exception.dart';
import 'package:pip_plot/data/garden_snapshot.dart';
import 'package:pip_plot/data/grid.dart';
import 'package:pip_plot/data/harvest_totals.dart';

import 'garden_test_setup.dart';

Matcher throwsProblem(GardenProblem problem) => throwsA(
  isA<GardenException>().having((e) => e.problem, 'problem', problem),
);

void main() {
  late GardenFixture garden;
  setUp(() async => garden = await GardenFixture.create());
  tearDown(() => garden.db.close());

  test('A partial harvest keeps a bed occupied, then succession preserves both crops', () async {
    final radish = await garden.sow(garden.fenceBed, 'radish', '2026-03-20');
    await garden.harvest(radish, '2026-04-20', 200, HarvestUnit.g);
    var snapshot = await garden.repository.loadSnapshot();
    expect(snapshot.activePlanting(garden.fenceBed)?.id, radish);
    await expectLater(
      garden.sow(garden.fenceBed, 'bush_bean', '2026-05-01'),
      throwsProblem(GardenProblem.placeOccupied),
    );
    await expectLater(
      garden.repository.finishPlanting(radish, '2026-04-01'),
      throwsProblem(GardenProblem.invalidDate),
    );
    await garden.repository.finishPlanting(radish, '2026-05-01');
    await garden.sow(garden.fenceBed, 'bush_bean', '2026-05-01');
    snapshot = await garden.repository.loadSnapshot();
    expect(snapshot.plantingsOfBed(garden.fenceBed).map((p) => p.cropId), [
      'radish',
      'bush_bean',
    ]);
    expect(snapshot.activePlanting(garden.fenceBed)?.cropId, 'bush_bean');
    expect(snapshot.jobs.where((j) => j.kind == WorkKind.sow), hasLength(2));
  });

  test('Harvest year includes autumn sowing, copying isolates layout and retires a place', () async {
    final wheat = await garden.sow(
      garden.fieldBed,
      'winter_wheat',
      '2025-10-01',
    );
    await garden.harvest(
      wheat,
      '2026-07-12',
      20,
      HarvestUnit.kg,
      moisture: 13.5,
    );
    final next = await garden.repository.startNextSeason(garden.season);
    var snapshot = await garden.repository.loadSnapshot();
    expect(snapshot.selectedSeason?.harvestYear, 2027);
    final copiedField = snapshot.currentBeds.firstWhere(
      (bed) => bed.name == 'Pole',
    );
    final copiedFence = snapshot.currentBeds.firstWhere(
      (bed) => bed.name == 'Przy płocie',
    );
    expect(copiedField.placeId, snapshot.bed(garden.fieldBed)!.placeId);
    expect(snapshot.activePlanting(copiedField.id), isNull);
    await garden.repository.saveBed(
      seasonId: next,
      name: 'North',
      rect: const GridRect(5, 5, 2, 2),
      bedId: copiedField.id,
    );
    await garden.repository.removeBed(copiedFence.id);
    await garden.repository.selectSeason(garden.season);
    snapshot = await garden.repository.loadSnapshot();
    expect(snapshot.currentBeds.map((bed) => bed.name), [
      'Przy płocie',
      'Pole',
    ]);
    expect(snapshot.bedsOfSeason(next).single.name, 'North');
    expect(snapshot.harvests.single.moisture, 13.5);
    expect(snapshot.plantings.single.startDay, '2025-10-01');
    expect(
      snapshot.placeHistory(snapshot.bed(garden.fieldBed)!.placeId).single.id,
      wheat,
    );
  });

  test('A bed with history cannot be removed', () async {
    await garden.sow(garden.fenceBed, 'carrot', '2026-04-01');
    await expectLater(
      garden.repository.removeBed(garden.fenceBed),
      throwsProblem(GardenProblem.hasHistory),
    );
    await garden.repository.saveJob(
      seasonId: garden.season,
      kind: WorkKind.water,
      day: '2026-04-02',
      note: '',
      bedIds: [garden.fieldBed],
    );
    await expectLater(
      garden.repository.removeBed(garden.fieldBed),
      throwsProblem(GardenProblem.hasHistory),
    );
    final snapshot = await garden.repository.loadSnapshot();
    expect(snapshot.currentBeds, hasLength(2));
  });

  test('Beds cannot collide; one job can target two places', () async {
    await expectLater(
      garden.repository.saveBed(
        seasonId: garden.season,
        name: 'Overlap',
        rect: const GridRect(2, 1, 2, 2),
      ),
      throwsProblem(GardenProblem.layoutOccupied),
    );
    final job = await garden.repository.saveJob(
      seasonId: garden.season,
      kind: WorkKind.water,
      day: '2026-05-18',
      note: 'evening',
      bedIds: [garden.fenceBed, garden.fieldBed],
    );
    var snapshot = await garden.repository.loadSnapshot();
    expect(snapshot.jobs, hasLength(1));
    expect(snapshot.jobTargets, hasLength(2));
    await garden.repository.saveJob(
      seasonId: garden.season,
      kind: WorkKind.weed,
      day: '2026-05-19',
      note: '',
      bedIds: [garden.fieldBed],
      jobId: job,
    );
    snapshot = await garden.repository.loadSnapshot();
    expect(snapshot.jobTargets.single.bedId, garden.fieldBed);
    await garden.repository.deleteJob(job);
    snapshot = await garden.repository.loadSnapshot();
    expect(snapshot.jobTargets, isEmpty);
  });

  test('Mass and counts stay separate; grams convert to kilograms', () async {
    final lettuce = await garden.repository.sow(
      bedId: garden.fenceBed,
      cropId: 'lettuce',
      customName: null,
      variety: 'L',
      day: '2026-03-01',
    );
    await garden.harvest(lettuce, '2026-05-01', 500, HarvestUnit.g);
    await garden.harvest(lettuce, '2026-05-02', 1.25, HarvestUnit.kg);
    await garden.harvest(lettuce, '2026-05-03', 3, HarvestUnit.pcs);
    await expectLater(
      garden.harvest(lettuce, '2026-05-03', 1.2, HarvestUnit.pcs),
      throwsProblem(GardenProblem.invalidHarvest),
    );
    await expectLater(
      garden.harvest(lettuce, '2026-05-03', 1, HarvestUnit.kg, moisture: 14),
      throwsProblem(GardenProblem.invalidHarvest),
    );
    final snapshot = await garden.repository.loadSnapshot();
    expect(harvestTotals(snapshot.harvests, snapshot), {
      (cropId: 'lettuce', customName: null, variety: 'L', unit: TotalUnit.kg):
          1.75,
      (cropId: 'lettuce', customName: null, variety: 'L', unit: TotalUnit.pcs):
          3,
    });
  });

  test('Every write is reflected in the snapshot stream', () async {
    final names = StreamQueue(
      garden.repository.watchSnapshot().map(
        (snapshot) => snapshot.currentBeds.length,
      ),
    );
    expect(await names.next, 2);
    await garden.repository.saveBed(
      seasonId: garden.season,
      name: 'Zioła',
      rect: const GridRect(0, 4, 2, 2),
    );
    expect(await names.next, 3);
    await names.cancel();
  });

  test('A plot is renamed and resized when every season still fits', () async {
    await garden.repository.updatePlot(
      garden.plot,
      name: ' Ogród ',
      columns: 6,
      rows: 2,
      cellCm: 50,
    );
    var snapshot = await garden.repository.loadSnapshot();
    expect(snapshot.selectedPlot!.name, 'Ogród');
    expect(snapshot.selectedPlot!.gridColumns, 6);
    expect(snapshot.selectedPlot!.gridRows, 2);
    await garden.repository.updatePlot(
      garden.plot,
      name: 'Ogród',
      columns: 12,
      rows: 4,
      cellCm: 25,
    );
    snapshot = await garden.repository.loadSnapshot();
    expect(snapshot.selectedPlot!.cellCm, 25);
    expect(snapshot.bed(garden.fieldBed)!.rect, const GridRect(6, 0, 6, 4));
    expect(snapshot.bed(garden.fenceBed)!.rect, const GridRect(0, 0, 6, 4));
  });

  test('A resize that would cut off a bed in any season is refused', () async {
    final next = await garden.repository.startNextSeason(garden.season);
    final copy = (await garden.repository.loadSnapshot())
        .bedsOfSeason(next)
        .firstWhere((bed) => bed.name == 'Pole');
    await garden.repository.saveBed(
      seasonId: next,
      name: 'Pole',
      rect: const GridRect(0, 5, 3, 2),
      bedId: copy.id,
    );
    final before = await garden.backup.exportJson();
    await expectLater(
      garden.repository.updatePlot(
        garden.plot,
        name: 'Mniejsza',
        columns: 5,
        rows: 12,
        cellCm: 50,
      ),
      throwsProblem(GardenProblem.plotTooSmall),
    );
    await expectLater(
      garden.repository.updatePlot(
        garden.plot,
        name: 'Niższa',
        columns: 12,
        rows: 6,
        cellCm: 50,
      ),
      throwsProblem(GardenProblem.plotTooSmall),
    );
    await expectLater(
      garden.repository.updatePlot(
        garden.plot,
        name: 'Szersza',
        columns: 12,
        rows: 12,
        cellCm: 100,
      ),
      throwsProblem(GardenProblem.cellSizeMismatch),
    );
    await expectLater(
      garden.repository.updatePlot(
        garden.plot,
        name: 'Za duża',
        columns: 201,
        rows: 12,
        cellCm: 50,
      ),
      throwsProblem(GardenProblem.invalidPlotSize),
    );
    await expectLater(
      garden.repository.updatePlot(
        garden.plot,
        name: ' ',
        columns: 12,
        rows: 12,
        cellCm: 50,
      ),
      throwsProblem(GardenProblem.invalidName),
    );
    expect(await garden.backup.exportJson(), before);
  });

  test(
    'A finer cell rescales the beds of every season and keeps places',
    () async {
      final next = await garden.repository.startNextSeason(garden.season);
      var snapshot = await garden.repository.loadSnapshot();
      final placesBefore = {
        for (final bed in snapshot.beds) bed.id: bed.placeId,
      };
      await garden.repository.updatePlot(
        garden.plot,
        name: 'Za domem',
        columns: 24,
        rows: 24,
        cellCm: 25,
      );
      snapshot = await garden.repository.loadSnapshot();
      expect({
        for (final bed in snapshot.beds) bed.id: bed.placeId,
      }, placesBefore);
      for (final season in [garden.season, next]) {
        expect(
          {for (final bed in snapshot.bedsOfSeason(season)) bed.name: bed.rect},
          {
            'Przy płocie': const GridRect(0, 0, 6, 4),
            'Pole': const GridRect(6, 0, 6, 4),
          },
        );
      }
    },
  );

  test('Updating an unknown plot is a domain error', () async {
    await expectLater(
      garden.repository.updatePlot(
        999,
        name: 'Nowa',
        columns: 12,
        rows: 12,
        cellCm: 50,
      ),
      throwsProblem(GardenProblem.unknownPlot),
    );
  });
}
