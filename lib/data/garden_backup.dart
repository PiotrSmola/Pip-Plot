// Versioned JSON backup of all user data. Import reads formats 1 through 5,
// checks types, dates and relations, then replaces the data in
// one transaction, so a rejected file leaves the existing garden untouched.
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'calendar_day.dart';
import 'garden_database.dart';
import 'garden_exception.dart';
import 'garden_repository.dart';
import 'garden_snapshot.dart';
import 'plot_size.dart';

const backupFormatVersion = 5;

const _addedInVersion2 = {
  'plots': {
    'grid_columns': defaultGridColumns,
    'grid_rows': defaultGridRows,
    'cell_cm': defaultCellCm,
  },
  'preferences': {'palette': null, 'brightness': 'system'},
};

class GardenBackup {
  GardenBackup(this.db) : _repository = GardenRepository(db);

  final GardenDatabase db;
  final GardenRepository _repository;

  Future<String> exportJson() => db.transaction(() async {
    final snapshot = await _repository.loadSnapshot();
    List<Map<String, dynamic>> rows(Iterable<DataClass> items) => [
      for (final item in items) item.toJson(),
    ];
    return const JsonEncoder.withIndent('  ').convert({
      'version': backupFormatVersion,
      'tables': {
        'plots': rows(snapshot.plots),
        'seasons': rows(snapshot.seasons),
        'places': rows(snapshot.places),
        'beds': rows(snapshot.beds),
        'plants': rows(snapshot.plantings),
        'jobs': rows(snapshot.jobs),
        'targets': rows(snapshot.jobTargets),
        'harvests': rows(snapshot.harvests),
        'preferences': rows([snapshot.preferences]),
        'garden_tasks': rows(snapshot.tasks),
        'seed_lots': rows(snapshot.seedLots),
        'observations': rows(snapshot.observations),
        'observation_photos': [
          for (final photo in await (db.select(
            db.observationPhotos,
          )..orderBy([(p) => OrderingTerm(expression: p.id)])).get())
            {
              'id': photo.id,
              'observation': photo.observationId,
              'jpeg': base64Encode(photo.jpeg),
            },
        ],
        'job_photos': [
          for (final photo in await (db.select(
            db.jobPhotos,
          )..orderBy([(p) => OrderingTerm(expression: p.id)])).get())
            {
              'id': photo.id,
              'job': photo.jobId,
              'jpeg': base64Encode(photo.jpeg),
            },
        ],
      },
    });
  });

  static Future<GardenSnapshot> preview(String content) async {
    final staging = GardenDatabase(NativeDatabase.memory());
    try {
      await GardenBackup(staging).restore(content);
      return await GardenRepository(staging).loadSnapshot();
    } finally {
      await staging.close();
    }
  }

  Future<void> restore(String content) async {
    try {
      await db.transaction(() async {
        final tables = _readTables(content);
        for (final table in db.backupTables.reversed) {
          await db.delete(table).go();
        }
        for (final table in db.backupTables) {
          for (final row in tables[table.actualTableName]!) {
            await db.into(table).insert(_decode(table, row));
          }
        }
        await _validate(await _repository.loadSnapshot());
      });
    } on GardenException {
      rethrow;
    } catch (error) {
      throw GardenException(GardenProblem.invalidBackup, '$error');
    }
  }

  Map<String, List<Map<String, dynamic>>> _readTables(String content) {
    final document = jsonDecode(content);
    if (document is! Map ||
        (!{1, 2, 3, 4, backupFormatVersion}.contains(document['version'])) ||
        document['tables'] is! Map) {
      _reject('format');
    }
    final tables = document['tables'] as Map;
    final version = document['version'] as num;
    if (version == 1) _upgradeFromVersion1(tables);
    if (version < 3) {
      if (tables['plots'] case final List rows) {
        for (final row in rows) {
          if (row is! Map<String, dynamic>) continue;
          if (row.containsKey('ornamental')) _reject('plot type');
          row['ornamental'] = false;
        }
      }
      for (final key in ['garden_tasks', 'job_photos']) {
        if (tables.containsKey(key)) _reject('unexpected table $key');
        tables[key] = [];
      }
    }
    if (version < 4) {
      for (final key in ['observations', 'observation_photos']) {
        if (tables.containsKey(key)) _reject('unexpected table $key');
        tables[key] = [];
      }
      if (tables['garden_tasks'] case final List rows) {
        for (final row in rows) {
          if (row is! Map<String, dynamic>) continue;
          if (row.containsKey('repeat_group')) _reject('unexpected series');
          row['repeat_group'] = null;
        }
      }
    }
    if (version < 5) {
      if (tables.containsKey('seed_lots')) {
        _reject('unexpected table seed_lots');
      }
      tables['seed_lots'] = [];
    }
    final expected = {for (final t in db.backupTables) t.actualTableName: t};
    if (tables.length != expected.length ||
        !expected.keys.every(tables.containsKey)) {
      _reject('tables');
    }
    return {
      for (final MapEntry(:key, :value) in expected.entries)
        key: _readRows(value, tables[key]),
    };
  }

