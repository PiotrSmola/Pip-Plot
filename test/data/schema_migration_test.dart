// Old databases and backups keep their records when new tables and columns
// are added.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pip_plot/data/garden_backup.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_exception.dart';
import 'package:pip_plot/data/garden_repository.dart';
import 'package:pip_plot/data/grid.dart';

void main() {
  test(
    'A schema 1 database upgrades with its data and default sizes',
    () async {
      final db = GardenDatabase(
        NativeDatabase.memory(
          setup: (raw) {
            raw.execute(File('test/fixtures/schema_v1.sql').readAsStringSync());
            raw.execute(
              "INSERT INTO plots (id, name) VALUES (1, 'Za domem');"
              'INSERT INTO seasons (id, plot, year) VALUES (1, 1, 2026);'
              'INSERT INTO preferences (id, season, language) '
              "VALUES (1, 1, 'pl');"
              'PRAGMA user_version = 1;',
            );
          },
        ),
      );
      addTearDown(db.close);
      final snapshot = await GardenRepository(db).loadSnapshot();
      final plot = snapshot.plots.single;
      expect(plot.name, 'Za domem');
      expect(
        (plot.gridColumns, plot.gridRows, plot.cellCm),
        (defaultGridColumns, defaultGridRows, defaultCellCm),
      );
      expect(snapshot.preferences.language, 'pl');
      expect(snapshot.preferences.palette, isNull);
      expect(snapshot.preferences.brightness, BrightnessMode.system);
    },
  );

  for (final version in [3, 4]) {
    test(
      'A schema $version database upgrades with its existing tasks',
      () async {
        final directory = await Directory.systemTemp.createTemp(
          'pip-plot-v$version-',
        );
        addTearDown(() => directory.delete(recursive: true));
        final file = File('${directory.path}/garden.sqlite');
        final previous = GardenDatabase(NativeDatabase(file));
        try {
          final repository = GardenRepository(previous);
          final season = await repository.addPlot('Garden', 2026);
          final bed = await repository.saveBed(
            seasonId: season,
            name: 'Bed',
            rect: const GridRect(0, 0, 2, 1),
          );
          await repository.saveTask(
            seasonId: season,
            bedId: bed,
            kind: WorkKind.water,
            day: '2026-07-14',
            note: 'Greenhouse',
            reminderMinute: 600,
          );
          await previous.customStatement('DROP TABLE seed_lots');
          if (version == 3) {
            await previous.customStatement('DROP TABLE observation_photos');
            await previous.customStatement('DROP TABLE observations');
            await previous.customStatement(
              'ALTER TABLE garden_tasks DROP COLUMN repeat_group',
            );
          } else {
            await repository.saveObservation(
              bedId: bed,
              day: '2026-07-14',
              kind: ObservationKind.flowering,
              note: '',
            );
          }
          await previous.customStatement('PRAGMA user_version = $version');
        } finally {
          await previous.close();
        }

        final db = GardenDatabase(NativeDatabase(file));
        addTearDown(db.close);
        final snapshot = await GardenRepository(db).loadSnapshot();
        expect(snapshot.tasks.single.note, 'Greenhouse');
        expect(snapshot.tasks.single.reminderMinute, 600);
        expect(snapshot.tasks.single.repeatGroup, isNull);
        expect(snapshot.observations, hasLength(version == 3 ? 0 : 1));
        expect(snapshot.seedLots, isEmpty);
      },
    );
  }

  test(
    'A format 1 backup imports with default sizes and exports as format 5',
    () async {
      final db = GardenDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final backup = GardenBackup(db);
      await backup.restore(
        File('test/fixtures/backup_v1.json').readAsStringSync(),
      );
      final snapshot = await GardenRepository(db).loadSnapshot();
      expect(snapshot.plots.single.gridColumns, defaultGridColumns);
      expect(snapshot.harvests.single.moisture, 14);
      expect(snapshot.preferences.brightness, BrightnessMode.system);
      expect(await backup.exportJson(), contains('"version": 5'));
    },
  );

  test('Beds must fit the plot size chosen at creation', () async {
    final db = GardenDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = GardenRepository(db);
    final season = await repository.addPlot(
      'Pole',
      2027,
      columns: 40,
      rows: 8,
      cellCm: 100,
    );
    await repository.saveBed(
      seasonId: season,
      name: 'Pszenica',
      rect: const GridRect(20, 0, 20, 8),
    );
    await expectLater(
      repository.saveBed(
        seasonId: season,
        name: 'Za daleko',
        rect: const GridRect(0, 6, 4, 4),
      ),
      throwsA(
        isA<GardenException>().having(
          (error) => error.problem,
          'problem',
          GardenProblem.layoutOccupied,
        ),
      ),
    );
    await expectLater(
      repository.addPlot('Za duże', 2027, columns: maxGridCells + 1),
      throwsA(
        isA<GardenException>().having(
          (error) => error.problem,
          'problem',
          GardenProblem.invalidPlotSize,
        ),
      ),
    );
  });
}
