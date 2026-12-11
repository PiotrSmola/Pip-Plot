// Timeline of dated observations and photos for a place across harvest seasons.
import 'dart:typed_data';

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
import '../journal/job_photos.dart';

Future<void> showObservationTimeline(
  BuildContext context,
  Bed bed,
  CropGuide guide,
) => showSheet(
  context,
  context.t.observationsTitle,
  _Timeline(bed: bed, guide: guide),
);

String _kindLabel(BuildContext context, ObservationKind kind) => switch (kind) {
  ObservationKind.buds => context.t.observationBuds,
  ObservationKind.flowering => context.t.observationFlowering,
  ObservationKind.frost => context.t.observationFrost,
  ObservationKind.pests => context.t.observationPests,
  ObservationKind.note => context.t.observationNote,
};

IconData _kindIcon(ObservationKind kind) => switch (kind) {
  ObservationKind.buds => Icons.eco_outlined,
  ObservationKind.flowering => Icons.local_florist_outlined,
  ObservationKind.frost => Icons.ac_unit,
  ObservationKind.pests => Icons.bug_report_outlined,
  ObservationKind.note => Icons.notes_outlined,
};

class _Timeline extends ConsumerStatefulWidget {
  const _Timeline({required this.bed, required this.guide});

  final Bed bed;
  final CropGuide guide;

  @override
  ConsumerState<_Timeline> createState() => _TimelineState();
}

class _TimelineState extends ConsumerState<_Timeline> {
  int filter = 0;

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(snapshotProvider).valueOrNull;
    if (snapshot == null) return const SizedBox.shrink();
    final bed = snapshot.bed(widget.bed.id);
    final observations = snapshot.observationsOfPlace(widget.bed.placeId);
    final groups = <int, List<Observation>>{};
    for (final item in observations) {
      if (filter != 0 && item.kind.index + 1 != filter) continue;
      final year = snapshot
          .season(snapshot.bed(item.bedId)?.seasonId)!
          .harvestYear;
      groups.putIfAbsent(year, () => []).add(item);
    }
    final years = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.bed.name, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: bed == null ? null : () => _edit(context, snapshot, bed),
          icon: const Icon(Icons.add),
          label: Text(context.t.addObservation),
        ),
        const SizedBox(height: 12),
        if (observations.isNotEmpty)
          choiceInput(context.t.observationType, filter, {
            0: context.t.observationAllTypes,
            for (final type in ObservationKind.values)
              type.index + 1: _kindLabel(context, type),
          }, (value) => setState(() => filter = value)),
        if (years.isEmpty)
          QuietState(Icons.notes_outlined, context.t.observationEmpty),
        for (final year in years) ...[
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 4),
            child: Text(
              '$year',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          for (final item in groups[year]!) _entry(context, snapshot, item),
        ],
      ],
    );
  }

  Widget _entry(
    BuildContext context,
    GardenSnapshot snapshot,
    Observation entry,
  ) {
    final plant = snapshot.planting(entry.plantingId);
    final photos = snapshot.photoIdsOfObservation(entry.id);
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            leading: GardenStamp(
              Icon(
                _kindIcon(entry.kind),
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            title: Text(_kindLabel(context, entry.kind)),
            subtitle: Text(
              [
                context.dayLabel(entry.day),
                if (plant != null)
                  plantingName(plant, widget.guide, context.lang),
                if (plant != null && plant.variety.isNotEmpty) plant.variety,
                if (entry.note.isNotEmpty) entry.note,
              ].join('\n'),
            ),
            onTap: () =>
                _edit(context, snapshot, snapshot.bed(entry.bedId)!, entry),
            trailing: PopupMenuButton<bool>(
              itemBuilder: (context) => [
                PopupMenuItem(value: true, child: Text(context.t.edit)),
                PopupMenuItem(value: false, child: Text(context.t.remove)),
              ],
              onSelected: (edit) async {
                if (edit) {
                  await _edit(
                    context,
                    snapshot,
                    snapshot.bed(entry.bedId)!,
                    entry,
                  );
                } else {
                  final repository = ref.read(repositoryProvider);
                  if (await confirm(
                    context,
                    context.t.confirmDelete,
                    context.t.remove,
                  )) {
                    await repository.deleteObservation(entry.id);
                  }
                }
              },
            ),
          ),
          if (photos.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final id in photos)
                    Semantics(
                      button: true,
                      label: context.t.openPhoto,
                      child: InkWell(
                        onTap: () =>
                            showJobPhoto(context, id, observation: true),
                        borderRadius: BorderRadius.circular(10),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox.square(
                            dimension: 78,
                            child: JobPhotoImage(id, observation: true),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    GardenSnapshot snapshot,
    Bed bed, [
    Observation? entry,
  ]) {
    final repository = ref.read(repositoryProvider);
    final plants = snapshot.plantingsOfBed(bed.id);
    var plant = entry == null
        ? snapshot.activePlanting(bed.id)?.id ?? 0
        : entry.plantingId ?? 0;
    var kind = entry?.kind ?? ObservationKind.note;
    var day = entry?.day ?? today();
    var note = entry?.note ?? '';
    final removed = <int>{};
    final added = <Uint8List>[];
    return showFormSheet(
      context,
      entry == null ? context.t.addObservation : context.t.edit,
      (context, setState) => [
        if (plants.isNotEmpty)
          choiceInput(context.t.crop, plant, {
            0: context.t.observationPlace,
            for (final item in plants)
              item.id: [
                plantingName(item, widget.guide, context.lang),
                if (item.variety.isNotEmpty) item.variety,
                context.dayLabel(item.startDay),
              ].join(' · '),
          }, (value) => setState(() => plant = value)),
        choiceInput(
          context.t.observationType,
          kind,
          {
            for (final type in ObservationKind.values)
              type: _kindLabel(context, type),
          },
          (value) => setState(() => kind = value),
          iconFor: (type) => Icon(_kindIcon(type)),
        ),
        dayInput(context, day, (value) => setState(() => day = value)),
        textInput(
          context,
          context.t.note,
          (value) => note = value,
          value: note,
        ),
        JobPhotoInput(
          existing: entry == null
              ? const []
              : snapshot.photoIdsOfObservation(entry.id),
          removed: removed,
          added: added,
          observation: true,
        ),
      ],
      () => repository.saveObservation(
        observationId: entry?.id,
        bedId: bed.id,
        plantingId: plant == 0 ? null : plant,
        day: day,
        kind: kind,
        note: note,
        removedPhotoIds: removed.toList(),
        newPhotos: List.of(added),
      ),
    );
  }
}
