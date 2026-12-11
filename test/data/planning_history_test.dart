// Keeps task completion, ornamental history and journal photos atomic across backup and restore.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pip_plot/data/garden_backup.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_exception.dart';

import 'garden_test_setup.dart';

Uint8List samplePhoto() => base64Decode(
  '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAgGBgcGBQgHBwcJCQgKDBQNDAsLDBkSEw8UHRofHh0aHBwgJC4nICIsIxwcKDcpLDAxNDQ0Hyc5PTgyPC4zNDL/2wBDAQkJCQwLDBgNDRgyIRwhMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjL/wAARCAAQABADASIAAhEBAxEB/8QAFQABAQAAAAAAAAAAAAAAAAAAAAb/xAAUEAEAAAAAAAAAAAAAAAAAAAAA/8QAFQEBAQAAAAAAAAAAAAAAAAAABQb/xAAUEQEAAAAAAAAAAAAAAAAAAAAA/9oADAMBAAIRAxEAPwCbAFo5/9k=',
);

void main() {
  test('An ornamental collection keeps its plants and work across seasons and backups', () async {
    final garden = await GardenFixture.create();
    addTearDown(garden.db.close);
    final repo = garden.repository;
    final season = await repo.addPlot('Rabata', 2026, ornamental: true);
    final bed = await repo.addOrnamentalPlant(
      seasonId: season,
      name: 'Pod oknem',
      cropId: 'hydrangea',
      customName: null,
      variety: 'Nikko Blue',
      day: '2026-04-04',
    );
    await repo.saveTask(
      seasonId: season,
      bedId: bed,
      kind: WorkKind.prune,
      day: '2026-04-24',
      note: 'Tylko przekwitłe kwiaty',
      reminderMinute: 540,
    );
    final id = (await repo.loadSnapshot()).tasks.single.id;
    await Future.wait([
      repo.completeTask(id, '2026-04-25'),
      repo.completeTask(id, '2026-04-25'),
    ]);
    var snapshot = await repo.loadSnapshot();
    expect(snapshot.tasks.single.completedDay, '2026-04-25');
    final work = snapshot.jobs
        .where((job) => job.kind == WorkKind.prune)
        .single;
    expect(work.day, '2026-04-25');
    expect(snapshot.targetBedIds(work.id), [bed]);
    expect(snapshot.jobs.first.kind, WorkKind.plant);
    final jpeg = samplePhoto();
    await repo.saveJob(
      seasonId: season,
      kind: work.kind,
      day: work.day,
      note: work.note,
      bedIds: [bed],
      jobId: work.id,
      newPhotos: [jpeg],
    );
    final next = await repo.startNextSeason(season);
    snapshot = await repo.loadSnapshot();
    expect(snapshot.selectedPlot!.ornamental, isTrue);
    expect(snapshot.plantingsOfSeason(next).single.startDay, '2026-04-04');
    expect(snapshot.jobsOfSeason(next), isEmpty);
    final photoId = snapshot.photoIdsOf(work.id).single;
    final exported = await garden.backup.exportJson();
    expect(
      (await GardenBackup.preview(exported)).tasks.single.completedDay,
      '2026-04-25',
    );
    await repo.deleteJob(work.id);
    expect(await repo.loadJobPhoto(photoId), isNull);
    await garden.backup.restore(exported);
    expect(await repo.loadJobPhoto(photoId), jpeg);

    final damaged = jsonDecode(exported) as Map<String, dynamic>;
    damaged['tables']['job_photos'][0]['jpeg'] = 'invalid photo';
    await expectLater(
      garden.backup.restore(jsonEncode(damaged)),
      throwsA(isA<GardenException>()),
    );
    expect(await repo.loadJobPhoto(photoId), jpeg);
  });

  test('A format 2 backup keeps garden records with no photos, tasks or collections', () async {
    final garden = await GardenFixture.create();
    addTearDown(garden.db.close);
    final exported =
        jsonDecode(await garden.backup.exportJson()) as Map<String, dynamic>;
    final tables = exported['tables'] as Map<String, dynamic>;
    exported['version'] = 2;
    tables.remove('garden_tasks');
    tables.remove('job_photos');
    tables.remove('observations');
    tables.remove('observation_photos');
    tables.remove('seed_lots');
    (tables['plots'] as List).single.remove('ornamental');
    await garden.backup.restore(jsonEncode(exported));
    final snapshot = await garden.repository.loadSnapshot();
    expect(snapshot.selectedPlot!.ornamental, isFalse);
    expect(snapshot.currentBeds, hasLength(2));
    expect(snapshot.tasks, isEmpty);
    expect(snapshot.photoJobs, isEmpty);
  });
}
