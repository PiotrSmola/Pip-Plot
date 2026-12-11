// Bottom sheet for one bed: what grows there now, its size in metres, quick
// actions, recent work and every planting the place has had across seasons.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart';
import '../../data/garden_snapshot.dart';
import '../../data/providers.dart';
import '../common/garden_icons.dart';
import '../common/localized.dart';
import '../common/measures.dart';
import '../common/sheets.dart';
import '../forms/garden_forms.dart';
import '../forms/job_form.dart';
import '../forms/planting_forms.dart';
import '../tasks/tasks_tab.dart';
import '../observations/observation_timeline.dart';
import 'rotation_sheet.dart';
import '../journal/job_photos.dart';
import '../../guide/crop_guide.dart';
import '../../guide/guide_tab.dart';

Future<void> showPlaceSheet(
  BuildContext context,
  WidgetRef ref,
  GardenSnapshot snapshot,
  CropGuide guide,
  Bed bed,
) {
  final plot = snapshot.plot(snapshot.season(bed.seasonId)?.plotId)!;
  final ornamental = plot.ornamental;
  final active = snapshot.activePlanting(bed.id);
  final history = snapshot.placeHistory(bed.placeId);
  final historyBeds = ornamental
      ? snapshot.beds
            .where((item) => item.placeId == bed.placeId)
            .map((item) => item.id)
      : [bed.id];
  final jobs = {
    for (final id in historyBeds)
      for (final job in snapshot.jobsOfBed(id)) job.id: job,
  }.values.toList()..sort((a, b) => b.day.compareTo(a.day));
  final tasks = ornamental
      ? snapshot.tasks
            .where((task) => task.bedId == bed.id && task.completedDay == null)
            .toList()
      : <GardenTask>[];
  tasks.sort((a, b) => a.day.compareTo(b.day));
  String plantingTitle(Planting planting) => [
    plantingName(planting, guide, context.lang),
    if (planting.variety.isNotEmpty) planting.variety,
  ].join(' · ');
  return showSheet(
    context,
    bed.name,
    Builder(
      builder: (sheetContext) {
        void then(VoidCallback action) {
          Navigator.pop(sheetContext);
          action();
        }

        final textTheme = Theme.of(context).textTheme;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (active != null) ...[
                  GardenStamp(CropIcon(active.cropId, size: 38)),
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        active == null
                            ? context.t.empty
                            : plantingTitle(active),
                        style: textTheme.titleLarge,
                      ),
                      if (active != null)
                        Text(
                          '${context.t.sown} · ${context.dayLabel(active.startDay)}',
                        ),
                      if (!ornamental)
                        Text(
                          bedSizeLabel(context, plot, bed.rect),
                          style: textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (active == null)
              FilledButton.icon(
                onPressed: () => then(
                  () => showSowForm(context, ref, snapshot, guide, bed: bed),
                ),
                icon: const Icon(Icons.eco_outlined),
                label: Text(context.t.addPlant),
              )
            else if (!ornamental)
              FilledButton.icon(
                onPressed: () => then(
                  () => showHarvestForm(
                    context,
                    ref,
                    snapshot,
                    guide,
                    plantingId: active.id,
                  ),
                ),
                icon: const Icon(Icons.shopping_basket_outlined),
                label: Text(context.t.addHarvest),
              ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => then(
                () => showJobForm(context, ref, snapshot, bedId: bed.id),
              ),
              child: Text(context.t.addJob),
            ),
            if (ornamental) const SizedBox(height: 8),
            if (guide.byId(active?.cropId ?? '') case final crop?
                when ornamental)
              OutlinedButton.icon(
                onPressed: () =>
                    then(() => showCropCard(context, guide, crop, null)),
                icon: const Icon(Icons.eco_outlined),
                label: Text(context.t.atlas),
              ),
            if (ornamental) const SizedBox(height: 8),
            if (ornamental)
              OutlinedButton.icon(
                onPressed: () => then(
                  () => showTaskForm(context, ref, snapshot, bedId: bed.id),
                ),
                icon: const Icon(Icons.checklist),
                label: Text(context.t.planForPlace),
              ),
            if (active != null)
              TextButton(
                onPressed: () =>
                    then(() => showFinishForm(context, ref, active.id)),
                child: Text(context.t.finish),
              ),
            const SizedBox(height: 8),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    onTap: () => then(
                      () => showObservationTimeline(context, bed, guide),
                    ),
                    leading: const Icon(Icons.notes_outlined),
                    title: Text(context.t.observationsTitle),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                  if (!ornamental) ...[
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      onTap: () => then(
                        () =>
                            showRotationHistory(context, snapshot, guide, bed),
                      ),
                      leading: const Icon(Icons.history),
                      title: Text(context.t.rotationTitle),
                      trailing: const Icon(Icons.chevron_right),
                    ),
                  ],
                ],
              ),
            ),
            if (tasks.isNotEmpty) ...[
              const Divider(),
              Text(context.t.tasksTitle, style: textTheme.titleMedium),
              for (final task in tasks)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: GardenStamp(WorkIcon(task.kind, size: 31)),
                  title: Text(workKindLabel(task.kind, context.t)),
                  subtitle: Text(
                    [
                      context.dayLabel(task.day),
                      if (task.note.isNotEmpty) task.note,
                    ].join(' · '),
                  ),
                  onTap: () => then(
                    () => showTaskForm(context, ref, snapshot, task: task),
                  ),
                ),
            ],
            if (jobs.isNotEmpty) ...[
              const Divider(),
              Text(context.t.recent, style: textTheme.titleMedium),
              for (final job in jobs.take(3))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: GardenStamp(WorkIcon(job.kind, size: 31)),
                  title: Text(workKindLabel(job.kind, context.t)),
                  subtitle: Text(
                    [
                      context.dayLabel(job.day),
                      if (job.note.isNotEmpty) job.note,
                    ].join(' · '),
                  ),
                ),
            ],
            if (history.isNotEmpty) ...[
              const Divider(),
              Text(context.t.history, style: textTheme.titleMedium),
              for (final planting in history)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CropIcon(planting.cropId),
                  title: Text(plantingTitle(planting)),
                  subtitle: Text(
                    [
                      context.dayLabel(planting.startDay),
                      if (planting.endDay case final end?)
                        context.dayLabel(end),
                    ].join(' → '),
                  ),
                ),
            ],
            if (ornamental)
              for (final job in jobs)
                for (final photoId in snapshot.photoIdsOf(job.id))
                  ListTile(
                    leading: const Icon(Icons.photo_outlined),
                    title: Text(context.t.openPhoto),
                    subtitle: Text(context.dayLabel(job.day)),
                    onTap: () => showJobPhoto(sheetContext, photoId),
                  ),
            if (!ornamental)
              TextButton(
                onPressed: () =>
                    then(() => showBedForm(context, ref, snapshot, bed: bed)),
                child: Text(context.t.editBed),
              ),
            if (!snapshot.hasHistory(bed.id))
              TextButton(
                onPressed: () async {
                  if (!await confirm(
                        sheetContext,
                        context.t.removeBed,
                        context.t.remove,
                      ) ||
                      !sheetContext.mounted) {
                    return;
                  }
                  try {
                    await ref.read(repositoryProvider).removeBed(bed.id);
                    if (sheetContext.mounted) Navigator.pop(sheetContext);
                  } catch (error) {
                    if (context.mounted) {
                      showMessage(context, problemMessage(error, context.t));
                    }
                  }
                },
                child: Text(context.t.removeBed),
              ),
          ],
        );
      },
    ),
  );
}
