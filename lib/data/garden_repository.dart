// Garden operations with their domain rules: harvest-year seasons, one active
// planting per bed, non-overlapping layouts, multi-bed jobs and harvests in
// grams, kilograms or pieces. Every write runs in one transaction.
import 'dart:async';

import 'package:drift/drift.dart';

import 'calendar_day.dart';
import 'garden_database.dart';
import 'garden_exception.dart';
import 'garden_snapshot.dart';
import 'grid.dart';
import 'plot_size.dart';

const maxJournalPhotoBytes = 768 * 1024;
const maxJournalPhotoTotalBytes = 16 * 1024 * 1024;
const maxPhotosPerJob = 6;

bool validJournalPhoto(Uint8List jpeg) {
  if (jpeg.length < 20 ||
      jpeg.length > maxJournalPhotoBytes ||
      jpeg[0] != 0xff ||
      jpeg[1] != 0xd8 ||
      jpeg[jpeg.length - 2] != 0xff ||
      jpeg.last != 0xd9) {
    return false;
  }
  var index = 2;
  var frame = false;
  while (index + 4 < jpeg.length) {
    if (jpeg[index++] != 0xff) return false;
    while (index < jpeg.length - 3 && jpeg[index] == 0xff) {
      index++;
    }
    final marker = jpeg[index++];
    final length = (jpeg[index] << 8) | jpeg[index + 1];
    if (length < 2 || index + length > jpeg.length - 2) return false;
    if (marker == 0xda) return frame && index + length < jpeg.length - 2;
    if (marker == 0xc0 || marker == 0xc2) {
      if (length < 8) return false;
      final height = (jpeg[index + 3] << 8) | jpeg[index + 4];
      final width = (jpeg[index + 5] << 8) | jpeg[index + 6];
      if (height < 1 || height > 1280 || width < 1 || width > 1280) {
        return false;
      }
      frame = true;
    }
    index += length;
  }
  return false;
}

class GardenRepository {
  GardenRepository(this.db);

  final GardenDatabase db;

  Future<GardenSnapshot> loadSnapshot() => db.transaction(() async {
    final photoTable = db.jobPhotos;
    final photoRefs =
        await (db.selectOnly(photoTable)
              ..addColumns([photoTable.id, photoTable.jobId])
              ..orderBy([OrderingTerm(expression: photoTable.id)]))
            .get();
    final observationTable = db.observationPhotos;
    final observationRefs =
        await (db.selectOnly(observationTable)
              ..addColumns([
                observationTable.id,
                observationTable.observationId,
              ])
              ..orderBy([OrderingTerm(expression: observationTable.id)]))
            .get();
    return GardenSnapshot(
      tasks: await db.select(db.gardenTasks).get(),
      observations: await db.select(db.observations).get(),
      seedLots: await (db.select(
        db.seedLots,
      )..orderBy([(lot) => OrderingTerm(expression: lot.id)])).get(),
      observationPhotos: {
        for (final row in observationRefs)
          row.read(observationTable.id)!: row.read(
            observationTable.observationId,
          )!,
      },
      photoJobs: {
        for (final row in photoRefs)
          row.read(photoTable.id)!: row.read(photoTable.jobId)!,
      },
      plots: await (db.select(
        db.plots,
      )..orderBy([(t) => OrderingTerm(expression: t.id)])).get(),
      seasons: await (db.select(
        db.seasons,
      )..orderBy([(t) => OrderingTerm(expression: t.id)])).get(),
      places: await (db.select(
        db.places,
      )..orderBy([(t) => OrderingTerm(expression: t.id)])).get(),
      beds: await (db.select(
        db.beds,
      )..orderBy([(t) => OrderingTerm(expression: t.id)])).get(),
      plantings: await (db.select(
        db.plantings,
      )..orderBy([(t) => OrderingTerm(expression: t.id)])).get(),
      jobs: await (db.select(
        db.jobs,
      )..orderBy([(t) => OrderingTerm(expression: t.id)])).get(),
      jobTargets:
          await (db.select(db.jobTargets)..orderBy([
                (t) => OrderingTerm(expression: t.jobId),
                (t) => OrderingTerm(expression: t.bedId),
              ]))
              .get(),
      harvests: await (db.select(
        db.harvests,
      )..orderBy([(t) => OrderingTerm(expression: t.id)])).get(),
      preferences: await db.select(db.preferences).getSingle(),
    );
  });

