import 'dart:convert';
import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pip_plot/data/garden.dart';

void main() {
  late GardenDb db;
  setUp(() async {
    db = GardenDb(NativeDatabase.memory());
    await db.addPlot('Za domem', 2026);
    await db.saveBed(1, 'Przy płocie', 0, 0, 3, 2);
    await db.saveBed(1, 'Pole', 3, 0, 3, 2);
  });
  tearDown(() => db.close());
  test(
    'A partial harvest keeps a bed occupied, then succession preserves both crops',
    () async {
      await db.sow(1, 'radish', null, 'Rondo', '2026-03-20');
      await db.harvest(1, '2026-04-20', 200, 'g', null, '');
      expect((await db.snapshot()).active(1)?['id'], 1);
      await expectLater(
        db.sow(1, 'bush_bean', null, '', '2026-05-01'),
        throwsFormatException,
      );
      await expectLater(db.finishPlant(1, '2026-04-01'), throwsFormatException);
      await db.finishPlant(1, '2026-05-01');
      await db.sow(1, 'bush_bean', null, '', '2026-05-01');
      final s = await db.snapshot();
      expect(s.where('plants', 'bed', 1).map((p) => p['crop']), [
        'radish',
        'bush_bean',
      ]);
      expect(s.active(1)?['crop'], 'bush_bean');
    },
  );
  test(
    'Harvest year includes autumn sowing, copying isolates layout and retires a place',
    () async {
      await db.sow(2, 'winter_wheat', null, '', '2025-10-01');
      await db.harvest(1, '2026-07-12', 20, 'kg', 13.5, '');
      await db.nextSeason(1);
      var s = await db.snapshot();
      expect(s.season?['year'], 2027);
      final copied = s.beds.last;
      expect(copied['place'], 2);
      expect(s.active(copied['id']), isNull);
      await db.saveBed(2, 'North', 5, 5, 2, 2, id: copied['id']);
      await db.removeBed(s.beds.first['id']);
      await db.selectSeason(1);
      s = await db.snapshot();
      expect(s.beds.last['name'], 'Pole');
      expect(s.beds.length, 2);
      expect(s.all('harvests').single['moisture'], 13.5);
      expect(s.all('plants').single['start'], '2025-10-01');
    },
  );
  test('Beds cannot collide; one job can target two places', () async {
    await expectLater(
      db.saveBed(1, 'Overlap', 2, 1, 2, 2),
      throwsFormatException,
    );
    await db.saveJob(1, 'water', '2026-05-18', 'evening', [1, 2]);
    var s = await db.snapshot();
    expect(s.all('jobs').length, 1);
    expect(s.all('targets').length, 2);
    await db.saveJob(1, 'weed', '2026-05-19', '', [2], id: 1);
    expect((await db.snapshot()).all('targets').single['bed'], 2);
    await db.deleteJob(1);
    expect((await db.snapshot()).all('targets'), isEmpty);
  });
  test('Mass and counts stay separate; grams convert to kilograms', () async {
    await db.sow(1, 'lettuce', null, 'L', '2026-03-01');
    await db.harvest(1, '2026-05-01', 500, 'g', null, '');
    await db.harvest(1, '2026-05-02', 1.25, 'kg', null, '');
    await db.harvest(1, '2026-05-03', 3, 'pcs', null, '');
    await expectLater(
      db.harvest(1, '2026-05-03', 1.2, 'pcs', null, ''),
      throwsFormatException,
    );
    final s = await db.snapshot();
    expect(harvestTotals(s.all('harvests'), s), {
      (crop: 'lettuce', variety: 'L', unit: 'kg'): 1.75,
      (crop: 'lettuce', variety: 'L', unit: 'pcs'): 3,
    });
  });
  test(
    'A real two-season export opens on a new database after restart',
    () async {
      final dir = await Directory.systemTemp.createTemp('garden_test_');
      try {
        await db.sow(2, 'winter_wheat', null, '', '2025-10-05');
        await db.harvest(1, '2026-07-23', 42, 'kg', 14, '');
        await db.nextSeason(1);
        await db.sow(3, null, 'Rukola', 'A', '2027-03-16');
        await db.language('pl');
        final backup = File('${dir.path}/backup.json');
        await backup.writeAsString(await db.exportJson());
        final content = await backup.readAsString();
        expect((await GardenDb.preview(content)).all('seasons').length, 2);
        final file = File('${dir.path}/device.sqlite');
        var other = GardenDb(NativeDatabase(file));
        await other.restore(content);
        await other.close();
        other = GardenDb(NativeDatabase(file));
        expect(await other.exportJson(), content);
        await other.close();
      } finally {
        await dir.delete(recursive: true);
      }
    },
  );
  test(
    'Damaged files, broken dates and cross-season links roll back completely',
    () async {
      await db.sow(1, 'carrot', null, '', '2026-04-01');
      await db.nextSeason(1);
      final before = await db.exportJson();
      for (final corrupt in <void Function(dynamic)>[
        (d) => d['version'] = 5,
        (d) => d['tables']['targets'][0]['bed'] = 999,
        (d) => d['tables']['targets'][0]['bed'] = 3,
        (d) => d['tables']['plants'][0]['start'] = '2026-02-31',
        (d) => d['tables']['beds'][1]['x'] = 0,
        (d) => d['tables']['preferences'].clear(),
        (d) => d['tables']['plots'][0]['name'] = 1,
      ]) {
        final d = jsonDecode(before);
        corrupt(d);
        await expectLater(db.restore(jsonEncode(d)), throwsA(anything));
        expect(await db.exportJson(), before);
      }
    },
  );
}
