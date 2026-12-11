// Read-only rotation history grouped by the harvest year of a stable place.
import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart';
import '../../data/garden_snapshot.dart';
import '../../guide/botanical_families.dart';
import '../../guide/crop_guide.dart';
import '../common/garden_icons.dart';
import '../common/localized.dart';
import '../common/sheets.dart';

Future<void> showRotationHistory(
  BuildContext context,
  GardenSnapshot snapshot,
  CropGuide guide,
  Bed bed,
) {
  final groups = <int, List<Planting>>{};
  for (final plant in snapshot.placeHistory(bed.placeId)) {
    final year = snapshot
        .season(snapshot.bed(plant.bedId)!.seasonId)!
        .harvestYear;
    groups.putIfAbsent(year, () => []).add(plant);
  }
  final years = groups.keys.toList()..sort((a, b) => b.compareTo(a));
  return showSheet(
    context,
    context.t.rotationTitle,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(bed.name, style: Theme.of(context).textTheme.titleLarge),
        if (years.isEmpty) QuietState(Icons.history, context.t.rotationEmpty),
        for (final year in years) ...[
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              '$year',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          for (final plant in groups[year]!)
            Card(
              child: ListTile(
                leading: GardenStamp(CropIcon(plant.cropId, size: 34)),
                title: Text(
                  [
                    plantingName(plant, guide, context.lang),
                    if (plant.variety.isNotEmpty) plant.variety,
                  ].join(' · '),
                ),
                subtitle: Text(
                  [
                    botanicalFamily(plant.cropId, context.t),
                    [
                      context.dayLabel(plant.startDay),
                      if (plant.endDay case final end?) context.dayLabel(end),
                    ].join(' → '),
                  ].join('\n'),
                ),
              ),
            ),
        ],
      ],
    ),
  );
}
