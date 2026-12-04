// Pure summary of the selected season for the overview tab: harvest windows
// of active plantings, days since the last sowing per place, the season's
// work, guide sowing windows open this month per crop and crop notes.
import '../../data/calendar_day.dart';
import '../../data/garden_database.dart';
import '../../data/garden_snapshot.dart';
import '../../guide/crop_guide.dart';
import 'overview_content.dart';

enum HarvestWindow { open, upcoming, noGuideMonths, customCrop }

class HarvestOutlook {
  const HarvestOutlook({
    required this.planting,
    required this.bed,
    required this.crop,
    required this.daysSinceSowing,
    required this.window,
    required this.facts,
    required this.nextWindow,
    required this.harvestCount,
  });

  final Planting planting;
  final Bed bed;
  final CropProfile? crop;
  final int daysSinceSowing;
  final HarvestWindow window;
  final List<CropFact> facts;
  final DateTime? nextWindow;
  final int harvestCount;

  bool get mayBeReady => window == HarvestWindow.open;
}

class SowingAge {
  const SowingAge({
    required this.bed,
    required this.active,
    required this.lastSowingDay,
    required this.daysSinceSowing,
  });

  final Bed bed;
  final Planting? active;
  final String? lastSowingDay;
  final int? daysSinceSowing;
}

class CropSowing {
  const CropSowing({
    required this.crop,
    required this.facts,
    required this.months,
    required this.growing,
  });

  final CropProfile crop;
  final List<CropFact> facts;
  final List<int> months;
  final bool growing;
}

class CropNotes {
  const CropNotes({required this.crop, required this.content});

  final CropProfile crop;
  final CropNotesContent content;
}

class OverviewModel {
  const OverviewModel({
    required this.today,
    required this.hasPlot,
    required this.bedCount,
    required this.ready,
    required this.growing,
    required this.sowings,
    required this.jobs,
    required this.sowingNow,
    required this.cropNotes,
  });

  final String today;
  final bool hasPlot;
  final int bedCount;
  final List<HarvestOutlook> ready;
  final List<HarvestOutlook> growing;
  final List<SowingAge> sowings;
  final List<Job> jobs;
  final List<CropSowing> sowingNow;
  final List<CropNotes> cropNotes;

  int get growingCount => ready.length + growing.length;
  List<SowingAge> get freePlaces =>
      sowings.where((item) => item.active == null).toList();
  Job? get lastJob => jobs.firstOrNull;
}

int daysBetween(String from, String to) =>
    _utcDay(to).difference(_utcDay(from)).inDays;

DateTime _utcDay(String day) {
  final parsed = parseDay(day);
  return DateTime.utc(parsed.year, parsed.month, parsed.day);
}

int _previousMonth(int month) => month == 1 ? 12 : month - 1;

bool harvestWindowOpen(List<int> months, String sownDay, String today) {
  final set = months.toSet();
  final now = _utcDay(today);
  if (!set.contains(now.month)) return false;
  final sown = _utcDay(sownDay);
  if (set.length == 12) return !sown.isAfter(now);
  var month = now.month;
  var year = now.year;
  while (set.contains(_previousMonth(month))) {
    if (month == 1) year--;
    month = _previousMonth(month);
  }
  return sown.isBefore(DateTime.utc(year, month));
}

List<int> monthRun(Iterable<int> months, int month) {
  final set = months.toSet();
  if (!set.contains(month)) return const [];
  if (set.length == 12) return [for (var m = 1; m <= 12; m++) m];
  var start = month;
  while (set.contains(_previousMonth(start))) {
    start = _previousMonth(start);
  }
  return [for (var m = start; set.contains(m); m = m % 12 + 1) m];
}

DateTime? nextWindowStart(List<int> months, String today) {
  final set = months.toSet();
  if (set.isEmpty || set.length == 12) return null;
  final now = _utcDay(today);
  for (var offset = 1; offset <= 12; offset++) {
    final start = DateTime.utc(now.year, now.month + offset);
    if (set.contains(start.month) &&
        !set.contains(_previousMonth(start.month))) {
      return start;
    }
  }
  return null;
}