  Stream<GardenSnapshot> watchSnapshot() {
    StreamSubscription<GardenSnapshot>? updates;
    final controller = StreamController<GardenSnapshot>();
    controller
      ..onListen = () {
        updates = db
            .tableUpdates()
            .asyncMap((_) => loadSnapshot())
            .listen(controller.add, onError: controller.addError);
        loadSnapshot().then(controller.add, onError: controller.addError);
      }
      ..onCancel = () => updates?.cancel();
    return controller.stream;
  }

  Future<void> selectSeason(int seasonId) => db
      .update(db.preferences)
      .write(PreferencesCompanion(seasonId: Value(seasonId)));

  Future<void> setLanguage(String? languageCode) => db
      .update(db.preferences)
      .write(PreferencesCompanion(language: Value(languageCode)));

  Future<void> setPalette(GardenPalette palette) => db
      .update(db.preferences)
      .write(PreferencesCompanion(palette: Value(palette)));

  Future<void> setBrightness(BrightnessMode mode) => db
      .update(db.preferences)
      .write(PreferencesCompanion(brightness: Value(mode)));

  Future<int> addPlot(
    String name,
    int harvestYear, {
    int columns = defaultGridColumns,
    int rows = defaultGridRows,
    int cellCm = defaultCellCm,
    bool ornamental = false,
  }) => db.transaction(() async {
    final trimmed = _requireName(name);
    _requireYear(harvestYear);
    _requireGrid(columns, rows, cellCm);
    final plotId = await db
        .into(db.plots)
        .insert(
          PlotsCompanion.insert(
            name: trimmed,
            ornamental: Value(ornamental),
            gridColumns: Value(columns),
            gridRows: Value(rows),
            cellCm: Value(cellCm),
          ),
        );
    final seasonId = await db
        .into(db.seasons)
        .insert(
          SeasonsCompanion.insert(plotId: plotId, harvestYear: harvestYear),
        );
    await selectSeason(seasonId);
    return seasonId;
  });

  Future<int> addOrnamentalPlant({
    required int seasonId,
    required String name,
    required String? cropId,
    required String? customName,
    required String variety,
    required String day,
  }) => db.transaction(() async {
    final season = await _season(seasonId);
    final plot = await (db.select(
      db.plots,
    )..where((p) => p.id.equals(season.plotId))).getSingle();
    if (!plot.ornamental) throw const GardenException(GardenProblem.invalidJob);
    final beds = await (db.select(
      db.beds,
    )..where((b) => b.seasonId.equals(seasonId))).get();
    final occupied = {for (final bed in beds) (bed.x, bed.y)};
    for (var y = 0; y < plot.gridRows; y++) {
      for (var x = 0; x < plot.gridColumns; x++) {
        if (occupied.contains((x, y))) continue;
        final bed = await saveBed(
          seasonId: seasonId,
          name: name,
          rect: GridRect(x, y, 1, 1),
        );
        await sow(
          bedId: bed,
          cropId: cropId,
          customName: customName,
          variety: variety,
          day: day,
        );
        return bed;
      }
    }
    throw const GardenException(GardenProblem.plotTooSmall);
  });

  Future<void> updatePlot(
    int plotId, {
    required String name,
    required int columns,
    required int rows,
    required int cellCm,
  }) => db.transaction(() async {
    final trimmed = _requireName(name);
    _requireGrid(columns, rows, cellCm);
    final plot = await (db.select(
      db.plots,
    )..where((t) => t.id.equals(plotId))).getSingleOrNull();
    if (plot == null) throw const GardenException(GardenProblem.unknownPlot);
    final seasonIds = (await (db.select(
      db.seasons,
    )..where((t) => t.plotId.equals(plotId))).get()).map((season) => season.id);
    final beds = await (db.select(
      db.beds,
    )..where((t) => t.seasonId.isIn(seasonIds))).get();
    final moved = <Bed, GridRect>{};
    for (final bed in beds) {
      final rect = rescaledRect(bed.rect, plot.cellCm, cellCm);
      if (rect == null) {
        throw const GardenException(GardenProblem.cellSizeMismatch);
      }
      if (!insideGrid(rect, columns, rows)) {
        throw const GardenException(GardenProblem.plotTooSmall);
      }
      if (rect != bed.rect) moved[bed] = rect;
    }
    await (db.update(db.plots)..where((t) => t.id.equals(plotId))).write(
      PlotsCompanion(
        name: Value(trimmed),
        gridColumns: Value(columns),
        gridRows: Value(rows),
        cellCm: Value(cellCm),
      ),
    );
    for (final MapEntry(key: bed, value: rect) in moved.entries) {
      await (db.update(db.beds)..where((t) => t.id.equals(bed.id))).write(
        BedsCompanion(
          x: Value(rect.left),
          y: Value(rect.top),
          width: Value(rect.width),
          height: Value(rect.height),
        ),
      );
    }
  });

