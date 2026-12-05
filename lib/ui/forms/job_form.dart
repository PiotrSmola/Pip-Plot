// Form for recording or editing one piece of garden work that can target
// several beds of the current season at once.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/calendar_day.dart';
import '../../data/garden_database.dart';
import '../../data/garden_snapshot.dart';
import '../../data/providers.dart';
import '../common/garden_icons.dart';
import '../common/job_tools.dart';
import '../common/job_tools_section.dart';
import '../common/localized.dart';
import '../common/sheets.dart';

Future<void> showJobForm(
  BuildContext context,
  WidgetRef ref,
  GardenSnapshot snapshot, {
  Job? job,
  int? bedId,
}) {
  final beds = snapshot.currentBeds;
  if (beds.isEmpty) {
    showMessage(context, context.t.emptyBeds);
    return Future.value();
  }
  var kind = job?.kind ?? WorkKind.water;
  var day = job?.day ?? today();
  var note = job?.note ?? '';
  final selected = <int>{
    ?bedId,
    if (job != null) ...snapshot.targetBedIds(job.id),
    if (job == null && beds.length == 1) beds.single.id,
  };
  return showFormSheet(
    context,
    job == null ? context.t.addJob : context.t.edit,
    (context, setState) => [
      choiceInput(
        context.t.workType,
        kind,
        {
          for (final option in WorkKind.values)
            option: workKindLabel(option, context.t),
        },
        (v) => setState(() => kind = v),
        iconFor: (value) => WorkIcon(value, size: 24),
      ),
      dayInput(context, day, (v) => setState(() => day = v)),
      textInput(
        context,
        context.t.note,
        (v) => note = v,
        value: note,
        required: kind == WorkKind.custom,
      ),
      for (final bed in beds)
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(bed.name),
          value: selected.contains(bed.id),
          onChanged: (checked) => setState(
            () => checked == true
                ? selected.add(bed.id)
                : selected.remove(bed.id),
          ),
        ),
      JobToolsSection(key: ValueKey(kind), tools: toolsForWork(kind)),
    ],
    () => ref
        .read(repositoryProvider)
        .saveJob(
          seasonId: snapshot.selectedSeason!.id,
          kind: kind,
          day: day,
          note: note,
          bedIds: selected.toList(),
          jobId: job?.id,
        ),
  );
}
