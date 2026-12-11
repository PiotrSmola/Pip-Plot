// Immutable, indexed view of all garden data at one moment, with the lookups
// the screens need: selected season, beds of a season, active plantings and
// the history of a place across seasons; also which crops track grain
// moisture and which are harvested the year after sowing.
import 'garden_database.dart';
import 'grid.dart';

const grainMoistureCropIds = {'winter_wheat', 'spring_wheat'};

const nextYearHarvestCropIds = {'winter_wheat'};

bool tracksGrainMoisture(String? cropId) =>
    grainMoistureCropIds.contains(cropId);

bool harvestedNextYear(String? cropId) =>
    nextYearHarvestCropIds.contains(cropId);

extension BedGeometry on Bed {
  GridRect get rect => GridRect(x, y, width, height);
}

extension PlotGrid on Plot {
  bool contains(GridRect rect) => insideGrid(rect, gridColumns, gridRows);
}

class GardenSnapshot {
  GardenSnapshot({
    required this.plots,
    required this.seasons,
    required this.places,
    required this.beds,
    required this.plantings,
    required this.jobs,
    required this.jobTargets,
    required this.harvests,
    required this.preferences,
    this.tasks = const [],
    this.photoJobs = const {},
    this.observations = const [],
    this.observationPhotos = const {},
    this.seedLots = const [],
  }) : _plots = {for (final plot in plots) plot.id: plot},
       _seasons = {for (final season in seasons) season.id: season},
       _beds = {for (final bed in beds) bed.id: bed},
       _plantings = {for (final planting in plantings) planting.id: planting},
       _jobs = {for (final job in jobs) job.id: job};

  final List<Plot> plots;
  final List<Season> seasons;
  final List<Place> places;
  final List<Bed> beds;
  final List<Planting> plantings;
  final List<Job> jobs;
  final List<JobTarget> jobTargets;
  final List<Harvest> harvests;
  final Preference preferences;
  final List<GardenTask> tasks;
  final Map<int, int> photoJobs;
  final List<Observation> observations;
  final Map<int, int> observationPhotos;
  final List<SeedLot> seedLots;

  List<int> photoIdsOfObservation(int observationId) => [
    for (final entry in observationPhotos.entries)
      if (entry.value == observationId) entry.key,
  ];

  List<Observation> observationsOfPlace(int placeId) =>
      observations
          .where((entry) => bed(entry.bedId)?.placeId == placeId)
          .toList()
        ..sort((a, b) {
          final order = b.day.compareTo(a.day);
          return order != 0 ? order : b.id.compareTo(a.id);
        });

  List<int> photoIdsOf(int jobId) => [
    for (final entry in photoJobs.entries)
      if (entry.value == jobId) entry.key,
  ];

  final Map<int, Plot> _plots;
  final Map<int, Season> _seasons;
  final Map<int, Bed> _beds;
  final Map<int, Planting> _plantings;
  final Map<int, Job> _jobs;

  Plot? plot(int? id) => _plots[id];
  Season? season(int? id) => _seasons[id];
  Bed? bed(int? id) => _beds[id];
  Planting? planting(int? id) => _plantings[id];
  Job? job(int? id) => _jobs[id];

  Season? get selectedSeason => season(preferences.seasonId);
  Plot? get selectedPlot => plot(selectedSeason?.plotId);
  List<Bed> get currentBeds => bedsOfSeason(selectedSeason?.id);

  List<Season> seasonsOfPlot(int plotId) =>
      seasons.where((season) => season.plotId == plotId).toList()
        ..sort((a, b) => a.harvestYear.compareTo(b.harvestYear));

  Season? seasonOfYear(int plotId, int harvestYear) => seasons
      .where(
        (season) =>
            season.plotId == plotId && season.harvestYear == harvestYear,
      )
      .firstOrNull;

  List<Bed> bedsOfSeason(int? seasonId) =>
      beds.where((bed) => bed.seasonId == seasonId).toList();

  List<GardenTask> tasksOfSeason(int? seasonId) =>
      tasks.where((task) => bed(task.bedId)?.seasonId == seasonId).toList()
        ..sort((a, b) {
          final order = a.day.compareTo(b.day);
          return order != 0 ? order : a.id.compareTo(b.id);
        });

  List<Planting> plantingsOfBed(int bedId) =>
      plantings.where((planting) => planting.bedId == bedId).toList()
        ..sort(_byStart);

  Planting? activePlanting(int bedId) => plantings
      .where((planting) => planting.bedId == bedId && planting.endDay == null)
      .firstOrNull;

  List<Planting> plantingsOfSeason(int? seasonId) {
    final bedIds = bedsOfSeason(seasonId).map((bed) => bed.id).toSet();
    return plantings
        .where((planting) => bedIds.contains(planting.bedId))
        .toList();
  }

  List<Planting> placeHistory(int placeId) {
    final bedIds = beds
        .where((bed) => bed.placeId == placeId)
        .map((bed) => bed.id)
        .toSet();
    return plantings
        .where((planting) => bedIds.contains(planting.bedId))
        .toList()
      ..sort((a, b) => _byStart(b, a));
  }

  List<int> targetBedIds(int jobId) => [
    for (final target in jobTargets)
      if (target.jobId == jobId) target.bedId,
  ];

  List<Job> jobsOfSeason(int? seasonId) =>
      jobs.where((job) => job.seasonId == seasonId).toList()
        ..sort((a, b) => b.day.compareTo(a.day));

  List<Job> jobsOfBed(int bedId) {
    final jobIds = {
      for (final target in jobTargets)
        if (target.bedId == bedId) target.jobId,
    };
    return jobs.where((job) => jobIds.contains(job.id)).toList()
      ..sort((a, b) => b.day.compareTo(a.day));
  }

  List<Harvest> harvestsOfPlanting(int plantingId) =>
      harvests.where((harvest) => harvest.plantingId == plantingId).toList();

  List<Harvest> harvestsOfSeason(int? seasonId) {
    final plantingIds = plantingsOfSeason(seasonId)
        .map((planting) => planting.id)
        .toSet();
    return harvests
        .where((harvest) => plantingIds.contains(harvest.plantingId))
        .toList()
      ..sort((a, b) => b.day.compareTo(a.day));
  }

  bool hasHistory(int bedId) =>
      plantings.any((planting) => planting.bedId == bedId) ||
      jobTargets.any((target) => target.bedId == bedId) ||
      observations.any((entry) => entry.bedId == bedId);

  bool fits(int seasonId, GridRect rect, {int? exceptBedId}) =>
      (plot(season(seasonId)?.plotId)?.contains(rect) ?? false) &&
      !bedsOfSeason(seasonId)
          .any((bed) => bed.id != exceptBedId && cellsOverlap(bed.rect, rect));

  static int _byStart(Planting a, Planting b) {
    final byDay = a.startDay.compareTo(b.startDay);
    return byDay != 0 ? byDay : a.id.compareTo(b.id);
  }
}
