// A weekly agenda using the same editable tasks and reminders as the task list.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/calendar_day.dart';
import '../../data/garden_snapshot.dart';
import '../common/localized.dart';
import '../common/sheets.dart';
import 'tasks_tab.dart';

class CalendarTab extends ConsumerStatefulWidget {
  const CalendarTab({required this.snapshot, super.key});

  final GardenSnapshot snapshot;

  @override
  ConsumerState<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends ConsumerState<CalendarTab> {
  static DateTime _weekOf(DateTime date) => shiftDay(date, 1 - date.weekday);
  DateTime _week = _weekOf(DateTime.now());

  void _goTo(DateTime day) => setState(() => _week = _weekOf(day));

  @override
  Widget build(BuildContext context) {
    final snapshot = widget.snapshot;
    if (snapshot.currentBeds.isEmpty) {
      return QuietState(Icons.calendar_month_outlined, context.t.emptyBeds);
    }
    final bedIds = snapshot.currentBeds.map((bed) => bed.id).toSet();
    final dates = List.generate(7, (i) => dayKey(shiftDay(_week, i)));
    final agenda = {
      for (final day in dates)
        day: snapshot.tasks.where(
          (task) => task.day == day && bedIds.contains(task.bedId),
        ),
    };
    final dateHeading = DateFormat.MMMMEEEEd(context.lang);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: context.t.calendarPrevious,
              onPressed: isValidDay(dayKey(shiftDay(_week, -7)))
                  ? () => _goTo(shiftDay(_week, -7))
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                '${context.dayLabel(dates.first)} – ${context.dayLabel(dates.last)}',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ),
            IconButton(
              tooltip: context.t.calendarNext,
              onPressed: isValidDay(dayKey(shiftDay(_week, 7)))
                  ? () => _goTo(shiftDay(_week, 7))
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            TextButton(
              onPressed: () => _goTo(DateTime.now()),
              child: Text(context.t.calendarToday),
            ),
            TextButton.icon(
              icon: const Icon(Icons.event_outlined),
              label: Text(context.t.calendarPickWeek),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: isValidDay(dayKey(_week))
                      ? _week
                      : DateTime(1800),
                  firstDate: DateTime(1800),
                  lastDate: DateTime(2250, 12, 31),
                );
                if (mounted && picked != null) _goTo(picked);
              },
            ),
          ],
        ),
        for (final day in dates) ...[
          const Divider(),
          Row(
            children: [
              Expanded(
                child: Text(
                  dateHeading.format(parseDay(day)),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: day == today() ? theme.colorScheme.primary : null,
                  ),
                ),
              ),
              IconButton(
                tooltip: context.t.addTask,
                icon: const Icon(Icons.add),
                onPressed: isValidDay(day)
                    ? () =>
                          showTaskForm(context, ref, snapshot, initialDay: day)
                    : null,
              ),
            ],
          ),
          if (agenda[day]!.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                context.t.calendarEmptyDay,
                style: theme.textTheme.bodySmall,
              ),
            ),
          for (final task in agenda[day]!)
            TaskCard(snapshot: snapshot, task: task),
        ],
      ],
    );
  }
}
