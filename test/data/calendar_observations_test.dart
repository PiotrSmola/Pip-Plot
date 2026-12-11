// Verifies recurring operations, observations and backup compatibility.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pip_plot/data/garden_backup.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_exception.dart';

import 'garden_test_setup.dart';
import 'planning_history_test.dart' show samplePhoto;

void main() {
  test(
    'One occurrence can be completed or skipped and the series can end',
    () async {
      final garden = await GardenFixture.create();
      addTearDown(garden.db.close);
      final repo = garden.repository;
      await repo.saveTask(
        seasonId: garden.season,
        bedId: garden.fenceBed,
        kind: WorkKind.water,
        day: '2026-03-26',
        note: '',
        reminderMinute: 600,
        repeatEvery: 3,
        repeatUntil: '2026-04-04',
      );
      final occurrences = (await repo.loadSnapshot()).tasks;
      expect(occurrences.map((task) => task.day), [
        '2026-03-26',
        '2026-03-29',
        '2026-04-01',
        '2026-04-04',
      ]);
      expect(occurrences.map((task) => task.repeatGroup).toSet(), {
        occurrences.first.id,
      });
      expect(occurrences.every((task) => task.reminderMinute == 600), isTrue);
      await repo.completeTask(occurrences.first.id, '2026-03-26');
      await repo.completeTask(occurrences.first.id, '2026-03-27');
      await repo.deleteTask(occurrences[1].id);
      final isolated = await garden.backup.exportJson();
      expect((await GardenBackup.preview(isolated)).tasks, hasLength(3));
      await repo.stopTaskSeries(occurrences[2].id);
      final after = await repo.loadSnapshot();
      expect(after.jobs.single.day, '2026-03-26');
      expect(after.tasks.single.completedDay, '2026-03-26');
    },
  );

  test('Observations and their photos survive backup, year rollover and failed import', () async {
    final garden = await GardenFixture.create();
    addTearDown(garden.db.close);
    final repo = garden.repository;
    final crop = await garden.sow(garden.fenceBed, 'rose', '2026-04-02');
    await repo.saveObservation(
      bedId: garden.fenceBed,
      plantingId: crop,
      day: '2026-06-02',
      kind: ObservationKind.flowering,
      note: 'Pierwsze kwiaty',
      newPhotos: [samplePhoto()],
    );
    final nextYear = await repo.startNextSeason(garden.season);
    var snapshot = await repo.loadSnapshot();
    final bed = snapshot
        .bedsOfSeason(nextYear)
        .firstWhere((bed) => bed.name == 'Przy płocie');
    await repo.saveObservation(
      bedId: bed.id,
      day: '2027-05-28',
      kind: ObservationKind.flowering,
      note: '',
    );
    snapshot = await repo.loadSnapshot();
    final timeline = snapshot.observationsOfPlace(bed.placeId);
    expect(timeline.map((item) => item.day), ['2027-05-28', '2026-06-02']);
    final original = await garden.backup.exportJson();
    final photo = snapshot.photoIdsOfObservation(timeline.last.id).single;
    await repo.deleteObservation(timeline.last.id);
    expect(await repo.loadObservationPhoto(photo), isNull);
    await garden.backup.restore(original);
    expect(await repo.loadObservationPhoto(photo), samplePhoto());

    final damaged = jsonDecode(original) as Map<String, dynamic>;
    damaged['tables']['observations'][0]['bed'] = garden.fieldBed;
    await expectLater(
      garden.backup.restore(jsonEncode(damaged)),
      throwsA(isA<GardenException>()),
    );
    expect(await repo.loadObservationPhoto(photo), samplePhoto());
  });

  test('Format 3 tasks restore as individual events', () async {
    final garden = await GardenFixture.create();
    addTearDown(garden.db.close);
    await garden.repository.saveTask(
      seasonId: garden.season,
      bedId: garden.fenceBed,
      kind: WorkKind.water,
      day: '2026-04-05',
      note: '',
    );
    final legacy =
        jsonDecode(await garden.backup.exportJson()) as Map<String, dynamic>;
    legacy['version'] = 3;
    final tables = legacy['tables'] as Map<String, dynamic>;
    tables.remove('observations');
    tables.remove('observation_photos');
    tables.remove('seed_lots');
    (tables['garden_tasks'] as List).single.remove('repeat_group');
    await garden.backup.restore(jsonEncode(legacy));
    final snapshot = await garden.repository.loadSnapshot();
    expect(snapshot.tasks.single.day, '2026-04-05');
    expect(snapshot.tasks.single.repeatGroup, isNull);
    expect(snapshot.observations, isEmpty);
  });
}
