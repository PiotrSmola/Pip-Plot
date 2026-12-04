// Forms for creating a plot with its first harvest-year season and for
// adding or renaming a bed on the current season's grid.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart';
import '../../data/garden_snapshot.dart';
import '../../data/grid.dart';
import '../../data/providers.dart';
import '../common/localized.dart';
import '../common/sheets.dart';

Future<void> showPlotForm(BuildContext context, WidgetRef ref) {
  var name = '';
  var year = DateTime.now().year.toString();
  return showFormSheet(
    context,
    context.t.newPlot,
    (context, setState) => [
      textInput(context, context.t.plotName, (v) => name = v, required: true),
      textInput(
        context,
        context.t.season,
        (v) => year = v,
        numeric: true,
        value: year,
        required: true,
      ),
    ],
    () async {
      final harvestYear = int.tryParse(year.trim());
      if (harvestYear == null) throw const FormatException('year');
      await ref.read(repositoryProvider).addPlot(name, harvestYear);
    },
  );
}

GridRect? firstFreeRect(GardenSnapshot snapshot, int seasonId) {
  for (final (width, height) in [(3, 2), (2, 1), (1, 1)]) {
    final plot = snapshot.plot(snapshot.season(seasonId)?.plotId);
    if (plot == null) return null;
    for (var y = 0; y < plot.gridRows; y++) {
      for (var x = 0; x < plot.gridColumns; x++) {
        final rect = GridRect(x, y, width, height);
        if (snapshot.fits(seasonId, rect)) return rect;
      }
    }
  }
  return null;
}

Future<void> showBedForm(
  BuildContext context,
  WidgetRef ref,
  GardenSnapshot snapshot, {
  Bed? bed,
  GridRect? rect,
}) {
  final seasonId = bed?.seasonId ?? snapshot.selectedSeason!.id;
  final target = bed?.rect ?? rect ?? firstFreeRect(snapshot, seasonId);
  if (target == null) {
    showMessage(context, context.t.occupied);
    return Future.value();
  }
  var name = bed?.name ?? '';
  return showFormSheet(
    context,
    bed == null ? context.t.addBed : context.t.rename,
    (context, setState) => [
      textInput(
        context,
        context.t.bedName,
        (v) => name = v,
        value: name,
        required: true,
      ),
    ],
    () => ref
        .read(repositoryProvider)
        .saveBed(seasonId: seasonId, name: name, rect: target, bedId: bed?.id),
  );
}