  Future<int> startNextSeason(int seasonId) => db.transaction(() async {
    final previous = await _season(seasonId);
    final year = previous.harvestYear + 1;
    _requireYear(year);
    final existing =
        await (db.select(db.seasons)..where(
              (t) =>
                  t.plotId.equals(previous.plotId) & t.harvestYear.equals(year),
            ))
            .getSingleOrNull();
    if (existing != null) {
      await selectSeason(existing.id);
      return existing.id;
    }
    final nextId = await db
        .into(db.seasons)
        .insert(
          SeasonsCompanion.insert(plotId: previous.plotId, harvestYear: year),
        );
    final layout = await (db.select(
      db.beds,
    )..where((t) => t.seasonId.equals(seasonId))).get();
    final plot = await (db.select(
      db.plots,
    )..where((p) => p.id.equals(previous.plotId))).getSingle();
    final activePlants = plot.ornamental
        ? await (db.select(db.plantings)..where(
                (p) =>
                    p.bedId.isIn(layout.map((bed) => bed.id)) &
                    p.endDay.isNull(),
              ))
              .get()
        : <Planting>[];
    final plantsByBed = {for (final plant in activePlants) plant.bedId: plant};
    for (final bed in layout) {
      final nextBed = await db
          .into(db.beds)
          .insert(
            BedsCompanion.insert(
              seasonId: nextId,
              placeId: bed.placeId,
              name: bed.name,
              x: bed.x,
              y: bed.y,
              width: bed.width,
              height: bed.height,
            ),
          );
      if (plantsByBed[bed.id] case final plant?) {
        await db
            .into(db.plantings)
            .insert(
              PlantingsCompanion.insert(
                bedId: nextBed,
                cropId: Value(plant.cropId),
                customName: Value(plant.customName),
                variety: plant.variety,
                startDay: plant.startDay,
              ),
            );
      }
    }
    await selectSeason(nextId);
    return nextId;
  });

  Future<int> saveBed({
    required int seasonId,
    required String name,
    required GridRect rect,
    int? bedId,
  }) => db.transaction(() async {
    final trimmed = _requireName(name);
    final season = await _season(seasonId);
    final layout = await (db.select(
      db.beds,
    )..where((t) => t.seasonId.equals(seasonId))).get();
    final plot = await (db.select(
      db.plots,
    )..where((t) => t.id.equals(season.plotId))).getSingle();
    final fits =
        plot.contains(rect) &&
        !layout.any((bed) => bed.id != bedId && cellsOverlap(bed.rect, rect));
    if (!fits) throw const GardenException(GardenProblem.layoutOccupied);
    if (bedId == null) {
      final placeId = await db
          .into(db.places)
          .insert(PlacesCompanion.insert(plotId: season.plotId));
      return db
          .into(db.beds)
          .insert(
            BedsCompanion.insert(
              seasonId: seasonId,
              placeId: placeId,
              name: trimmed,
              x: rect.left,
              y: rect.top,
              width: rect.width,
              height: rect.height,
            ),
          );
    }
    final updated =
        await (db.update(db.beds)
              ..where((t) => t.id.equals(bedId) & t.seasonId.equals(seasonId)))
            .write(
              BedsCompanion(
                name: Value(trimmed),
                x: Value(rect.left),
                y: Value(rect.top),
                width: Value(rect.width),
                height: Value(rect.height),
              ),
            );
    if (updated != 1) throw const GardenException(GardenProblem.layoutOccupied);
    return bedId;
  });

