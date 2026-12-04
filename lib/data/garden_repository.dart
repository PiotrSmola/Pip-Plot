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

class GardenRepository {
  GardenRepository(this.db);

  final GardenDatabase db;

  Future<GardenSnapshot> loadSnapshot() => db.transaction(() async {
    return GardenSnapshot(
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
  }) => db.transaction(() async {
    final trimmed = _requireName(name);
    _requireYear(harvestYear);
    _requireGrid(columns, rows, cellCm);
    final plotId = await db
        .into(db.plots)
        .insert(
          PlotsCompanion.insert(
            name: trimmed,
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
    for (final bed in layout) {
      await db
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
    if (planted.isNotEmpty || worked.isNotEmpty) {
      throw const GardenException(GardenProblem.hasHistory);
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
    await saveJob(
      seasonId: bed.seasonId,
      kind: WorkKind.sow,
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
    return id;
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
