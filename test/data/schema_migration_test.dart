// Upgrades from schema 1 and imports of backup format 1 keep every row and
// fill the columns added in version 2 with their defaults.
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

  test(
    'A format 1 backup imports with default sizes and exports as format 2',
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
      expect(await backup.exportJson(), contains('"version": 2'));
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