  Future<void> removeBed(int bedId) => db.transaction(() async {
    final bed = await (db.select(
      db.beds,
    )..where((t) => t.id.equals(bedId))).getSingle();
    final planted = await (db.select(
      db.plantings,
    )..where((t) => t.bedId.equals(bedId))).get();
    final worked = await (db.select(
      db.jobTargets,
    )..where((t) => t.bedId.equals(bedId))).get();
    final observed =
        await (db.select(db.observations)
              ..where((entry) => entry.bedId.equals(bedId))
              ..limit(1))
            .getSingleOrNull();
    if (planted.isNotEmpty || worked.isNotEmpty || observed != null) {
      throw const GardenException(GardenProblem.hasHistory);
    }
    final tasks = db.gardenTasks;
    if (await (db.select(tasks)
              ..where((t) => t.bedId.equals(bedId))
              ..limit(1))
            .getSingleOrNull() !=
        null) {
      throw const GardenException(GardenProblem.taskUsesBed);
    }
    await (db.delete(db.beds)..where((t) => t.id.equals(bedId))).go();
    final otherLayouts = await (db.select(
      db.beds,
    )..where((t) => t.placeId.equals(bed.placeId))).get();
    if (otherLayouts.isEmpty) {
      await (db.delete(db.places)..where((t) => t.id.equals(bed.placeId))).go();
    }
  });

  Future<int> sow({
    required int bedId,
    required String? cropId,
    required String? customName,
    required String variety,
    required String day,
  }) => db.transaction(() async {
    if (!isValidDay(day)) {
      throw const GardenException(GardenProblem.invalidDate);
    }
    final custom = customName?.trim();
    if ((cropId == null) == (custom == null || custom.isEmpty) ||
        (cropId != null && cropId.trim().isEmpty)) {
      throw const GardenException(GardenProblem.invalidName);
    }
    final bed = await (db.select(
      db.beds,
    )..where((t) => t.id.equals(bedId))).getSingle();
    final earlier = await (db.select(
      db.plantings,
    )..where((t) => t.bedId.equals(bedId))).get();
    if (earlier.any(
      (planting) =>
          planting.endDay == null || planting.endDay!.compareTo(day) > 0,
    )) {
      throw const GardenException(GardenProblem.placeOccupied);
    }
    final plantingId = await db
        .into(db.plantings)
        .insert(
          PlantingsCompanion.insert(
            bedId: bedId,
            cropId: Value(cropId),
            customName: Value(cropId == null ? custom : null),
            variety: variety.trim(),
            startDay: day,
          ),
        );
    final season = await _season(bed.seasonId);
    final plot = await (db.select(
      db.plots,
    )..where((p) => p.id.equals(season.plotId))).getSingle();
    await saveJob(
      seasonId: bed.seasonId,
      kind: plot.ornamental ? WorkKind.plant : WorkKind.sow,
      day: day,
      note: '',
      bedIds: [bedId],
    );
    await selectSeason(bed.seasonId);
    return plantingId;
  });

  Future<void> finishPlanting(int plantingId, String day) =>
      db.transaction(() async {
        final planting = await _planting(plantingId);
        final harvests = await (db.select(
          db.harvests,
        )..where((t) => t.plantingId.equals(plantingId))).get();
        if (!isValidDay(day) ||
            planting.endDay != null ||
            day.compareTo(planting.startDay) < 0 ||
            harvests.any((harvest) => day.compareTo(harvest.day) < 0)) {
          throw const GardenException(GardenProblem.invalidDate);
        }
        await (db.update(db.plantings)..where((t) => t.id.equals(plantingId)))
            .write(PlantingsCompanion(endDay: Value(day)));
      });

  Future<int> saveJob({
    required int seasonId,
    required WorkKind kind,
    required String day,
    required String note,
    required List<int> bedIds,
    int? jobId,
    List<int> removedPhotoIds = const [],
    List<Uint8List> newPhotos = const [],
  }) => db.transaction(() async {
    final trimmed = note.trim();
    final targets = bedIds.toSet();
    final seasonBeds = (await (db.select(
      db.beds,
    )..where((t) => t.seasonId.equals(seasonId))).get()).map((bed) => bed.id);
    if (!isValidDay(day)) {
      throw const GardenException(GardenProblem.invalidDate);
    }
    if ((kind == WorkKind.custom && trimmed.isEmpty) ||
        targets.isEmpty ||
        !targets.every(seasonBeds.contains)) {
      throw const GardenException(GardenProblem.invalidJob);
    }
    final int id;
    if (jobId == null) {
      id = await db
          .into(db.jobs)
          .insert(
            JobsCompanion.insert(
              seasonId: seasonId,
              kind: kind,
              day: day,
              note: trimmed,
            ),
          );
    } else {
      final updated =
          await (db.update(
                db.jobs,
              )..where((t) => t.id.equals(jobId) & t.seasonId.equals(seasonId)))
              .write(
                JobsCompanion(
                  kind: Value(kind),
                  day: Value(day),
                  note: Value(trimmed),
                ),
              );
      if (updated != 1) throw const GardenException(GardenProblem.invalidJob);
      id = jobId;
      await (db.delete(db.jobTargets)..where((t) => t.jobId.equals(id))).go();
    }
    for (final bedId in targets) {
      await db
          .into(db.jobTargets)
          .insert(JobTargetsCompanion.insert(jobId: id, bedId: bedId));
    }
    if (removedPhotoIds.isNotEmpty || newPhotos.isNotEmpty) {
      await _saveJobPhotos(id, removedPhotoIds, newPhotos);
    }
    return id;
  });

