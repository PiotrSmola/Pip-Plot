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
        choiceInput(context.t.beds, bedId, {
          allBeds: context.t.allBeds,
          for (final bed in beds) bed.id: bed.name,
        }, (value) => setState(() => bedFilter = value)),
        const SizedBox(height: 12),
        choiceInput(
          context.t.workType,
          kindFilter?.name ?? allKinds,
          {
            allKinds: context.t.allKinds,
            for (final kind in WorkKind.values)
              kind.name: workKindLabel(kind, context.t),
          },
          (value) =>
              setState(() => kindFilter = WorkKind.values.asNameMap()[value]),
          iconFor: (value) {
            final kind = WorkKind.values.asNameMap()[value];
            return kind == null ? null : WorkIcon(kind, size: 24);
          },
        ),
        const SizedBox(height: 14),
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
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
        child: WorkIcon(job.kind),
      ),
      title: Text(workKindLabel(job.kind, context.t)),
      subtitle: Text(
        [
          context.dayLabel(job.day),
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
  );
}
