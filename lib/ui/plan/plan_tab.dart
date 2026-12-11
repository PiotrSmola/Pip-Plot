// Plan tab: welcome for a new garden, then the season's grid plan with zoom
// buttons or list of beds, the edit-mode toggle and adding a bed.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart';
import '../../data/garden_snapshot.dart';
import '../../data/providers.dart';
import '../common/garden_icons.dart';
import '../common/garden_welcome.dart';
import '../common/localized.dart';
import '../common/sheets.dart';
import '../forms/garden_forms.dart';
import '../../guide/crop_guide.dart';
import 'garden_map.dart';
import 'place_sheet.dart';

class PlanTab extends ConsumerStatefulWidget {
  const PlanTab({required this.snapshot, required this.guide, super.key});

  final GardenSnapshot snapshot;
  final CropGuide guide;

  @override
  ConsumerState<PlanTab> createState() => _PlanTabState();
}

class _PlanTabState extends ConsumerState<PlanTab> {
  bool showList = false;
  bool editing = false;
  final mapController = GardenMapController();

  @override
  Widget build(BuildContext context) {
    final snapshot = widget.snapshot;
    if (snapshot.selectedPlot == null) return const GardenWelcome();
    final beds = snapshot.currentBeds;
    String cropOf(Bed bed) => switch (snapshot.activePlanting(bed.id)) {
      final planting? => plantingName(planting, widget.guide, context.lang),
      null => context.t.empty,
    };
    final zoomControls = Wrap(
      alignment: WrapAlignment.end,
      children: [
        IconButton(
          tooltip: context.t.zoomOut,
          icon: const Icon(Icons.zoom_out),
          onPressed: mapController.zoomOut,
        ),
        IconButton(
          tooltip: context.t.zoomIn,
          icon: const Icon(Icons.zoom_in),
          onPressed: mapController.zoomIn,
        ),
        IconButton(
          tooltip: context.t.zoomFit,
          icon: const Icon(Icons.fit_screen_outlined),
          onPressed: mapController.fit,
        ),
      ],
    );
    final addPlace = FilledButton.icon(
      onPressed: () => showBedForm(context, ref, snapshot),
      icon: const Icon(Icons.add),
      label: Text(context.t.addBed),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  icon: const Icon(Icons.grid_view_outlined),
                  label: Text(context.t.map),
                ),
                ButtonSegment(
                  value: true,
                  icon: const Icon(Icons.format_list_bulleted),
                  label: Text(context.t.list),
                ),
              ],
              showSelectedIcon: false,
              selected: {showList},
              onSelectionChanged: (value) => setState(() {
                showList = value.first;
                editing = false;
              }),
            ),
            if (!showList)
              TextButton.icon(
                icon: Icon(editing ? Icons.check : Icons.edit_outlined),
                label: Text(editing ? context.t.done : context.t.edit),
                onPressed: () => setState(() => editing = !editing),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (editing) ...[
          zoomControls,
          addPlace,
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(context.t.editHint),
          ),
        ],
        if (!showList)
          GardenMap(
            key: ValueKey(snapshot.selectedSeason!.id),
            controller: mapController,
            snapshot: snapshot,
            editing: editing,
            labelOf: (bed) => [
              bed.name,
              if (snapshot.activePlanting(bed.id) case final planting?)
                plantingName(planting, widget.guide, context.lang),
            ].join(' · '),
            onBedTap: _openBed,
            onDraw: (rect) => showBedForm(context, ref, snapshot, rect: rect),
            onMove: (bed, rect) async {
              try {
                await ref
                    .read(repositoryProvider)
                    .saveBed(
                      seasonId: bed.seasonId,
                      name: bed.name,
                      rect: rect,
                      bedId: bed.id,
                    );
              } catch (error) {
                if (context.mounted) {
                  showMessage(context, problemMessage(error, context.t));
                }
              }
            },
          ),
        if (showList)
          for (final bed in beds)
            Card(
              child: ListTile(
                leading: switch (snapshot.activePlanting(bed.id)) {
                  final planting? => GardenStamp(
                    CropIcon(planting.cropId, size: 34),
                  ),
                  null => Icon(
                    Icons.crop_square_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                },
                title: Text(bed.name),
                subtitle: Text(cropOf(bed)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openBed(bed),
              ),
            ),
        if (beds.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(context.t.emptyBeds),
          ),
        if (!editing) ...[
          const SizedBox(height: 14),
          if (showList)
            addPlace
          else
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >=
                    150 + MediaQuery.textScalerOf(context).scale(184)) {
                  return Row(
                    children: [
                      Expanded(child: addPlace),
                      const SizedBox(width: 8),
                      zoomControls,
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [zoomControls, addPlace],
                );
              },
            ),
        ],
      ],
    );
  }

  void _openBed(Bed bed) =>
      showPlaceSheet(context, ref, widget.snapshot, widget.guide, bed);
}