OverviewModel buildOverview(
  GardenSnapshot snapshot,
  CropGuide guide,
  String today,
) {
  final seasonId = snapshot.selectedSeason?.id;
  final beds = snapshot.currentBeds;
  final month = _utcDay(today).month;

  final harvest = <HarvestOutlook>[];
  for (final bed in beds) {
    final planting = snapshot.activePlanting(bed.id);
    if (planting == null) continue;
    harvest.add(_outlook(snapshot, guide, bed, planting, today));
  }
  final ready = harvest.where((item) => item.mayBeReady).toList()
    ..sort(_byOldestSowing);
  final growing = harvest.where((item) => !item.mayBeReady).toList()
    ..sort(_byLatestSowing);

  final sowings = [for (final bed in beds) _sowingAge(snapshot, bed, today)]
    ..sort(_bySowing);

  final growingIds = {
    for (final item in harvest)
      if (item.crop != null) item.crop!.id,
  };
  final growingCrops = [
    for (final crop in guide.crops)
      if (growingIds.contains(crop.id)) crop,
  ];
  final otherCrops = [
    for (final crop in guide.crops)
      if (!growingIds.contains(crop.id) && crop.isVerified) crop,
  ];
  final sowingNow = [
    for (final (crops, growing) in [(growingCrops, true), (otherCrops, false)])
      for (final crop in crops)
        if ([
              ...crop.factsOf(FactTopic.sowing),
              ...crop.factsOf(FactTopic.coverSowing),
            ].where((fact) => fact.months.contains(month)).toList()
            case final facts when facts.isNotEmpty)
          CropSowing(
            crop: crop,
            facts: facts,
            months: monthRun(facts.expand((fact) => fact.months), month),
            growing: growing,
          ),
  ];

  final cropNotes = [
    for (final crop in growingCrops)
      if (cropNotesContent(crop) case final content when !content.isEmpty)
        CropNotes(crop: crop, content: content),
  ];

  return OverviewModel(
    today: today,
    hasPlot: snapshot.selectedPlot != null,
    bedCount: beds.length,
    ready: ready,
    growing: growing,
    sowings: sowings,
    jobs: snapshot.jobsOfSeason(seasonId),
    sowingNow: sowingNow,
    cropNotes: cropNotes,
  );
}

HarvestOutlook _outlook(
  GardenSnapshot snapshot,
  CropGuide guide,
  Bed bed,
  Planting planting,
  String today,
) {
  final crop = planting.cropId == null ? null : guide.byId(planting.cropId!);
  final windows = [
    for (final fact in crop?.factsOf(FactTopic.harvest) ?? <CropFact>[])
      if (fact.months.isNotEmpty) fact,
  ];
  final open = [
    for (final fact in windows)
      if (harvestWindowOpen(fact.months, planting.startDay, today)) fact,
  ];
  DateTime? next;
  final upcoming = <CropFact>[];
  for (final fact in windows) {
    final start = nextWindowStart(fact.months, today);
    if (start == null) continue;
    if (next == null || start.isBefore(next)) {
      next = start;
      upcoming
        ..clear()
        ..add(fact);
    } else if (start == next) {
      upcoming.add(fact);
    }
  }
  final window = crop == null
      ? HarvestWindow.customCrop
      : open.isNotEmpty
      ? HarvestWindow.open
      : upcoming.isNotEmpty
      ? HarvestWindow.upcoming
      : HarvestWindow.noGuideMonths;
  return HarvestOutlook(
    planting: planting,
    bed: bed,
    crop: crop,
    daysSinceSowing: daysBetween(planting.startDay, today),
    window: window,
    nextWindow: next,
    facts: switch (window) {
      HarvestWindow.open => open,
      HarvestWindow.upcoming => upcoming,
      _ => const [],
    },
    harvestCount: snapshot.harvestsOfPlanting(planting.id).length,
  );
}

SowingAge _sowingAge(GardenSnapshot snapshot, Bed bed, String today) {
  final days = [
    for (final planting in snapshot.plantingsOfBed(bed.id)) planting.startDay,
    for (final job in snapshot.jobsOfBed(bed.id))
      if (job.kind == WorkKind.sow) job.day,
  ]..sort();
  final last = days.lastOrNull;
  return SowingAge(
    bed: bed,
    active: snapshot.activePlanting(bed.id),
    lastSowingDay: last,
    daysSinceSowing: last == null ? null : daysBetween(last, today),
  );
}

int _byOldestSowing(HarvestOutlook a, HarvestOutlook b) {
  final byDays = b.daysSinceSowing.compareTo(a.daysSinceSowing);
  return byDays != 0 ? byDays : a.bed.name.compareTo(b.bed.name);
}

int _byLatestSowing(HarvestOutlook a, HarvestOutlook b) {
  final byDays = a.daysSinceSowing.compareTo(b.daysSinceSowing);
  return byDays != 0 ? byDays : a.bed.name.compareTo(b.bed.name);
}

int _bySowing(SowingAge a, SowingAge b) {
  final aDay = a.lastSowingDay;
  final bDay = b.lastSowingDay;
  if (aDay == null || bDay == null) {
    if (aDay != bDay) return aDay == null ? 1 : -1;
    return a.bed.name.compareTo(b.bed.name);
  }
  final byDay = bDay.compareTo(aDay);
  return byDay != 0 ? byDay : a.bed.name.compareTo(b.bed.name);
}
