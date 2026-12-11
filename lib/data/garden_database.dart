// Drift schema of the user's garden data: plots, harvest-year seasons, stable
// places, per-season bed layouts, plantings, jobs with their target beds,
// harvests and app preferences. SQL table and column names are the keys of
// the JSON backup.
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';

part 'garden_database.g.dart';

enum WorkKind { sow, plant, water, weed, feed, prune, custom }

enum HarvestUnit { g, kg, pcs }

enum GardenPalette { spring, summer, autumn }

enum BrightnessMode { system, light, dark }

const defaultGridColumns = 12;
const defaultGridRows = 12;
const defaultCellCm = 50;
const maxGridCells = 200;
const maxCellCm = 10000;

class Plots extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name =>
      text().check(const CustomExpression<bool>('length(trim(name)) > 0'))();
  BoolColumn get ornamental => boolean().withDefault(const Constant(false))();
  @JsonKey('grid_columns')
  IntColumn get gridColumns => integer()
      .named('grid_columns')
      .withDefault(const Constant(defaultGridColumns))
      .check(
        const CustomExpression<bool>(
          'grid_columns BETWEEN 1 AND $maxGridCells',
        ),
      )();
  @JsonKey('grid_rows')
  IntColumn get gridRows => integer()
      .named('grid_rows')
      .withDefault(const Constant(defaultGridRows))
      .check(
        const CustomExpression<bool>('grid_rows BETWEEN 1 AND $maxGridCells'),
      )();
  @JsonKey('cell_cm')
  IntColumn get cellCm => integer()
      .named('cell_cm')
      .withDefault(const Constant(defaultCellCm))
      .check(
        const CustomExpression<bool>('cell_cm BETWEEN 1 AND $maxCellCm'),
      )();
}

