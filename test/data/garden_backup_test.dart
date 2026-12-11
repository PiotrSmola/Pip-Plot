// Backup round trip on a fresh database file and all-or-nothing rejection of
// damaged files.
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pip_plot/data/garden_backup.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_exception.dart';

import 'garden_test_setup.dart';

void main() {
  late GardenFixture garden;
  setUp(() async => garden = await GardenFixture.create());
  tearDown(() => garden.db.close());

  test(
    'A real two-season export opens on a new database after restart',
    () async {
      final dir = await Directory.systemTemp.createTemp('garden_test_');
      try {
        final wheat = await garden.sow(
          garden.fieldBed,
          'winter_wheat',
          '2025-10-05',
        );
        await garden.harvest(
          wheat,
          '2026-07-23',
          42,
          HarvestUnit.kg,
          moisture: 14,
        );
        await garden.repository.startNextSeason(garden.season);
        final snapshot = await garden.repository.loadSnapshot();
        await garden.sow(
          snapshot.currentBeds.first.id,
          null,
          '2027-03-16',
          custom: 'Rukola',
        );
        await garden.repository.setLanguage('pl');
        final file = File('${dir.path}/backup.json');
        await file.writeAsString(await garden.backup.exportJson());
        final content = await file.readAsString();
        final document = jsonDecode(content) as Map<String, dynamic>;
        expect(document['version'], 5);
        expect((document['tables'] as Map).keys, [
          'plots',
          'seasons',
          'places',
          'beds',
          'plants',
          'jobs',
          'targets',
          'harvests',
          'preferences',
          'garden_tasks',
          'seed_lots',
          'observations',
          'observation_photos',
          'job_photos',
        ]);
        expect(document['tables']['jobs'][0]['kind'], 'sow');
        expect(document['tables']['harvests'][0]['unit'], 'kg');
        expect(document['tables']['plants'][0]['start'], '2025-10-05');
        expect((await GardenBackup.preview(content)).seasons, hasLength(2));
        final deviceFile = File('${dir.path}/device.sqlite');
        var other = GardenDatabase(NativeDatabase(deviceFile));
        await GardenBackup(other).restore(content);
        await other.close();
        other = GardenDatabase(NativeDatabase(deviceFile));
        expect(await GardenBackup(other).exportJson(), content);
        await other.close();
      } finally {
        await dir.delete(recursive: true);
      }
    },
  );

  test(
    'Damaged files, broken dates and cross-season links roll back completely',
    () async {
      await garden.sow(garden.fenceBed, 'carrot', '2026-04-01');
      await garden.repository.startNextSeason(garden.season);
      final before = await garden.backup.exportJson();
      for (final corrupt in <void Function(dynamic)>[
        (d) => d['version'] = 6,
        (d) => d['tables']['targets'][0]['bed'] = 999,
        (d) => d['tables']['targets'][0]['bed'] = 3,
        (d) => d['tables']['plants'][0]['start'] = '2026-02-31',
        (d) => d['tables']['beds'][1]['x'] = 0,
        (d) => d['tables']['preferences'].clear(),
        (d) => d['tables']['plots'][0]['name'] = 1,
        (d) => d['tables']['jobs'][0]['kind'] = 'dance',
        (d) => d['tables']['beds'][0]['extra'] = true,
        (d) => (d['tables'] as Map).remove('harvests'),
        (d) => d['tables']['beds'][0]['x'] = 100,
        (d) => d['tables']['plots'][0]['grid_columns'] = 0,
        (d) => d['tables']['plots'][0]['cell_cm'] = 20000,
        (d) => d['tables']['preferences'][0]['brightness'] = 'dim',
        (d) => d['version'] = 1,
      ]) {
        final document = jsonDecode(before);
        corrupt(document);
        await expectLater(
          garden.backup.restore(jsonEncode(document)),
          throwsA(isA<GardenException>()),
        );
        expect(await garden.backup.exportJson(), before);
      }
    },
  );

  test('A prototype backup with integer amounts still imports', () async {
    final wheat = await garden.sow(
      garden.fieldBed,
      'winter_wheat',
      '2025-10-01',
    );
    await garden.harvest(wheat, '2026-07-20', 3, HarvestUnit.kg, moisture: 14);
    final document = jsonDecode(await garden.backup.exportJson());
    document['tables']['harvests'][0]['amount'] = 3;
    document['tables']['harvests'][0]['moisture'] = 14;
    await garden.backup.restore(jsonEncode(document));
    final snapshot = await garden.repository.loadSnapshot();
    expect(snapshot.harvests.single.amount, 3.0);
  });

  test(
    'Beds outside their plot and plot sizes out of range are rejected',
    () async {
      final before = await garden.backup.exportJson();
      for (final (corrupt, detail) in <(void Function(dynamic), String)>[
        (
          (d) => d['tables']['plots'][0]['grid_columns'] = 5,
          'bed outside plot',
        ),
        ((d) => d['tables']['beds'][1]['y'] = 11, 'bed outside plot'),
        ((d) => d['tables']['plots'][0]['grid_columns'] = 201, 'plot size'),
        ((d) => d['tables']['plots'][0]['grid_rows'] = 0, 'plot size'),
        ((d) => d['tables']['plots'][0]['cell_cm'] = 20000, 'plot size'),
        ((d) => d['tables']['plots'][0]['cell_cm'] = '50', 'plot size'),
      ]) {
        final document = jsonDecode(before);
        corrupt(document);
        await expectLater(
          garden.backup.restore(jsonEncode(document)),
          throwsA(
            isA<GardenException>()
                .having(
                  (e) => e.problem,
                  'problem',
                  GardenProblem.invalidBackup,
                )
                .having((e) => e.detail, 'detail', detail),
          ),
        );
        expect(await garden.backup.exportJson(), before);
      }
    },
  );
}
