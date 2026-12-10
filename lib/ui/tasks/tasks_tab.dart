// Plan work for one bed, set an offline reminder and record completed work.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/calendar_day.dart';
import '../../data/garden_database.dart';
import '../../data/garden_device.dart';
import '../../data/garden_exception.dart';
import '../../data/garden_snapshot.dart';
import '../../data/providers.dart';
import '../common/garden_icons.dart';
import '../common/localized.dart';
import '../common/sheets.dart';

class TasksTab extends ConsumerWidget {
  const TasksTab({required this.snapshot, this.onCalendar, super.key});

  final GardenSnapshot snapshot;
  final VoidCallback? onCalendar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final beds = {for (final bed in snapshot.currentBeds) bed.id: bed};
    if (beds.isEmpty) {
      return QuietState(Icons.checklist_outlined, context.t.emptyBeds);
    }

    final tasks =
        snapshot.tasks.where((task) => beds.containsKey(task.bedId)).toList()
          ..sort((a, b) {
            final dayOrder = a.day.compareTo(b.day);
            return dayOrder != 0 ? dayOrder : a.id.compareTo(b.id);
          });
    final pending = tasks.where((task) => task.completedDay == null).toList();
    final done = tasks.where((task) => task.completedDay != null).toList()
      ..sort((a, b) => b.completedDay!.compareTo(a.completedDay!));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => showTaskForm(context, ref, snapshot),
          icon: const Icon(Icons.add),
          label: Text(context.t.addTask),
        ),
        if (onCalendar != null)
          OutlinedButton.icon(
            onPressed: onCalendar,
            icon: const Icon(Icons.calendar_month_outlined),
            label: Text(context.t.calendarTitle),
          ),
        const SizedBox(height: 12),
        if (pending.isEmpty)
          QuietState(Icons.checklist_outlined, context.t.noTasks),
        for (final task in pending) TaskCard(snapshot: snapshot, task: task),
        if (done.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            context.t.completedTasks,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          for (final task in done) TaskCard(snapshot: snapshot, task: task),
        ],
      ],
    );
  }
}

class TaskCard extends ConsumerWidget {
  const TaskCard({required this.snapshot, required this.task, super.key});

