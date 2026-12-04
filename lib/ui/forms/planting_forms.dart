// Forms for sowing a crop on a free bed, recording a harvest of a planting
// and finishing a planting so the bed can be sown again.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/calendar_day.dart';
import '../../data/garden_database.dart';
import '../../data/garden_snapshot.dart';
import '../../data/providers.dart';
import '../common/crop_icons.dart';
import '../common/localized.dart';
import '../common/sheets.dart';
import '../../guide/crop_guide.dart';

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
}) {
  final freeBeds = (bed == null ? snapshot.beds : [bed])
      .where((candidate) => snapshot.activePlanting(candidate.id) == null)
      .toList();
  if (freeBeds.isEmpty) {
    showMessage(context, context.t.noFree);
    return Future.value();
  }
  var bedId =
      (freeBeds
                  .where((b) => b.seasonId == snapshot.selectedSeason?.id)
                  .firstOrNull ??
              freeBeds.first)
          .id;
  var crop = cropId ?? guide.crops.map((crop) => crop.id).first;
  var customName = '';
  var variety = '';
  var day = today();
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
        iconOf: (id) => CropIcon(id == customCropOption ? null : id, size: 32),
      ),
      if (crop == customCropOption)
        textInput(
          context,
          context.t.ownCrop,
          (v) => customName = v,
          required: true,
        ),
      textInput(context, context.t.variety, (v) => variety = v, value: variety),
      dayInput(context, day, (v) => setState(() => day = v)),
    ],
    () => ref
        .read(repositoryProvider)
        .sow(
          bedId: bedId,
          cropId: crop == customCropOption ? null : crop,
          customName: crop == customCropOption ? customName : null,
          variety: variety,
          day: day,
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
                '${snapshot.bed(p.bedId)!.name} · '
                '${context.dayLabel(p.startDay)}',
        },
        (v) => setState(() => selected = v),
        iconOf: (id) => CropIcon(snapshot.planting(id)?.cropId, size: 32),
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
