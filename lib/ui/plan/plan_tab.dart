// Plan tab: welcome for a new garden, then the season's grid plan with zoom
// buttons or list of beds, the edit-mode toggle and adding a bed.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/garden_database.dart';
import '../../data/garden_snapshot.dart';
import '../../data/providers.dart';
import '../common/crop_icons.dart';
import '../common/localized.dart';
import '../common/sheets.dart';
import '../forms/garden_forms.dart';
import '../../guide/crop_guide.dart';
import 'garden_illustration.dart';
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
    if (snapshot.selectedPlot == null) return _Welcome(ref: ref);
    final beds = snapshot.currentBeds;
    String cropOf(Bed bed) => switch (snapshot.activePlanting(bed.id)) {
      final planting? => plantingName(planting, widget.guide, context.lang),
      null => context.t.empty,
    };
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
        if (editing)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(context.t.editHint),
          ),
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
        if (!showList)
          Wrap(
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
          )
        else
          for (final bed in beds)
            Card(
              child: ListTile(
                leading: switch (snapshot.activePlanting(bed.id)) {
                  final planting? => CropIcon(planting.cropId, size: 40),
                  null => Icon(
                    Icons.grass,
                    color: bedColors[bed.placeId % bedColors.length],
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
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => showBedForm(context, ref, snapshot),
          icon: const Icon(Icons.add),
          label: Text(context.t.addBed),
        ),
      ],
    );
  }

  void _openBed(Bed bed) =>
      showPlaceSheet(context, ref, widget.snapshot, widget.guide, bed);
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.ref});

  final WidgetRef ref;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ClipRRect(
        borderRadius: BorderRadius.all(Radius.circular(18)),
        child: AspectRatio(
          aspectRatio: 1.9,
          child: CustomPaint(painter: GardenIllustration()),
        ),
      ),
      const SizedBox(height: 24),
      Text(context.t.welcome, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      Text(context.t.welcomeText),
      const SizedBox(height: 18),
      FilledButton.icon(
        onPressed: () => showPlotForm(context, ref),
        icon: const Icon(Icons.add),
        label: Text(context.t.newPlot),
      ),
    ],
  );
}