  Future<Uint8List?> loadJobPhoto(int id) async => (await (db.select(
    db.jobPhotos,
  )..where((t) => t.id.equals(id))).getSingleOrNull())?.jpeg;

  Future<void> _saveJobPhotos(
    int jobId,
    List<int> removed,
    List<Uint8List> added,
  ) async {
    final photos = db.jobPhotos;
    if (removed.isNotEmpty) {
      await (db.delete(
        photos,
      )..where((t) => t.jobId.equals(jobId) & t.id.isIn(removed))).go();
    }
    final count = photos.id.count();
    final countQuery = db.selectOnly(photos)
      ..addColumns([count])
      ..where(photos.jobId.equals(jobId));
    final existing = (await countQuery.getSingle()).read(count)!;
    await _validateNewPhotos(existing, added);
    for (final jpeg in added) {
      await db
          .into(photos)
          .insert(JobPhotosCompanion.insert(jobId: jobId, jpeg: jpeg));
    }
  }

  Future<int> gardenPhotoBytes() async {
    final total = await db
        .customSelect(
          'SELECT COALESCE((SELECT SUM(length(jpeg)) FROM job_photos), 0) + '
          'COALESCE((SELECT SUM(length(jpeg)) FROM observation_photos), 0) AS bytes',
        )
        .getSingle();
    return total.read<int>('bytes');
  }

  Future<void> _validateNewPhotos(int existing, List<Uint8List> added) async {
    if (!added.every(validJournalPhoto)) {
      throw const GardenException(GardenProblem.invalidPhoto);
    }
    final addedBytes = added.fold(0, (total, bytes) => total + bytes.length);
    if (existing + added.length > maxPhotosPerJob ||
        await gardenPhotoBytes() + addedBytes > maxJournalPhotoTotalBytes) {
      throw const GardenException(GardenProblem.photoLimit);
    }
  }

  Future<Uint8List?> loadObservationPhoto(int id) async => (await (db.select(
    db.observationPhotos,
  )..where((t) => t.id.equals(id))).getSingleOrNull())?.jpeg;

  Future<void> saveObservation({
    int? observationId,
    required int bedId,
    int? plantingId,
    required String day,
    required ObservationKind kind,
    required String note,
    List<int> removedPhotoIds = const [],
    List<Uint8List> newPhotos = const [],
  }) => db.transaction(() async {
    if (!isValidDay(day)) {
      throw const GardenException(GardenProblem.invalidDate);
    }
    if (plantingId != null) {
      final plant = await _planting(plantingId);
      if (plant.bedId != bedId || plant.startDay.compareTo(day) > 0) {
        throw const GardenException(GardenProblem.invalidObservation);
      }
    }
    final entries = db.observations;
    final values = ObservationsCompanion.insert(
      bedId: bedId,
      plantingId: Value(plantingId),
      day: day,
      kind: kind,
      note: note.trim(),
    );
    final int id;
    if (observationId == null) {
      id = await db.into(entries).insert(values);
    } else {
      id = observationId;
      final updated = await (db.update(
        entries,
      )..where((t) => t.id.equals(id) & t.bedId.equals(bedId))).write(values);
      if (updated != 1) {
        throw const GardenException(GardenProblem.invalidObservation);
      }
    }
    final photos = db.observationPhotos;
    if (removedPhotoIds.isNotEmpty) {
      await (db.delete(photos)..where(
            (t) => t.observationId.equals(id) & t.id.isIn(removedPhotoIds),
          ))
          .go();
    }
    final count = photos.id.count();
    final countQuery = db.selectOnly(photos)
      ..addColumns([count])
      ..where(photos.observationId.equals(id));
    final existing = (await countQuery.getSingle()).read(count)!;
    if (kind == ObservationKind.note &&
        note.trim().isEmpty &&
        existing + newPhotos.length == 0) {
      throw const GardenException(GardenProblem.invalidObservation);
    }
    if (newPhotos.isEmpty) return;
    await _validateNewPhotos(existing, newPhotos);
    for (final photo in newPhotos) {
      await db
          .into(photos)
          .insert(
            ObservationPhotosCompanion.insert(observationId: id, jpeg: photo),
          );
    }
  });

