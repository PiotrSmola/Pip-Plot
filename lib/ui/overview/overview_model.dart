// Pure summary of the selected season for the overview tab: the guide harvest
// window that follows each active sowing, days since the last sowing per
// place, the season's work, guide sowing windows open this month per crop and
// crop notes.
import '../../data/calendar_day.dart';
import '../../data/garden_database.dart';
import '../../data/garden_snapshot.dart';
import '../../guide/crop_guide.dart';
import 'overview_content.dart';

enum HarvestWindow { open, upcoming, passed, noGuideMonths, customCrop }

typedef MonthSpan = ({DateTime start, DateTime end});

class HarvestOutlook {
  const HarvestOutlook({
    required this.planting,
    required this.bed,
    required this.crop,
    required this.daysSinceSowing,
    required this.window,
    required this.facts,
    required this.span,
    required this.harvestCount,
  });

  final Planting planting;
  final Bed bed;
  final CropProfile? crop;
  final int daysSinceSowing;
  final HarvestWindow window;
  final List<CropFact> facts;
  final MonthSpan? span;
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
  Job? get lastJob =>
      jobs.where((job) => job.day.compareTo(today) <= 0).firstOrNull;
}

int daysBetween(String from, String to) =>
    _utcDay(to).difference(_utcDay(from)).inDays;

DateTime _utcDay(String day) {
  final parsed = parseDay(day);
  return DateTime.utc(parsed.year, parsed.month, parsed.day);
}

int _previousMonth(int month) => month == 1 ? 12 : month - 1;

int _monthIndex(DateTime day) => day.year * 12 + day.month - 1;

DateTime _monthStart(int index) => DateTime.utc(index ~/ 12, index % 12 + 1);

MonthSpan? harvestWindowAfter(List<int> months, String sownDay) {
  final set = months.toSet();
  if (set.isEmpty) return null;
  final sown = _monthIndex(_utcDay(sownDay));
  if (set.length == 12) {
    return (start: _monthStart(sown), end: _monthStart(sown + 11));
  }
  int? bestStart;
  var bestLength = 0;
  for (final month in set.where((m) => !set.contains(_previousMonth(m)))) {
    var length = 1;
    while (set.contains((month - 1 + length) % 12 + 1)) {
      length++;
    }
    var start = sown - (sown - (month - 1)) % 12;
    if (sown > start + length - 1) start += 12;
    if (bestStart == null || start < bestStart) {
      bestStart = start;
      bestLength = length;
    }
  }
  return (
    start: _monthStart(bestStart!),
    end: _monthStart(bestStart + bestLength - 1),
  );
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
  final spans = [
    for (final fact in crop?.factsOf(FactTopic.harvest) ?? <CropFact>[])
      if (harvestWindowAfter(fact.months, planting.startDay) case final span?)
        (fact: fact, span: span),
  ];
  final now = _monthIndex(_utcDay(today));
  final alreadySown = planting.startDay.compareTo(today) <= 0;
  final open = [
    for (final item in spans)
      if (alreadySown &&
          _monthIndex(item.span.start) <= now &&
          _monthIndex(item.span.end) >= now)
        item,
  ];
  final upcoming = [
    for (final item in spans)
      if (_monthIndex(item.span.start) > now ||
          (!alreadySown && _monthIndex(item.span.end) >= now))
        item,
  ];
  final passed = [
    for (final item in spans)
      if (_monthIndex(item.span.end) < now) item,
  ];
  final window = crop == null
      ? HarvestWindow.customCrop
      : open.isNotEmpty
      ? HarvestWindow.open
      : upcoming.isNotEmpty
      ? HarvestWindow.upcoming
      : passed.isNotEmpty
      ? HarvestWindow.passed
      : HarvestWindow.noGuideMonths;
  final shown = switch (window) {
    HarvestWindow.open => open,
    HarvestWindow.upcoming => _sameEdge(upcoming, latest: false),
    HarvestWindow.passed => _sameEdge(passed, latest: true),
    _ => const <({CropFact fact, MonthSpan span})>[],
  };
  return HarvestOutlook(
    planting: planting,
    bed: bed,
    crop: crop,
    daysSinceSowing: daysBetween(planting.startDay, today),
    window: window,
    facts: [for (final item in shown) item.fact],
    span: shown.isEmpty
        ? null
        : (
            start: shown
                .map((item) => item.span.start)
                .reduce((a, b) => a.isBefore(b) ? a : b),
            end: shown
                .map((item) => item.span.end)
                .reduce((a, b) => a.isAfter(b) ? a : b),
          ),
    harvestCount: snapshot.harvestsOfPlanting(planting.id).length,
  );
}

List<({CropFact fact, MonthSpan span})> _sameEdge(
  List<({CropFact fact, MonthSpan span})> items, {
  required bool latest,
}) {
  DateTime edge(({CropFact fact, MonthSpan span}) item) =>
      latest ? item.span.end : item.span.start;
  final target = items
      .map(edge)
      .reduce((a, b) => (latest ? a.isAfter(b) : a.isBefore(b)) ? a : b);
  return [
    for (final item in items)
      if (edge(item) == target) item,
  ];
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
