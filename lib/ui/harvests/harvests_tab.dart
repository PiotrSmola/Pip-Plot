// Harvests tab: season totals by crop, variety and unit kind, followed by
// every recorded picking with grain moisture where measured.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/garden_snapshot.dart';
import '../../data/harvest_totals.dart';
import '../common/garden_icons.dart';
import '../common/localized.dart';
import '../common/sheets.dart';
import '../forms/planting_forms.dart';
import '../../guide/crop_guide.dart';

class HarvestsTab extends ConsumerWidget {
  const HarvestsTab({required this.snapshot, required this.guide, super.key});

  final GardenSnapshot snapshot;
  final CropGuide guide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final harvests = snapshot.harvestsOfSeason(snapshot.selectedSeason?.id);
    final totals = harvestTotals(harvests, snapshot);
    final format = NumberFormat.decimalPatternDigits(
      locale: context.lang,
      decimalDigits: 3,
    )..minimumFractionDigits = 0;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => showHarvestForm(context, ref, snapshot, guide),
          icon: const Icon(Icons.add),
          label: Text(context.t.addHarvest),
        ),
        const SizedBox(height: 18),
        if (harvests.isEmpty)
          QuietState(Icons.shopping_basket_outlined, context.t.noHarvests)
        else ...[
          Text(context.t.totals, style: textTheme.titleLarge),
          for (final MapEntry(:key, :value) in totals.entries)
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 14,
                ),
                child: Row(
                  children: [
                    GardenStamp(CropIcon(key.cropId, size: 35)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        runSpacing: 6,
                        children: [
                          Text(
                            [
                              key.customName ??
                                  guide.nameOf(key.cropId ?? '', context.lang),
                              if (key.variety.isNotEmpty) key.variety,
                            ].join(' · '),
                            style: textTheme.titleMedium,
                          ),
                          Text(
                            '${format.format(value)} '
                            '${key.unit == TotalUnit.pcs ? context.t.pieces : 'kg'}',
                            style: textTheme.titleLarge?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 14),
          Text(context.t.records, style: textTheme.titleLarge),
          Card(
            child: Column(
              children: [
                for (final (index, harvest) in harvests.indexed) ...[
                  if (index > 0)
                    const Divider(height: 1, indent: 16, endIndent: 16),
                  Builder(
                    builder: (context) {
                      final planting = snapshot.planting(harvest.plantingId)!;
                      return ListTile(
                        leading: CropIcon(planting.cropId, size: 34),
                        title: Text(
                          '${plantingName(planting, guide, context.lang)} · '
                          '${format.format(harvest.amount)} '
                          '${unitLabel(harvest.unit, context.t)}',
                        ),
                        subtitle: Text(
                          [
                            context.dayLabel(harvest.day),
                            snapshot.bed(planting.bedId)!.name,
                            if (harvest.moisture case final moisture?)
                              '${context.t.moisture} · ${format.format(moisture)}%',
                            if (harvest.note.isNotEmpty) harvest.note,
                          ].join(' · '),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