  Future<void> deleteObservation(int id) =>
      (db.delete(db.observations)..where((t) => t.id.equals(id))).go();

  Future<void> saveSeedLot({
    int? lotId,
    required String? cropId,
    required String? customName,
    required String variety,
    required int? purchaseYear,
    required SeedStock stock,
    required String note,
  }) async {
    final crop = cropId?.trim();
    final name = customName?.trim();
    if (crop == null
        ? name == null || name.isEmpty
        : crop.isEmpty || name != null) {
      throw const GardenException(GardenProblem.invalidName);
    }
    if (purchaseYear != null && (purchaseYear < 1000 || purchaseYear > 9999)) {
      throw const GardenException(GardenProblem.invalidPurchaseYear);
    }
    final lots = db.seedLots;
    final values = SeedLotsCompanion.insert(
      cropId: Value(crop),
      customName: Value(name),
      variety: variety.trim(),
      purchaseYear: Value(purchaseYear),
      stock: stock,
      note: note.trim(),
    );
    if (lotId == null) {
      await db.into(lots).insert(values);
    } else if (await (db.update(
          lots,
        )..where((lot) => lot.id.equals(lotId))).write(values) !=
        1) {
      throw const GardenException(GardenProblem.invalidName);
    }
  }

  Future<void> deleteSeedLot(int id) =>
      (db.delete(db.seedLots)..where((lot) => lot.id.equals(id))).go();

  Future<void> saveTask({
    int? taskId,
    required int seasonId,
    required int bedId,
    required WorkKind kind,
    required String day,
    required String note,
    int? reminderMinute,
    int? repeatEvery,
    String? repeatUntil,
  }) => db.transaction(() async {
    if (!isValidDay(day)) {
      throw const GardenException(GardenProblem.invalidDate);
    }
    if (repeatEvery != null || repeatUntil != null) {
      if (taskId != null ||
          repeatEvery == null ||
          repeatEvery < 1 ||
          repeatEvery > 90 ||
          !isValidDay(repeatUntil) ||
          repeatUntil!.compareTo(dayKey(shiftDay(parseDay(day), repeatEvery))) <
              0 ||
          repeatUntil.compareTo(dayKey(shiftDay(parseDay(day), 365))) > 0) {
        throw const GardenException(GardenProblem.invalidSeries);
      }
    }
    final bed =
        await (db.select(db.beds)
              ..where((b) => b.id.equals(bedId) & b.seasonId.equals(seasonId)))
            .getSingleOrNull();
    if (bed == null ||
        (kind == WorkKind.custom && note.trim().isEmpty) ||
        (reminderMinute != null &&
            (reminderMinute < 0 || reminderMinute >= 1440))) {
      throw const GardenException(GardenProblem.invalidJob);
    }
    final values = GardenTasksCompanion.insert(
      bedId: bedId,
      kind: kind,
      day: day,
      note: note.trim(),
      reminderMinute: Value(reminderMinute),
    );
    final tasks = db.gardenTasks;
    if (taskId == null) {
      final id = await db.into(tasks).insert(values);
      if (repeatEvery != null) {
        final series = Value(id);
        await (db.update(tasks)..where((t) => t.id.equals(id))).write(
          GardenTasksCompanion(repeatGroup: series),
        );
        var next = shiftDay(parseDay(day), repeatEvery);
        while (dayKey(next).compareTo(repeatUntil!) <= 0) {
          await db
              .into(tasks)
              .insert(
                values.copyWith(day: Value(dayKey(next)), repeatGroup: series),
              );
          next = shiftDay(next, repeatEvery);
        }
      }
    } else {
      final current = await (db.select(
        tasks,
      )..where((t) => t.id.equals(taskId))).getSingle();
      final layout = await (db.select(
        db.beds,
      )..where((b) => b.id.equals(current.bedId))).getSingle();
      if (current.completedDay != null || layout.seasonId != seasonId) {
        throw const GardenException(GardenProblem.invalidJob);
      }
      if (current.repeatGroup case final group? when current.day != day) {
        final duplicate =
            await (db.select(tasks)
                  ..where(
                    (t) => t.repeatGroup.equals(group) & t.day.equals(day),
                  )
                  ..limit(1))
                .getSingleOrNull();
        if (duplicate != null) {
          throw const GardenException(GardenProblem.repeatDayTaken);
        }
      }
      await (db.update(tasks)..where((t) => t.id.equals(taskId))).write(values);
    }
  });

