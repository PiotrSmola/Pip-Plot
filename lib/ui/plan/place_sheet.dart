// Bottom sheet for one bed: what grows there now, its size in metres, quick
// actions, recent work and every planting the place has had across seasons.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart';
import '../../data/garden_snapshot.dart';
import '../../data/providers.dart';
import '../common/crop_icons.dart';
import '../common/localized.dart';
import '../common/measures.dart';
import '../common/sheets.dart';
import '../forms/garden_forms.dart';
import '../forms/job_form.dart';
import '../forms/planting_forms.dart';
import '../../guide/crop_guide.dart';

Future<void> showPlaceSheet(
  BuildContext context,
  WidgetRef ref,
  GardenSnapshot snapshot,
  CropGuide guide,
  Bed bed,
) {
  final active = snapshot.activePlanting(bed.id);
  final history = snapshot.placeHistory(bed.placeId);
  final jobs = snapshot.jobsOfBed(bed.id);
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
                  CropIcon(active.cropId, size: 56),
                  const SizedBox(width: 12),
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
                          '${context.t.sown} · '
                          '${context.dayLabel(active.startDay)}',
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (snapshot.plot(snapshot.season(bed.seasonId)?.plotId)
                case final plot?)
              Text(bedSizeLabel(context, plot, bed.rect)),
            const SizedBox(height: 12),
            if (active == null)
              FilledButton.icon(
                onPressed: () => then(
                  () => showSowForm(context, ref, snapshot, guide, bed: bed),
                ),
                icon: const Icon(Icons.eco_outlined),
                label: Text(context.t.addPlant),
              )
            else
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
            OutlinedButton(
              onPressed: () => then(
                () => showJobForm(context, ref, snapshot, bedId: bed.id),
              ),
              child: Text(context.t.addJob),
            ),
            if (active != null)
              TextButton(
                onPressed: () =>
                    then(() => showFinishForm(context, ref, active.id)),
                child: Text(context.t.finish),
              ),
            if (jobs.isNotEmpty) ...[
              const Divider(),
              Text(context.t.recent, style: textTheme.titleMedium),
              for (final job in jobs.take(3))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: WorkKindIcon(job.kind, size: 36),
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
                  leading: CropIcon(planting.cropId, size: 36),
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
            TextButton(
              onPressed: () =>
                  then(() => showBedForm(context, ref, snapshot, bed: bed)),
              child: Text(context.t.rename),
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