  final GardenSnapshot snapshot;
  final GardenTask task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bed = snapshot.bed(task.bedId)!;
    final repository = ref.read(repositoryProvider);
    final completed = task.completedDay;
    final minute = task.reminderMinute;
    final due = task.day.compareTo(today());
    final labels = [
      bed.name,
      if (completed != null)
        '${context.t.completedTasks} · ${context.dayLabel(completed)}'
      else ...[
        '${context.t.dueDate} · ${context.dayLabel(task.day)}',
        if (due < 0) context.t.overdueTask,
        if (due == 0) context.t.dueToday,
        if (minute != null)
          '${context.t.taskReminder} · ${_timeOf(minute).format(context)}',
      ],
      if (task.repeatGroup != null) context.t.taskRepeated,
      if (task.note.isNotEmpty) task.note,
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WorkIcon(task.kind),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        workKindLabel(task.kind, context.t),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      for (final label in labels) Text(label),
                    ],
                  ),
                ),
                PopupMenuButton<_TaskAction>(
                  itemBuilder: (context) => [
                    if (completed == null)
                      PopupMenuItem(
                        value: _TaskAction.edit,
                        child: Text(context.t.edit),
                      ),
                    PopupMenuItem(
                      value: _TaskAction.remove,
                      child: Text(
                        task.repeatGroup != null && completed == null
                            ? context.t.skipOccurrence
                            : context.t.remove,
                      ),
                    ),
                    if (task.repeatGroup != null && completed == null)
                      PopupMenuItem(
                        value: _TaskAction.stop,
                        child: Text(context.t.stopSeries),
                      ),
                  ],
                  onSelected: (action) async {
                    switch (action) {
                      case _TaskAction.edit:
                        await showTaskForm(context, ref, snapshot, task: task);
                      case _TaskAction.remove:
                        if (task.repeatGroup != null && completed == null ||
                            await confirm(
                              context,
                              context.t.confirmDelete,
                              context.t.remove,
                            )) {
                          await repository.deleteTask(task.id);
                        }
                      case _TaskAction.stop:
                        if (await confirm(
                          context,
                          context.t.stopSeries,
                          context.t.stopSeries,
                          body: context.t.stopSeriesBody,
                        )) {
                          await repository.stopTaskSeries(task.id);
                        }
                    }
                  },
                ),
              ],
            ),
            if (completed == null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  icon: const Icon(Icons.check),
                  label: Text(context.t.completeTask),
                  onPressed: () async {
                    try {
                      await repository.completeTask(task.id, today());
                      if (context.mounted) {
                        showMessage(context, context.t.taskLogged);
                      }
                    } catch (error) {
                      if (context.mounted) {
                        showMessage(context, problemMessage(error, context.t));
                      }
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

enum _TaskAction { edit, remove, stop }

TimeOfDay _timeOf(int minute) =>
    TimeOfDay(hour: minute ~/ 60, minute: minute % 60);

Future<void> showTaskForm(
  BuildContext context,
  WidgetRef ref,
  GardenSnapshot snapshot, {
  GardenTask? task,
  int? bedId,
  String? initialDay,
  WorkKind? initialKind,
  String? initialNote,
}) {
  final repository = ref.read(repositoryProvider);
  final beds = snapshot.currentBeds;
  if (beds.isEmpty) {
    showMessage(context, context.t.emptyBeds);
    return Future.value();
  }
  final season = snapshot.selectedSeason!.id;
  var bed = task?.bedId ?? bedId ?? beds.first.id;
  var kind = task?.kind ?? initialKind ?? WorkKind.water;
  var day = task?.day ?? initialDay ?? today();
  var note = task?.note ?? initialNote ?? '';
  var remind = task?.reminderMinute != null;
  var time = _timeOf(task?.reminderMinute ?? 9 * 60);
  var repeat = false;
  var interval = '7';
  var end = dayKey(shiftDay(parseDay(day), 28));
  return showFormSheet(
    context,
    task == null ? context.t.addTask : context.t.edit,
    (context, setState) => [
      choiceInput(context.t.beds, bed, {
        for (final item in beds) item.id: item.name,
      }, (value) => setState(() => bed = value)),
      choiceInput(
        context.t.workType,
        kind,
        {
          for (final option in WorkKind.values)
            option: workKindLabel(option, context.t),
        },
        (value) => setState(() => kind = value),
        iconFor: (value) => WorkIcon(value, size: 24),
      ),
      dayInput(
        context,
        day,
        (value) => setState(() => day = value),
        label: context.t.dueDate,
      ),
      if (task == null)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.t.taskRepeat),
          value: repeat,
          onChanged: (value) => setState(() {
            repeat = value;
            if (value) end = dayKey(shiftDay(parseDay(day), 28));
          }),
        ),
      if (repeat) ...[
        textInput(
          context,
          context.t.repeatInterval,
          (value) => interval = value,
          value: interval,
          numeric: true,
          required: true,
        ),
        dayInput(
          context,
          end,
          (value) => setState(() => end = value),
          label: context.t.repeatUntil,
        ),
      ],
      textInput(
        context,
        context.t.note,
        (value) => note = value,
        value: note,
        required: kind == WorkKind.custom,
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(context.t.taskReminder),
        value: remind,
        onChanged: (enabled) async {
          if (!enabled) {
            setState(() => remind = false);
            return;
          }
          try {
            final allowed = await requestReminderPermission();
            if (!context.mounted) return;
            if (allowed) {
              setState(() => remind = true);
            } else {
              showMessage(context, context.t.reminderPermission);
            }
          } catch (_) {
            if (context.mounted) showMessage(context, context.t.reminderError);
          }
        },
      ),
      if (remind)
        OutlinedButton.icon(
          icon: const Icon(Icons.schedule),
          label: Text('${context.t.reminderTime} · ${time.format(context)}'),
          onPressed: () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: time,
            );
            if (picked != null && context.mounted) {
              setState(() => time = picked);
            }
          },
        ),
    ],
    () async {
      final date = parseDay(day);
      if (remind &&
          !DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          ).isAfter(DateTime.now())) {
        throw const GardenException(GardenProblem.reminderPast);
      }
      final every = int.tryParse(interval.trim());
      if (repeat && every == null) {
        throw const GardenException(GardenProblem.invalidSeries);
      }
      await repository.saveTask(
        taskId: task?.id,
        seasonId: season,
        bedId: bed,
        kind: kind,
        day: day,
        note: note,
        reminderMinute: remind ? time.hour * 60 + time.minute : null,
        repeatEvery: repeat ? every : null,
        repeatUntil: repeat ? end : null,
      );
    },
  );
}
