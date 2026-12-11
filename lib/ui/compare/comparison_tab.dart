// Compare crop start dates, first harvest and measured yield by season and variety.
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart';
import '../../data/garden_snapshot.dart';
import '../../data/harvest_totals.dart';
import '../../guide/crop_guide.dart';
import '../common/garden_icons.dart';
import '../common/localized.dart';
import '../common/sheets.dart';

typedef _Crop = ({String? id, String? custom});

_Crop _cropOf(Planting plant) =>
    (id: plant.cropId, custom: plant.customName?.trim().toLowerCase());

class ComparisonTab extends StatefulWidget {
  const ComparisonTab({required this.snapshot, required this.guide, super.key});

  final GardenSnapshot snapshot;
  final CropGuide guide;

  @override
  State<ComparisonTab> createState() => _ComparisonTabState();
}

class _ComparisonTabState extends State<ComparisonTab> {
  int? _first;
  int? _second;
  _Crop? _crop;
  String? _variety;

  @override
  Widget build(BuildContext context) {
    final snapshot = widget.snapshot;
    final plot = snapshot.selectedPlot;
    final seasons = plot == null ? <Season>[] : snapshot.seasonsOfPlot(plot.id);
    final t = context.t;
    if (seasons.length < 2) {
      return QuietState(Icons.compare_arrows, t.compareNeedSeasons);
    }
    final labels = {
      for (final season in seasons) season.id: '${season.harvestYear}',
    };
    final second = labels.containsKey(_second)
        ? _second!
        : snapshot.selectedSeason!.id == seasons.first.id
        ? seasons[1].id
        : snapshot.selectedSeason!.id;
    final first = labels.containsKey(_first) && _first != second
        ? _first!
        : seasons
              .lastWhere(
                (season) =>
                    season.harvestYear < snapshot.season(second)!.harvestYear,
                orElse: () => seasons[1],
              )
              .id;
    final firstPlants = snapshot.plantingsOfSeason(first);
    final secondPlants = snapshot.plantingsOfSeason(second);
    final names = {
      for (final plant in [...firstPlants, ...secondPlants])
        _cropOf(plant): plantingName(plant, widget.guide, context.lang),
    };
    final options = Map.fromEntries(
      names.entries.toList()..sort(
        (a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()),
      ),
    );
    final crop = options.containsKey(_crop) ? _crop : options.keys.firstOrNull;
    final varieties = {
      for (final plant in [...firstPlants, ...secondPlants])
        if (_cropOf(plant) == crop) plant.variety.trim(),
    }.toList()..sort();
    final selectedVariety = varieties.contains(_variety) ? _variety : null;
    final cards = [
      for (final (id, plants) in [(first, firstPlants), (second, secondPlants)])
        _SeasonCard(
          year: snapshot.season(id)!.harvestYear,
          snapshot: snapshot,
          plants: plants
              .where(
                (plant) =>
                    _cropOf(plant) == crop &&
                    (selectedVariety == null ||
                        plant.variety.trim() == selectedVariety),
              )
              .toList(),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ControlPair(
          first: choiceInput(
            t.compareFirst,
            first,
            Map.of(labels)..remove(second),
            (value) => setState(() {
              _first = value;
              _second = second;
            }),
          ),
          second: choiceInput(
            t.compareSecond,
            second,
            Map.of(labels)..remove(first),
            (value) => setState(() {
              _first = first;
              _second = value;
            }),
          ),
        ),
        const SizedBox(height: 12),
        if (crop == null)
          QuietState(Icons.eco_outlined, t.compareNoCrops)
        else ...[
          choiceInput(
            t.crop,
            crop,
            options,
            (value) => setState(() {
              _crop = value;
              _variety = null;
            }),
            iconFor: (value) => CropIcon(value.id, size: 24),
          ),
          if (varieties.length > 1) ...[
            const SizedBox(height: 12),
            choiceInput<int>(
              t.compareVariety,
              selectedVariety == null
                  ? 0
                  : varieties.indexOf(selectedVariety) + 1,
              {
                0: t.allVarieties,
                for (var i = 0; i < varieties.length; i++)
                  i + 1: varieties[i].isEmpty ? t.unnamedVariety : varieties[i],
              },
              (value) => setState(
                () => _variety = value == 0 ? null : varieties[value - 1],
              ),
            ),
          ],
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
              return constraints.maxWidth < 352 * scale
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: cards,
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: cards.first),
                        const SizedBox(width: 8),
                        Expanded(child: cards.last),
                      ],
                    );
            },
          ),
        ],
      ],
    );
  }
}

class _SeasonCard extends StatelessWidget {
  const _SeasonCard({
    required this.year,
    required this.snapshot,
    required this.plants,
  });

  final int year;
  final GardenSnapshot snapshot;
  final List<Planting> plants;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = Theme.of(context).textTheme;
    final ids = plants.map((plant) => plant.id).toSet();
    final starts = plants.map((plant) => plant.startDay).toSet().toList()
      ..sort();
    final harvests =
        snapshot.harvests
            .where((item) => ids.contains(item.plantingId))
            .toList()
          ..sort((a, b) => a.day.compareTo(b.day));
    final totals = <TotalUnit, double>{};
    for (final entry in harvestTotals(harvests, snapshot).entries) {
      totals.update(
        entry.key.unit,
        (sum) => sum + entry.value,
        ifAbsent: () => entry.value,
      );
    }
    final number = NumberFormat('#,##0.###', context.lang);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$year',
              style: theme.headlineSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const Divider(height: 20),
            if (starts.isEmpty)
              Text(t.compareNoPlanting)
            else ...[
              Text(t.compareStart, style: theme.labelLarge),
              Text(
                starts.length == 1
                    ? context.dayLabel(starts.first)
                    : '${context.dayLabel(starts.first)} – ${context.dayLabel(starts.last)}',
              ),
              const SizedBox(height: 8),
              Text(t.compareFirstHarvest, style: theme.labelLarge),
              Text(
                harvests.isEmpty
                    ? t.compareNoHarvest
                    : context.dayLabel(harvests.first.day),
              ),
              if (totals.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(t.compareYield, style: theme.labelLarge),
                for (final unit in TotalUnit.values)
                  if (totals[unit] case final value?)
                    Text(
                      '${number.format(value)} ${unit == TotalUnit.kg ? 'kg' : t.pieces}',
                      style: theme.titleLarge,
                    ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
