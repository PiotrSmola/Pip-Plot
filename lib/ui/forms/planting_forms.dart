// Forms for sowing a crop on a free bed (crops harvested the year after
// sowing go to the season of their harvest year, which can be started from
// here), recording a harvest of a planting and finishing a planting so the bed
// can be sown again.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/calendar_day.dart';
import '../../data/garden_database.dart';
import '../../data/garden_repository.dart';
import '../../data/garden_snapshot.dart';
import '../../data/providers.dart';
import '../../guide/botanical_families.dart';
import '../../guide/crop_guide.dart';
import '../common/garden_icons.dart';
import '../common/localized.dart';
import '../common/sheets.dart';

const customCropOption = 'custom';

String bedLabel(GardenSnapshot snapshot, Bed bed) {
  final season = snapshot.season(bed.seasonId)!;
  return '${snapshot.plot(season.plotId)!.name} · ${season.harvestYear} · '
      '${bed.name}';
}

Future<void> showSowForm(
  BuildContext context,
  WidgetRef ref,
  GardenSnapshot snapshot,
  CropGuide guide, {
  Bed? bed,
  String? cropId,
  String? day,
}) => _sowForm(
  context,
  ref.read(repositoryProvider),
  snapshot,
  guide,
  bed: bed,
  cropId: cropId,
  day: day,
);

Future<void> _sowForm(
  BuildContext context,
  GardenRepository repository,
  GardenSnapshot snapshot,
  CropGuide guide, {
  Bed? bed,
  String? cropId,
  String? day,
  bool offerNextSeason = true,
}) {
  final sowingDay = day ?? today();
  final selected = snapshot.selectedSeason;
  final harvestYear = parseDay(sowingDay).year + 1;
  final plotId = bed == null && harvestedNextYear(cropId)
      ? selected?.plotId
      : null;
  final target = plotId == null
      ? null
      : snapshot.seasonOfYear(plotId, harvestYear);
  final freeBeds = (bed == null ? snapshot.beds : [bed])
      .where((candidate) => snapshot.activePlanting(candidate.id) == null)
      .toList();
  if (freeBeds.isEmpty) {
    showMessage(context, context.t.noFree);
    return Future.value();
  }
  if (plotId != null && target == null && offerNextSeason) {
    final latest = snapshot.seasonsOfPlot(plotId).last;
    if (latest.harvestYear == harvestYear - 1) {
      return _offerNextSeason(
        context,
        repository,
        snapshot,
        guide,
        latest,
        cropId!,
        sowingDay,
      );
    }
  }
  Bed? freeIn(int? seasonId) =>
      freeBeds.where((b) => b.seasonId == seasonId).firstOrNull;
  var bedId = (freeIn(target?.id) ?? freeIn(selected?.id) ?? freeBeds.first).id;
  var crop = cropId ?? guide.crops.map((crop) => crop.id).first;
  var customName = '';
  var variety = '';
  var sowOn = sowingDay;
  return showFormSheet(
    context,
    context.t.addPlant,
    (context, setState) => [
      if (bed == null)
        choiceInput(context.t.choosePlace, bedId, {
          for (final free in freeBeds) free.id: bedLabel(snapshot, free),
        }, (v) => setState(() => bedId = v)),
      choiceInput(
        context.t.crop,
        crop,
        {
          for (final id in guide.crops.map((crop) => crop.id))
            id: guide.nameOf(id, context.lang),
          customCropOption: context.t.ownCrop,
        },
        (v) => setState(() => crop = v),
        iconFor: (id) => CropIcon(id, size: 24),
      ),
      if (crop == customCropOption)
        textInput(
          context,
          context.t.ownCrop,
          (v) => setState(() => customName = v),
          value: customName,
          required: true,
        ),
      if (_rotationReference(context, snapshot, guide, bedId, crop, sowOn)
          case final reference?)
        reference,
      if (_matchingSeeds(context, snapshot, crop, customName) case final seeds?)
        seeds,
      textInput(context, context.t.variety, (v) => variety = v, value: variety),
      dayInput(context, sowOn, (v) => setState(() => sowOn = v)),
    ],
    () => repository.sow(
      bedId: bedId,
      cropId: crop == customCropOption ? null : crop,
      customName: crop == customCropOption ? customName : null,
      variety: variety,
      day: sowOn,
    ),
  );
}

Widget? _rotationReference(
  BuildContext context,
  GardenSnapshot snapshot,
  CropGuide guide,
  int bedId,
  String cropId,
  String day,
) {
  final bed = snapshot.bed(bedId)!;
  final season = snapshot.season(bed.seasonId)!;
  if (snapshot.plot(season.plotId)!.ornamental) return null;
  for (final planting in snapshot.placeHistory(bed.placeId)) {
    final year = snapshot
        .season(snapshot.bed(planting.bedId)!.seasonId)!
        .harvestYear;
    if (year <= season.harvestYear &&
        planting.startDay.compareTo(day) <= 0 &&
        sameBotanicalFamily(cropId, planting.cropId)) {
      final colors = Theme.of(context).colorScheme;
      return Semantics(
        liveRegion: true,
        child: Card(
          margin: EdgeInsets.zero,
          color: colors.secondaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              context.t.rotationReference(
                '$year',
                plantingName(planting, guide, context.lang),
                botanicalFamily(cropId, context.t),
              ),
              style: TextStyle(color: colors.onSecondaryContainer),
            ),
          ),
        ),
      );
    }
  }
  return null;
}