  void _upgradeFromVersion1(Map<dynamic, dynamic> tables) {
    for (final MapEntry(key: table, value: added) in _addedInVersion2.entries) {
      final rows = tables[table];
      if (rows is! List) continue;
      for (final row in rows) {
        if (row is! Map<String, dynamic>) continue;
        for (final MapEntry(:key, :value) in added.entries) {
          if (row.containsKey(key)) _reject('row of $table');
          row[key] = value;
        }
      }
    }
  }

  List<Map<String, dynamic>> _readRows(
    TableInfo<Table, Object?> table,
    Object? rows,
  ) {
    if (rows is! List) _reject('rows of ${table.actualTableName}');
    final columns = {for (final column in table.$columns) column.$name};
    return [
      for (final row in rows)
        if (row is Map<String, dynamic> &&
            row.length == columns.length &&
            columns.every(row.containsKey))
          row
        else
          _reject('row of ${table.actualTableName}'),
    ];
  }

  Insertable<Object?> _decode(
    TableInfo<Table, Object?> table,
    Map<String, dynamic> row,
  ) {
    for (final key in [
      'id',
      'plot',
      'season',
      'place',
      'bed',
      'plant',
      'job',
      'observation',
      'repeat_group',
    ]) {
      final value = row[key];
      if (value is int && value <= 0) _reject('$key must be positive');
    }
    for (final key in ['day', 'start']) {
      if (row.containsKey(key) && !isValidDay(row[key])) _reject('date');
    }
    if (row['end'] != null && !isValidDay(row['end'])) _reject('date');
    if (table.actualTableName == 'plots') _checkPlotSize(row);
    return switch (table.actualTableName) {
      'plots' => Plot.fromJson(row),
      'seasons' => Season.fromJson(row),
      'places' => Place.fromJson(row),
      'beds' => Bed.fromJson(row),
      'plants' => Planting.fromJson(row),
      'jobs' => Job.fromJson(row),
      'targets' => JobTarget.fromJson(row),
      'garden_tasks' => GardenTask.fromJson(row),
      'job_photos' => JobPhotosCompanion.insert(
        id: Value(row['id'] as int),
        jobId: row['job'] as int,
        jpeg: _decodePhoto(row['jpeg']),
      ),
      'observations' => Observation.fromJson(row),
      'seed_lots' => SeedLot.fromJson(row),
      'observation_photos' => ObservationPhotosCompanion.insert(
        id: Value(row['id'] as int),
        observationId: row['observation'] as int,
        jpeg: _decodePhoto(row['jpeg']),
      ),
      'harvests' => Harvest.fromJson(row),
      'preferences' => Preference.fromJson(row),
      final name => _reject('table $name'),
    };
  }

  Uint8List _decodePhoto(Object? encoded) {
    if (encoded is! String ||
        encoded.length > (maxJournalPhotoBytes + 2) ~/ 3 * 4) {
      _reject('photo size');
    }
    final jpeg = base64Decode(encoded);
    if (!validJournalPhoto(jpeg)) _reject('photo');
    return jpeg;
  }

  void _checkPlotSize(Map<String, dynamic> row) {
    final [columns, rows, cellCm] = [
      row['grid_columns'],
      row['grid_rows'],
      row['cell_cm'],
    ];
    if (columns is! int ||
        rows is! int ||
        cellCm is! int ||
        !validPlotSize(columns, rows, cellCm)) {
      _reject('plot size');
    }
  }

