// List-based collections for flowers, shrubs and other plants without a map.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/calendar_day.dart';
import '../../data/garden_database.dart';
import '../../data/garden_snapshot.dart';
import '../../data/providers.dart';
import '../../guide/crop_guide.dart';
import '../common/garden_icons.dart';
import '../common/localized.dart';
import '../common/sheets.dart';
import '../forms/planting_forms.dart';
import '../plan/place_sheet.dart';

class OrnamentalTab extends ConsumerWidget {
  const OrnamentalTab({required this.snapshot, required this.guide, super.key});

  final GardenSnapshot snapshot;
  final CropGuide guide;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FilledButton.icon(
        onPressed: () => showOrnamentalPlantForm(context, ref, snapshot, guide),
        icon: const Icon(Icons.add),
        label: Text(context.t.addOrnamental),
      ),
      const SizedBox(height: 12),
      if (snapshot.currentBeds.isEmpty)
        QuietState(Icons.local_florist_outlined, context.t.emptyCollection),
      for (final bed in snapshot.currentBeds)
        Card(
          child: ListTile(
            leading: GardenStamp(
              CropIcon(snapshot.activePlanting(bed.id)?.cropId, size: 36),
            ),
            title: Text(bed.name),
            subtitle: switch (snapshot.activePlanting(bed.id)) {
              final plant? => Text(
                [
                  plantingName(plant, guide, context.lang),
                  if (plant.variety.isNotEmpty) plant.variety,
                ].join(' · '),
              ),
              null => null,
            },
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showPlaceSheet(context, ref, snapshot, guide, bed),
          ),
        ),
    ],
  );
}

Future<int?> showCollectionForm(
  BuildContext context,
  WidgetRef ref, {
  Plot? plot,
}) async {
  final repository = ref.read(repositoryProvider);
  var name = plot?.name ?? '';
  int? created;
  await showFormSheet(
    context,
    plot == null ? context.t.newCollection : context.t.renameCollection,
    (context, _) => [
      textInput(
        context,
        context.t.collectionName,
        (value) => name = value,
        value: name,
        required: true,
      ),
    ],
    () async {
      if (plot == null) {
        created = await repository.addPlot(
          name,
          DateTime.now().year,
          columns: maxGridCells,
          rows: maxGridCells,
          ornamental: true,
        );
      } else {
        await repository.updatePlot(
          plot.id,
          name: name,
          columns: plot.gridColumns,
          rows: plot.gridRows,
          cellCm: plot.cellCm,
        );
      }
    },
  );
  return created;
}

Future<void> showOrnamentalPlantForm(
  BuildContext context,
  WidgetRef ref,
  GardenSnapshot snapshot,
  CropGuide guide, {
  String? cropId,
}) async {
  final repository = ref.read(repositoryProvider);
  final collections = snapshot.seasons
      .where((season) => snapshot.plot(season.plotId)!.ornamental)
      .toList();
  if (collections.isEmpty) {
    final created = await showCollectionForm(context, ref);
    if (created == null || !context.mounted) return;
    final fresh = await repository.loadSnapshot();
    if (!context.mounted) return;
    return showOrnamentalPlantForm(context, ref, fresh, guide, cropId: cropId);
  }
  var season =
      collections.any((season) => season.id == snapshot.selectedSeason?.id)
      ? snapshot.selectedSeason!.id
      : collections.last.id;
  final profiles = <CropProfile>[
    for (final profile in guide.crops)
      if (profile.id == cropId ||
          switch (profile.group) {
            CropGroup.vegetable || CropGroup.field => false,
            _ => true,
          })
        profile,
  ];
  var crop = cropId ?? profiles.firstOrNull?.id ?? customCropOption;
  var custom = '';
  var name = '';
  var variety = '';
  var day = today();
  return showFormSheet(
    context,
    context.t.addOrnamental,
    (context, setState) => [
      if (collections.length > 1)
        choiceInput(context.t.chooseCollection, season, {
          for (final item in collections)
            item.id:
                '${snapshot.plot(item.plotId)!.name} · ${item.harvestYear}',
        }, (value) => setState(() => season = value)),
      choiceInput(
        context.t.crop,
        crop,
        {
          for (final profile in profiles)
            profile.id: profile.name(context.lang),
          customCropOption: context.t.ownOrnamental,
        },
        (value) => setState(() => crop = value),
        iconFor: (value) => CropIcon(value, size: 24),
      ),
      if (crop == customCropOption)
        textInput(
          context,
          context.t.ownOrnamental,
          (value) => custom = value,
          value: custom,
          required: true,
        ),
      textInput(
        context,
        context.t.collectionPlantName,
        (value) => name = value,
        value: name,
      ),
      textInput(
        context,
        context.t.variety,
        (value) => variety = value,
        value: variety,
      ),
      dayInput(context, day, (value) => setState(() => day = value)),
    ],
    () async {
      final own = crop == customCropOption;
      final label = own ? custom.trim() : guide.nameOf(crop, context.lang);
      await repository.addOrnamentalPlant(
        seasonId: season,
        name: name.trim().isEmpty ? label : name,
        cropId: own ? null : crop,
        customName: own ? label : null,
        variety: variety,
        day: day,
      );
    },
  );
}
