// Checks seed lot storage, garden-wide scope and backup validation.
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pip_plot/data/garden_backup.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_exception.dart';
import 'package:pip_plot/data/garden_repository.dart';

import 'garden_test_setup.dart';

void main() {
  test('Seed lots can be edited without a plot and follow the garden across seasons', () async {
    final db = GardenDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = GardenRepository(db);
    await repo.saveSeedLot(
      cropId: null,
      customName: '  Dill ',
      variety: ' Fernleaf ',
      purchaseYear: null,
      stock: SeedStock.inStock,
      note: ' One packet ',
    );
    final first = (await repo.loadSnapshot()).seedLots.single;
    expect(
      (first.customName, first.variety, first.note),
      ('Dill', 'Fernleaf', 'One packet'),
    );

    final season = await repo.addPlot('Garden', 2026);
    await repo.startNextSeason(season);
    await repo.saveSeedLot(
      lotId: first.id,
      cropId: 'tomato',
      customName: null,
      variety: 'Roma',
      purchaseYear: 2026,
      stock: SeedStock.low,
      note: '',
    );
    final current = (await repo.loadSnapshot()).seedLots.single;
    expect(
      (current.id, current.cropId, current.stock, current.purchaseYear),
      (first.id, 'tomato', SeedStock.low, 2026),
    );
    await repo.deleteSeedLot(first.id);
    expect((await repo.loadSnapshot()).seedLots, isEmpty);
  });

  test('New backups preserve seeds and roll back invalid imports', () async {
    final garden = await GardenFixture.create();
    addTearDown(garden.db.close);
    final repo = garden.repository;
    await repo.saveSeedLot(
      cropId: 'pea',
      customName: null,
      variety: 'Early',
      purchaseYear: 2025,
      stock: SeedStock.out,
      note: 'Buy more in March',
    );
    final exported = await garden.backup.exportJson();
    final lot = (await GardenBackup.preview(exported)).seedLots.single;
    await repo.deleteSeedLot(lot.id);
    await garden.backup.restore(exported);
    expect((await repo.loadSnapshot()).seedLots.single, lot);

    final invalid = jsonDecode(exported) as Map<String, dynamic>;
    invalid['tables']['seed_lots'][0]['purchase_year'] = 99;
    await expectLater(
      garden.backup.restore(jsonEncode(invalid)),
      throwsA(isA<GardenException>()),
    );
    expect((await repo.loadSnapshot()).seedLots.single, lot);
  });

  test('A format 4 backup keeps recurring tasks and observations', () async {
    final garden = await GardenFixture.create();
    addTearDown(garden.db.close);
    final repo = garden.repository;
    await repo.saveTask(
      seasonId: garden.season,
      bedId: garden.fenceBed,
      kind: WorkKind.water,
      day: '2026-04-04',
      repeatEvery: 7,
      repeatUntil: '2026-04-11',
      note: '',
    );
    await repo.saveObservation(
      bedId: garden.fenceBed,
      day: '2026-04-05',
      kind: ObservationKind.frost,
      note: '',
    );
    final legacy =
        jsonDecode(await garden.backup.exportJson()) as Map<String, dynamic>;
    legacy['version'] = 4;
    legacy['tables'].remove('seed_lots');
    final restored = await GardenBackup.preview(jsonEncode(legacy));
    expect(restored.seedLots, isEmpty);
    expect(restored.tasks, hasLength(2));
    expect(restored.tasks.every((task) => task.repeatGroup != null), isTrue);
    expect(restored.observations.single.kind, ObservationKind.frost);
  });
}