  Future<void> completeTask(int id, String day) => db.transaction(() async {
    final tasks = db.gardenTasks;
    final query = db.select(tasks)..where((t) => t.id.equals(id));
    final task = await query.getSingleOrNull();
    if (task == null || task.completedDay != null) return;
    final bed = await (db.select(
      db.beds,
    )..where((t) => t.id.equals(task.bedId))).getSingle();
    await saveJob(
      seasonId: bed.seasonId,
      kind: task.kind,
      day: day,
      note: task.note,
      bedIds: [task.bedId],
    );
    await (db.update(tasks)..where((t) => t.id.equals(id))).write(
      GardenTasksCompanion(completedDay: Value(day)),
    );
  });

  Future<void> deleteTask(int id) =>
      (db.delete(db.gardenTasks)..where((t) => t.id.equals(id))).go();

  Future<void> stopTaskSeries(int id) => db.transaction(() async {
    final tasks = db.gardenTasks;
    final task = await (db.select(
      tasks,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    final group = task?.repeatGroup;
    if (task == null || group == null || task.completedDay != null) return;
    await (db.delete(tasks)..where(
          (t) =>
              t.repeatGroup.equals(group) &
              t.day.isBiggerOrEqualValue(task.day) &
              t.completedDay.isNull(),
        ))
        .go();
  });

  Future<void> deleteJob(int jobId) =>
      (db.delete(db.jobs)..where((t) => t.id.equals(jobId))).go();

  Future<int> recordHarvest({
    required int plantingId,
    required String day,
    required double amount,
    required HarvestUnit unit,
    required double? moisture,
    required String note,
  }) => db.transaction(() async {
    final planting = await _planting(plantingId);
    if (!isValidDay(day)) {
      throw const GardenException(GardenProblem.invalidDate);
    }
    if (day.compareTo(planting.startDay) < 0 ||
        (planting.endDay != null && day.compareTo(planting.endDay!) > 0) ||
        !validHarvestAmount(amount, unit) ||
        !validMoisture(moisture, planting.cropId)) {
      throw const GardenException(GardenProblem.invalidHarvest);
    }
    return db
        .into(db.harvests)
        .insert(
          HarvestsCompanion.insert(
            plantingId: plantingId,
            day: day,
            amount: amount,
            unit: unit,
            moisture: Value(moisture),
            note: note.trim(),
          ),
        );
  });

  Future<Season> _season(int id) =>
      (db.select(db.seasons)..where((t) => t.id.equals(id))).getSingle();

  Future<Planting> _planting(int id) =>
      (db.select(db.plantings)..where((t) => t.id.equals(id))).getSingle();

  String _requireName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw const GardenException(GardenProblem.invalidName);
    return trimmed;
  }

  void _requireGrid(int columns, int rows, int cellCm) {
    if (!validPlotSize(columns, rows, cellCm)) {
      throw const GardenException(GardenProblem.invalidPlotSize);
    }
  }

  void _requireYear(int year) {
    if (year < 1900 || year > 2200) {
      throw const GardenException(GardenProblem.invalidDate);
    }
  }
}

bool validHarvestAmount(double amount, HarvestUnit unit) =>
    amount.isFinite &&
    amount > 0 &&
    (unit != HarvestUnit.pcs || amount == amount.truncateToDouble());

bool validMoisture(double? moisture, String? cropId) =>
    moisture == null ||
    (moisture.isFinite &&
        moisture >= 0 &&
        moisture <= 100 &&
        tracksGrainMoisture(cropId));
