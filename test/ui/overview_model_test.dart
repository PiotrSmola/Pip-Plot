// Unit tests of the overview summary: harvest windows open, upcoming and
// unknown, days since sowing across year and leap boundaries, custom crops,
// finished plantings, winter wheat in its harvest-year season, sowing windows
// grouped per crop, crop notes and the season's work.
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_repository.dart';
import 'package:pip_plot/guide/crop_guide.dart';
import 'package:pip_plot/ui/overview/overview_model.dart';

import '../data/garden_test_setup.dart';

LocalizedText text(String value) => LocalizedText(pl: value, en: value);

CropFact fact(FactTopic topic, String label, [List<int> months = const []]) =>
    CropFact(
      topic: topic,
      label: text(label),
      value: text('$label value'),
      context: text('$label context'),
      months: months,
      sourceId: 'source',
      page: 'p. 1',
    );

CropProfile crop(
  String id,
  List<CropFact> facts, {
  CropStatus status = CropStatus.verified,
}) => CropProfile(
  id: id,
  names: text(id),
  latin: id,
  group: CropGroup.vegetable,
  tracksGrainMoisture: false,
  notes: text(''),
  status: status,
  facts: facts,
);

final guide = CropGuide(
  crops: [
    crop('carrot', [
      fact(FactTopic.sowing, 'Spring sowing', [4, 5, 6]),
      fact(FactTopic.sowing, 'Summer sowing', [5, 6, 7]),
      fact(FactTopic.coverSowing, 'Fleece'),
      fact(FactTopic.harvest, 'Early harvest', [6, 7]),
      fact(FactTopic.harvest, 'Main harvest', [8, 9, 10]),
      fact(FactTopic.harvest, 'Storage'),
    ]),
    crop('winter_wheat', [
      fact(FactTopic.sowing, 'Autumn sowing', [9, 10]),
      fact(FactTopic.harvest, 'Growing period'),
    ]),
    crop('radish', const [], status: CropStatus.draft),
  ],
  sources: [
    GuideSource(
      id: 'source',
      title: 'Source',
      publisher: 'Publisher',
      year: 2023,
      url: 'https://example.org',
      licence: text('licence'),
    ),
  ],
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late GardenFixture garden;

  setUp(() async => garden = await GardenFixture.create());
  tearDown(() => garden.db.close());

  Future<OverviewModel> overview(String today) async =>
      buildOverview(await garden.repository.loadSnapshot(), guide, today);
  List<HarvestOutlook> planted(OverviewModel model) => [
    ...model.ready,
    ...model.growing,
  ];

  test('counts days between calendar days across year and leap days', () {
    expect(daysBetween('2026-12-20', '2027-01-05'), 16);
    expect(daysBetween('2028-02-28', '2028-03-01'), 2);
    expect(daysBetween('2026-03-28', '2026-03-30'), 2);
    expect(daysBetween('2026-05-02', '2026-05-01'), -1);
  });

  test('month runs follow the year around', () {
    expect(monthRun([9, 10], 9), [9, 10]);
    expect(monthRun([11, 12, 1, 2, 5], 1), [11, 12, 1, 2]);
    expect(monthRun([4, 5], 9), isEmpty);
    expect(monthRun(List.generate(12, (i) => i + 1), 3), hasLength(12));
  });

  test('a window that wraps the new year opens only for earlier sowings', () {
    const winter = [11, 12, 1, 2];
    expect(harvestWindowOpen(winter, '2026-10-20', '2027-01-10'), isTrue);
    expect(harvestWindowOpen(winter, '2026-11-15', '2027-01-10'), isFalse);
    expect(harvestWindowOpen(winter, '2026-10-20', '2027-03-10'), isFalse);
    expect(nextWindowStart(winter, '2026-05-01'), DateTime.utc(2026, 11));
    expect(nextWindowStart(winter, '2026-12-01'), DateTime.utc(2027, 11));
  });

  test(
    'harvest window is open in a listed month after an earlier sowing',
    () async {
      await garden.sow(garden.fenceBed, 'carrot', '2026-04-12');
      final model = await overview('2026-08-20');
      final item = model.ready.single;
      expect(model.growing, isEmpty);
      expect(item.window, HarvestWindow.open);
      expect(item.mayBeReady, isTrue);
      expect(item.facts.map((f) => f.label.en), ['Main harvest']);
      expect(item.daysSinceSowing, 130);
      expect(item.nextWindow, DateTime.utc(2027, 6));
      expect(model.growingCount, 1);
      expect(model.freePlaces.map((s) => s.bed.id), [garden.fieldBed]);
    },
  );

  test('outside the listed months the next window is shown instead', () async {
    await garden.sow(garden.fenceBed, 'carrot', '2026-04-12');
    final model = await overview('2026-05-15');
    expect(model.ready, isEmpty);
    final item = model.growing.single;
    expect(item.window, HarvestWindow.upcoming);
    expect(item.mayBeReady, isFalse);
    expect(item.nextWindow, DateTime.utc(2026, 6));
    expect(item.facts.map((f) => f.label.en), ['Early harvest']);
  });

  test('a window that opened before the sowing does not count', () async {
    await garden.sow(garden.fenceBed, 'carrot', '2026-08-10');
    final item = (await overview('2026-08-20')).growing.single;
    expect(item.window, HarvestWindow.upcoming);
    expect(item.daysSinceSowing, 10);
  });

  test(
    'custom crops and crops without harvest months show only days',
    () async {
      await garden.sow(
        garden.fenceBed,
        null,
        '2026-12-20',
        custom: 'Topinambur',
      );
      await garden.sow(garden.fieldBed, 'radish', '2026-12-01');
      final model = await overview('2027-01-05');
      final custom = model.growing.firstWhere((h) => h.crop == null);
      expect(custom.window, HarvestWindow.customCrop);
      expect(custom.facts, isEmpty);
      expect(custom.daysSinceSowing, 16);
      final radish = model.growing.firstWhere((h) => h.crop?.id == 'radish');
      expect(radish.window, HarvestWindow.noGuideMonths);
      expect(radish.daysSinceSowing, 35);
      expect(radish.nextWindow, isNull);
      expect(model.ready, isEmpty);
      expect(model.growing.map((h) => h.daysSinceSowing), [16, 35]);
    },
  );

  test(
    'finished plantings leave the harvest list but keep the sowing age',
    () async {
      final carrot = await garden.sow(garden.fenceBed, 'carrot', '2026-04-12');
      await garden.harvest(carrot, '2026-08-01', 2, HarvestUnit.kg);
      await garden.repository.finishPlanting(carrot, '2026-08-02');
      final model = await overview('2026-08-20');
      expect(planted(model), isEmpty);
      expect(model.freePlaces, hasLength(2));
      final fence = model.sowings.firstWhere(
        (s) => s.bed.id == garden.fenceBed,
      );
      expect(fence.active, isNull);
      expect(fence.lastSowingDay, '2026-04-12');
      expect(fence.daysSinceSowing, 130);
      final field = model.sowings.last;
      expect(field.bed.id, garden.fieldBed);
      expect(field.lastSowingDay, isNull);
      expect(field.daysSinceSowing, isNull);
    },
  );

  test(
    'sowings are sorted with the latest first and count sowing jobs',
    () async {
      await garden.sow(garden.fenceBed, 'carrot', '2026-04-12');
      await garden.repository.saveJob(
        seasonId: garden.season,
        kind: WorkKind.sow,
        day: '2026-06-01',
        note: 'Second row',
        bedIds: [garden.fieldBed],
      );
      final model = await overview('2026-06-11');
      expect(model.sowings.map((s) => s.bed.id), [
        garden.fieldBed,
        garden.fenceBed,
      ]);
      expect(model.sowings.first.daysSinceSowing, 10);
    },
  );

  test(
    'winter wheat sown in autumn belongs to its harvest-year season',
    () async {
      final next = await garden.repository.startNextSeason(garden.season);
      final snapshot = await garden.repository.loadSnapshot();
      final field = snapshot
          .bedsOfSeason(next)
          .firstWhere((bed) => bed.name == 'Pole');
      await garden.sow(field.id, 'winter_wheat', '2026-10-01');
      final model = await overview('2027-03-01');
      final wheat = planted(model).single;
      expect(wheat.crop?.id, 'winter_wheat');
      expect(wheat.bed.seasonId, next);
      expect(wheat.daysSinceSowing, 151);
      expect(wheat.window, HarvestWindow.noGuideMonths);
      await garden.repository.selectSeason(garden.season);
      expect(planted(await overview('2027-03-01')), isEmpty);
    },
  );

  test(
    'sowing windows open this month are grouped per crop, drafts skipped',
    () async {
      await garden.sow(garden.fenceBed, 'carrot', '2026-04-12');
      final may = (await overview('2026-05-15')).sowingNow.single;
      expect(may.crop.id, 'carrot');
      expect(may.growing, isTrue);
      expect(may.facts.map((f) => f.label.en), [
        'Spring sowing',
        'Summer sowing',
      ]);
      expect(may.months, [4, 5, 6, 7]);
      final october = (await overview('2026-10-03')).sowingNow.single;
      expect(october.crop.id, 'winter_wheat');
      expect(october.growing, isFalse);
      expect(october.months, [9, 10]);
    },
  );

  test(
    'crop notes come from the adapter only for growing guide crops',
    () async {
      await garden.sow(garden.fenceBed, 'carrot', '2026-04-12');
      await garden.sow(garden.fieldBed, 'winter_wheat', '2025-10-01');
      final notes = (await overview('2026-05-15')).cropNotes;
      expect(notes.map((n) => n.crop.id), ['carrot']);
      expect(notes.single.content.tips.map((f) => f.label.en), ['Fleece']);
    },
  );

  test('jobs of the season come latest first', () async {
    for (var day = 1; day <= 7; day++) {
      await garden.repository.saveJob(
        seasonId: garden.season,
        kind: WorkKind.water,
        day: '2026-06-0$day',
        note: '',
        bedIds: [garden.fenceBed],
      );
    }
    final model = await overview('2026-06-10');
    expect(model.jobs, hasLength(7));
    expect(model.jobs.take(3).map((j) => j.day), [
      '2026-06-07',
      '2026-06-06',
      '2026-06-05',
    ]);
    expect(model.lastJob?.day, '2026-06-07');
  });

  test(
    'a garden without a plot reports no plot and still lists tips',
    () async {
      final db = GardenDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final snapshot = await GardenRepository(db).loadSnapshot();
      final model = buildOverview(snapshot, guide, '2026-05-15');
      expect(model.hasPlot, isFalse);
      expect(model.bedCount, 0);
      expect(planted(model), isEmpty);
      expect(model.lastJob, isNull);
      expect(model.sowingNow.map((t) => (t.crop.id, t.growing)), [
        ('carrot', false),
      ]);
    },
  );
}