class Seasons extends Table {
  IntColumn get id => integer().autoIncrement()();
  @JsonKey('plot')
  IntColumn get plotId => integer().named('plot').references(Plots, #id)();
  @JsonKey('year')
  IntColumn get harvestYear => integer()
      .named('year')
      .check(const CustomExpression<bool>('year BETWEEN 1900 AND 2200'))();

  @override
  List<Set<Column>> get uniqueKeys => [
    {plotId, harvestYear},
  ];
}

class Places extends Table {
  IntColumn get id => integer().autoIncrement()();
  @JsonKey('plot')
  IntColumn get plotId => integer().named('plot').references(Plots, #id)();
}

@DataClassName('Bed')
class Beds extends Table {
  IntColumn get id => integer().autoIncrement()();
  @JsonKey('season')
  IntColumn get seasonId =>
      integer().named('season').references(Seasons, #id)();
  @JsonKey('place')
  IntColumn get placeId => integer().named('place').references(Places, #id)();
  TextColumn get name =>
      text().check(const CustomExpression<bool>('length(trim(name)) > 0'))();
  IntColumn get x => integer().check(const CustomExpression<bool>('x >= 0'))();
  IntColumn get y => integer().check(const CustomExpression<bool>('y >= 0'))();
  @JsonKey('w')
  IntColumn get width =>
      integer().named('w').check(const CustomExpression<bool>('w > 0'))();
  @JsonKey('h')
  IntColumn get height =>
      integer().named('h').check(const CustomExpression<bool>('h > 0'))();

  @override
  List<Set<Column>> get uniqueKeys => [
    {seasonId, placeId},
  ];
}

@DataClassName('Planting')
class Plantings extends Table {
  @override
  String get tableName => 'plants';

  IntColumn get id => integer().autoIncrement()();
  @JsonKey('bed')
  IntColumn get bedId => integer().named('bed').references(Beds, #id)();
  @JsonKey('crop')
  TextColumn get cropId => text().named('crop').nullable()();
  @JsonKey('custom')
  TextColumn get customName => text()
      .named('custom')
      .nullable()
      .check(
        const CustomExpression<bool>('(crop IS NULL) <> (custom IS NULL)'),
      )();
  TextColumn get variety => text()();
  @JsonKey('start')
  TextColumn get startDay => text().named('start')();
  @JsonKey('end')
  TextColumn get endDay => text()
      .named('end')
      .nullable()
      .check(const CustomExpression<bool>('"end" IS NULL OR "end" >= start'))();
}

class Jobs extends Table {
  IntColumn get id => integer().autoIncrement()();
  @JsonKey('season')
  IntColumn get seasonId =>
      integer().named('season').references(Seasons, #id)();
  TextColumn get kind => textEnum<WorkKind>()();
  TextColumn get day => text()();
  TextColumn get note => text()();
}

@DataClassName('JobTarget')
class JobTargets extends Table {
  @override
  String get tableName => 'targets';

  @JsonKey('job')
  IntColumn get jobId => integer()
      .named('job')
      .references(Jobs, #id, onDelete: KeyAction.cascade)();
  @JsonKey('bed')
  IntColumn get bedId => integer().named('bed').references(Beds, #id)();

  @override
  Set<Column> get primaryKey => {jobId, bedId};
}

class GardenTasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  @JsonKey('bed')
  IntColumn get bedId => integer().named('bed').references(Beds, #id)();
  TextColumn get kind => textEnum<WorkKind>()();
  TextColumn get day => text()();
  TextColumn get note => text()();
  @JsonKey('reminder_minute')
  IntColumn get reminderMinute => integer().nullable().check(
    const CustomExpression<bool>('reminder_minute BETWEEN 0 AND 1439'),
  )();
  @JsonKey('repeat_group')
  IntColumn get repeatGroup => integer().nullable()();
  @JsonKey('completed_day')
  TextColumn get completedDay => text().nullable()();
}

@DataClassName('JobPhoto')
class JobPhotos extends Table {
  IntColumn get id => integer().autoIncrement()();
  @JsonKey('job')
  IntColumn get jobId => integer()
      .named('job')
      .references(Jobs, #id, onDelete: KeyAction.cascade)();
  BlobColumn get jpeg => blob()();
}

enum ObservationKind { buds, flowering, frost, pests, note }

class Observations extends Table {
  IntColumn get id => integer().autoIncrement()();
  @JsonKey('bed')
  IntColumn get bedId => integer().named('bed').references(Beds, #id)();
  @JsonKey('plant')
  IntColumn get plantingId =>
      integer().named('plant').nullable().references(Plantings, #id)();
  TextColumn get day => text()();
  TextColumn get kind => textEnum<ObservationKind>()();
  TextColumn get note => text()();
}

@DataClassName('ObservationPhoto')
class ObservationPhotos extends Table {
  IntColumn get id => integer().autoIncrement()();
  @JsonKey('observation')
  IntColumn get observationId => integer()
      .named('observation')
      .references(Observations, #id, onDelete: KeyAction.cascade)();
  BlobColumn get jpeg => blob()();
}

enum SeedStock { inStock, low, out }

@DataClassName('SeedLot')
class SeedLots extends Table {
  IntColumn get id => integer().autoIncrement()();
  @JsonKey('crop')
  TextColumn get cropId => text().named('crop').nullable()();
  @JsonKey('custom_name')
  TextColumn get customName => text().nullable()();
  TextColumn get variety => text()();
  @JsonKey('purchase_year')
  IntColumn get purchaseYear => integer().nullable().check(
    const CustomExpression<bool>('purchase_year BETWEEN 1000 AND 9999'),
  )();
  TextColumn get stock => textEnum<SeedStock>()();
  TextColumn get note => text()();

  @override
  List<String> get customConstraints => [
    'CHECK ((crop IS NOT NULL AND length(trim(crop)) > 0 AND custom_name IS NULL) OR '
        '(crop IS NULL AND custom_name IS NOT NULL AND length(trim(custom_name)) > 0))',
  ];
}

class Harvests extends Table {
  IntColumn get id => integer().autoIncrement()();
  @JsonKey('plant')
  IntColumn get plantingId =>
      integer().named('plant').references(Plantings, #id)();
  TextColumn get day => text()();
  RealColumn get amount =>
      real().check(const CustomExpression<bool>('amount > 0'))();
  TextColumn get unit => textEnum<HarvestUnit>()();
  RealColumn get moisture => real().nullable().check(
    const CustomExpression<bool>(
      'moisture IS NULL OR moisture BETWEEN 0 AND 100',
    ),
  )();
  TextColumn get note => text()();
}

class Preferences extends Table {
  IntColumn get id => integer().check(const CustomExpression<bool>('id = 1'))();
  @JsonKey('season')
  IntColumn get seasonId =>
      integer().named('season').nullable().references(Seasons, #id)();
  TextColumn get language => text().nullable().check(
    const CustomExpression<bool>(
      'language IS NULL OR language IN (\'en\', \'pl\')',
    ),
  )();

  TextColumn get palette => textEnum<GardenPalette>().nullable()();
  TextColumn get brightness => textEnum<BrightnessMode>().withDefault(
    Constant(BrightnessMode.system.name),
  )();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    Plots,
    Seasons,
    Places,
    Beds,
    Plantings,
    Jobs,
    JobTargets,
    GardenTasks,
    JobPhotos,
    Observations,
    ObservationPhotos,
    SeedLots,
    Harvests,
    Preferences,
  ],
)
class GardenDatabase extends _$GardenDatabase {
  GardenDatabase(super.executor);

  factory GardenDatabase.onDevice() => GardenDatabase(
    LazyDatabase(() async {
      final directory = await getApplicationSupportDirectory();
      return NativeDatabase.createInBackground(
        File('${directory.path}/garden.sqlite'),
      );
    }),
  );

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
      await into(preferences)
          .insert(PreferencesCompanion.insert(id: const Value(1)));
    },
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.addColumn(plots, plots.gridColumns);
        await migrator.addColumn(plots, plots.gridRows);
        await migrator.addColumn(plots, plots.cellCm);
        await migrator.addColumn(preferences, preferences.palette);
        await migrator.addColumn(preferences, preferences.brightness);
      }
      if (from < 3) {
        await migrator.addColumn(plots, plots.ornamental);
        await migrator.createTable(gardenTasks);
        await migrator.createTable(jobPhotos);
      }
      if (from < 4) {
        if (from == 3) {
          await migrator.addColumn(gardenTasks, gardenTasks.repeatGroup);
        }
        await migrator.createTable(observations);
        await migrator.createTable(observationPhotos);
      }
      if (from < 5) await migrator.createTable(seedLots);
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );

  List<TableInfo<Table, Object?>> get backupTables => [
    plots,
    seasons,
    places,
    beds,
    plantings,
    jobs,
    jobTargets,
    gardenTasks,
    jobPhotos,
    observations,
    observationPhotos,
    seedLots,
    harvests,
    preferences,
  ];
}