Widget? _matchingSeeds(
  BuildContext context,
  GardenSnapshot snapshot,
  String cropId,
  String name,
) {
  final custom = name.trim().toLowerCase();
  final matching = snapshot.seedLots
      .where(
        (lot) => cropId == customCropOption
            ? lot.customName?.toLowerCase() == custom
            : lot.cropId == cropId,
      )
      .toList();
  if (matching.isEmpty) return null;
  final t = context.t;
  final available = matching.where((lot) => lot.stock != SeedStock.out).length;
  return ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: Text(t.seedMatching),
    subtitle: Text(t.seedAvailable(available, matching.length)),
    children: [
      for (final lot in matching)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            lot.variety.isEmpty ? t.seedUnspecifiedVariety : lot.variety,
          ),
          subtitle: Text(
            [
              seedStockLabel(lot.stock, t),
              if (lot.purchaseYear case final year?) '$year',
            ].join(' · '),
          ),
        ),
    ],
  );
}

Future<void> _offerNextSeason(
  BuildContext context,
  GardenRepository repository,
  GardenSnapshot snapshot,
  CropGuide guide,
  Season latest,
  String cropId,
  String day,
) {
  final t = context.t;
  final selectedYear = snapshot.selectedSeason!.harvestYear;
  return showSheet(
    context,
    t.addPlant,
    Builder(
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t.sowNextSeasonText('${latest.harvestYear + 1}')),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () async {
              final navigator = Navigator.of(context);
              Navigator.pop(sheetContext);
              await repository.startNextSeason(latest.id);
              final fresh = await repository.loadSnapshot();
              if (!navigator.mounted) return;
              await _sowForm(
                navigator.context,
                repository,
                fresh,
                guide,
                cropId: cropId,
                day: day,
              );
            },
            icon: const Icon(Icons.calendar_month),
            label: Text(t.newSeason),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () {
              Navigator.pop(sheetContext);
              _sowForm(
                context,
                repository,
                snapshot,
                guide,
                cropId: cropId,
                day: day,
                offerNextSeason: false,
              );
            },
            child: Text(t.sowInSeason('$selectedYear')),
          ),
        ],
      ),
    ),
  );
}

double parseDecimal(String value, String languageCode) {
  final separator = NumberFormat.decimalPattern(languageCode)
      .symbols
      .DECIMAL_SEP;
  final normalized = value.trim().replaceAll(separator, '.');
  if (!RegExp(r'^\d+([.]\d+)?$').hasMatch(normalized)) {
    throw const FormatException('number');
  }
  return double.parse(normalized);
}

Future<void> showHarvestForm(
  BuildContext context,
  WidgetRef ref,
  GardenSnapshot snapshot,
  CropGuide guide, {
  int? plantingId,
}) {
  final plantings = snapshot
      .plantingsOfSeason(snapshot.selectedSeason?.id)
      .where((p) => plantingId == null || p.id == plantingId)
      .toList()
      .reversed
      .toList();
  if (plantings.isEmpty) {
    showMessage(context, context.t.noPlants);
    return Future.value();
  }
  var selected = plantingId ?? plantings.first.id;
  var day = today();
  var amount = '';
  var unit = HarvestUnit.kg;
  var moisture = '';
  var note = '';
  bool grain() => tracksGrainMoisture(snapshot.planting(selected)!.cropId);
  return showFormSheet(
    context,
    context.t.addHarvest,
    (context, setState) => [
      choiceInput(
        context.t.crop,
        selected,
        {
          for (final p in plantings)
            p.id:
                '${plantingName(p, guide, context.lang)} · '
                '${snapshot.bed(p.bedId)!.name} · ${context.dayLabel(p.startDay)}',
        },
        (v) => setState(() => selected = v),
        iconFor: (id) => CropIcon(snapshot.planting(id)?.cropId, size: 24),
      ),
      dayInput(context, day, (v) => setState(() => day = v)),
      textInput(
        context,
        context.t.amount,
        (v) => amount = v,
        numeric: true,
        required: true,
      ),
      choiceInput(context.t.unit, unit, {
        for (final option in HarvestUnit.values)
          option: unitLabel(option, context.t),
      }, (v) => setState(() => unit = v)),
      if (grain())
        textInput(
          context,
          context.t.moisture,
          (v) => moisture = v,
          numeric: true,
        ),
      textInput(context, context.t.note, (v) => note = v),
    ],
    () => ref
        .read(repositoryProvider)
        .recordHarvest(
          plantingId: selected,
          day: day,
          amount: parseDecimal(amount, context.lang),
          unit: unit,
          moisture: grain() && moisture.trim().isNotEmpty
              ? parseDecimal(moisture, context.lang)
              : null,
          note: note,
        ),
  );
}

Future<void> showFinishForm(
  BuildContext context,
  WidgetRef ref,
  int plantingId,
) {
  var day = today();
  return showFormSheet(
    context,
    context.t.finish,
    (context, setState) => [
      dayInput(context, day, (v) => setState(() => day = v)),
    ],
    () => ref.read(repositoryProvider).finishPlanting(plantingId, day),
  );
}