  Future<void> _validate(GardenSnapshot snapshot) async {
    if (snapshot.plots.isNotEmpty && snapshot.selectedSeason == null) {
      _reject('selected season');
    }
    if (snapshot.plots.any((plot) => plot.name.trim().isEmpty)) {
      _reject('plot name');
    }
    if (snapshot.seasons.any(
      (season) => season.harvestYear < 1900 || season.harvestYear > 2200,
    )) {
      _reject('season year');
    }
    final placePlots = {
      for (final place in snapshot.places) place.id: place.plotId,
    };
    for (final bed in snapshot.beds) {
      final plot = snapshot.plot(snapshot.season(bed.seasonId)!.plotId)!;
      if (!plot.contains(bed.rect)) _reject('bed outside plot');
      if (bed.name.trim().isEmpty ||
          snapshot.season(bed.seasonId)!.plotId != placePlots[bed.placeId] ||
          !snapshot.fits(bed.seasonId, bed.rect, exceptBedId: bed.id)) {
        _reject('layout');
      }
      final plantings = snapshot.plantingsOfBed(bed.id);
      for (var i = 1; i < plantings.length; i++) {
        final previousEnd = plantings[i - 1].endDay;
        if (previousEnd == null ||
            previousEnd.compareTo(plantings[i].startDay) > 0) {
          _reject('overlapping plantings');
        }
      }
    }
    for (final planting in snapshot.plantings) {
      final custom = planting.customName?.trim() ?? '';
      if ((planting.cropId == null) == custom.isEmpty ||
          (planting.cropId != null && planting.customName != null) ||
          (planting.cropId != null && planting.cropId!.trim().isEmpty) ||
          (planting.endDay != null &&
              planting.endDay!.compareTo(planting.startDay) < 0)) {
        _reject('planting');
      }
    }
    for (final job in snapshot.jobs) {
      final bedIds = snapshot.targetBedIds(job.id);
      if (bedIds.isEmpty ||
          (job.kind == WorkKind.custom && job.note.trim().isEmpty) ||
          bedIds.any((id) => snapshot.bed(id)!.seasonId != job.seasonId)) {
        _reject('job');
      }
    }
    final seriesSeasons = <int, int>{};
    final seriesDates = <(int, String)>{};
    for (final task in snapshot.tasks) {
      if (task.repeatGroup case final group?) {
        final season = snapshot.bed(task.bedId)!.seasonId;
        if (seriesSeasons.putIfAbsent(group, () => season) != season ||
            !seriesDates.add((group, task.day))) {
          _reject('task series');
        }
      }
      if ((task.kind == WorkKind.custom && task.note.trim().isEmpty) ||
          (task.completedDay != null && !isValidDay(task.completedDay)) ||
          (task.repeatGroup != null && task.repeatGroup! > task.id)) {
        _reject('task');
      }
    }
    for (final entry in snapshot.observations) {
      final plant = snapshot.planting(entry.plantingId);
      if ((plant != null &&
              (plant.bedId != entry.bedId ||
                  plant.startDay.compareTo(entry.day) > 0)) ||
          (entry.kind == ObservationKind.note &&
              entry.note.trim().isEmpty &&
              snapshot.photoIdsOfObservation(entry.id).isEmpty)) {
        _reject('observation');
      }
    }
    if (snapshot.seedLots.any(
      (lot) => (lot.cropId ?? lot.customName)!.trim().isEmpty,
    )) {
      _reject('seed name');
    }
    if (await _repository.gardenPhotoBytes() > maxJournalPhotoTotalBytes) {
      _reject('photo limits');
    }
    for (final photos in [snapshot.photoJobs, snapshot.observationPhotos]) {
      final counts = <int, int>{};
      for (final id in photos.values) {
        counts.update(id, (count) => count + 1, ifAbsent: () => 1);
      }
      if (counts.values.any((count) => count > maxPhotosPerJob)) {
        _reject('photo limits');
      }
    }
    for (final harvest in snapshot.harvests) {
      final planting = snapshot.planting(harvest.plantingId)!;
      if (harvest.day.compareTo(planting.startDay) < 0 ||
          (planting.endDay != null &&
              harvest.day.compareTo(planting.endDay!) > 0) ||
          !validHarvestAmount(harvest.amount, harvest.unit) ||
          !validMoisture(harvest.moisture, planting.cropId)) {
        _reject('harvest');
      }
    }
    if (snapshot.preferences.language case final language?
        when language != 'en' && language != 'pl') {
      _reject('language');
    }
  }

  Never _reject(String detail) =>
      throw GardenException(GardenProblem.invalidBackup, detail);
}
