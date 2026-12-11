// Journal tab: the season's work filtered by bed and kind, with editing and
// deleting of entries.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart';
import '../../data/garden_snapshot.dart';
import '../../data/providers.dart';
import '../common/garden_icons.dart';
import '../common/localized.dart';
import '../common/sheets.dart';
import '../forms/job_form.dart';
import 'job_photos.dart';

class JournalTab extends ConsumerStatefulWidget {
  const JournalTab({required this.snapshot, super.key});

  final GardenSnapshot snapshot;

  @override
  ConsumerState<JournalTab> createState() => _JournalTabState();
}

class _JournalTabState extends ConsumerState<JournalTab> {
  static const allBeds = 0;
  static const allKinds = 'all';
  int bedFilter = allBeds;
  WorkKind? kindFilter;

  @override
  Widget build(BuildContext context) {
    final snapshot = widget.snapshot;
    final beds = snapshot.currentBeds;
    final bedId = beds.any((bed) => bed.id == bedFilter) ? bedFilter : allBeds;
    final jobs = snapshot
        .jobsOfSeason(snapshot.selectedSeason?.id)
        .where(
          (job) =>
              (kindFilter == null || kindFilter == job.kind) &&
              (bedId == allBeds ||
                  snapshot.targetBedIds(job.id).contains(bedId)),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => showJobForm(context, ref, snapshot),
          icon: const Icon(Icons.add),
          label: Text(context.t.addJob),
        ),
        const SizedBox(height: 16),
        ControlPair(
          first: choiceInput(
            context.t.beds,
            bedId,
            {
              allBeds: context.t.allBeds,
              for (final bed in beds) bed.id: bed.name,
            },
            (value) => setState(() => bedFilter = value),
            compact: true,
          ),
          second: choiceInput(
            context.t.workType,
            kindFilter?.name ?? allKinds,
            {
              allKinds: context.t.allKinds,
              for (final kind in WorkKind.values)
                kind.name: workKindLabel(kind, context.t),
            },
            (value) =>
                setState(() => kindFilter = WorkKind.values.asNameMap()[value]),
            compact: true,
            iconFor: (value) {
              final kind = WorkKind.values.asNameMap()[value];
              return kind == null ? null : WorkIcon(kind, size: 24);
            },
          ),
        ),
        const SizedBox(height: 12),
        if (jobs.isEmpty)
          QuietState(Icons.menu_book_outlined, context.t.noJobs),
        for (final job in jobs) _JobCard(snapshot: snapshot, job: job),
      ],
    );
  }
}

class _JobCard extends ConsumerWidget {
  const _JobCard({required this.snapshot, required this.job});

  final GardenSnapshot snapshot;
  final Job job;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: GardenStamp(WorkIcon(job.kind, size: 32)),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.dayLabel(job.day),
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.primary),
              ),
              const SizedBox(height: 3),
              Text(workKindLabel(job.kind, context.t)),
            ],
          ),
          subtitle: Text(
            [
              snapshot
                  .targetBedIds(job.id)
                  .map((id) => snapshot.bed(id)!.name)
                  .join(', '),
              if (job.note.isNotEmpty) job.note,
            ].join('\n'),
          ),
          onTap: () => showJobForm(context, ref, snapshot, job: job),
          trailing: PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'edit') {
                await showJobForm(context, ref, snapshot, job: job);
              } else if (await confirm(
                context,
                context.t.confirmDelete,
                context.t.remove,
              )) {
                await ref.read(repositoryProvider).deleteJob(job.id);
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'edit', child: Text(context.t.edit)),
              PopupMenuItem(value: 'delete', child: Text(context.t.remove)),
            ],
          ),
        ),
        if (snapshot.photoIdsOf(job.id) case final photos
            when photos.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final id in photos)
                  Semantics(
                    button: true,
                    label: context.t.openPhoto,
                    child: InkWell(
                      onTap: () => showJobPhoto(context, id),
                      borderRadius: BorderRadius.circular(10),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox.square(
                          dimension: 74,
                          child: JobPhotoImage(id),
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
