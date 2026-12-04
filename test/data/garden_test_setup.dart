// Shared fixture for data tests: an in-memory garden with one plot, season
// 2026 and two beds, "Przy płocie" and "Pole".
import 'package:drift/native.dart';
import 'package:pip_plot/data/garden_backup.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_repository.dart';
import 'package:pip_plot/data/grid.dart';

class GardenFixture {
  GardenFixture._(this.db, this.repository, this.backup);

  final GardenDatabase db;
  final GardenRepository repository;
  final GardenBackup backup;
  late final int season;
  late final int plot;
  late final int fenceBed;
  late final int fieldBed;

  static Future<GardenFixture> create() async {
    final db = GardenDatabase(NativeDatabase.memory());
    final fixture = GardenFixture._(db, GardenRepository(db), GardenBackup(db));
    fixture.season = await fixture.repository.addPlot('Za domem', 2026);
    fixture.plot = (await fixture.repository.loadSnapshot()).selectedPlot!.id;
    fixture.fenceBed = await fixture.repository.saveBed(
      seasonId: fixture.season,
      name: 'Przy płocie',
      rect: const GridRect(0, 0, 3, 2),
    );
    fixture.fieldBed = await fixture.repository.saveBed(
      seasonId: fixture.season,
      name: 'Pole',
      rect: const GridRect(3, 0, 3, 2),
    );
    return fixture;
  }

  Future<int> sow(int bed, String? crop, String day, {String? custom}) =>
      repository.sow(
        bedId: bed,
        cropId: crop,
        customName: custom,
        variety: '',
        day: day,
      );

  Future<int> harvest(
    int planting,
    String day,
    double amount,
    HarvestUnit unit, {
    double? moisture,
  }) => repository.recordHarvest(
    plantingId: planting,
    day: day,
    amount: amount,
    unit: unit,
    moisture: moisture,
    note: '',
  );
}
