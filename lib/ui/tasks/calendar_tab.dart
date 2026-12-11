// A weekly agenda using the same editable tasks and reminders as the task list.
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/calendar_day.dart';
import '../../data/garden_database.dart';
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
  String _selectedDay = today();
  final _headings = List.generate(7, (_) => GlobalKey());

  void _goTo(DateTime day) => setState(() {
    _week = _weekOf(day);
    _selectedDay = dayKey(day);
  });

  Future<void> _showDay(String day, int index) async {
    setState(() => _selectedDay = day);
    if (_headings[index].currentContext case final heading?) {
      await Scrollable.ensureVisible(
        heading,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = widget.snapshot;
    if (snapshot.currentBeds.isEmpty) {
      return QuietState(Icons.calendar_month_outlined, context.t.emptyBeds);
    }
    final dates = List.generate(7, (i) => dayKey(shiftDay(_week, i)));
    final agenda = {for (final day in dates) day: <GardenTask>[]};
    for (final task in snapshot.tasksOfSeason(snapshot.selectedSeason?.id)) {
      agenda[task.day]?.add(task);
    }
    final dateHeading = DateFormat.MMMMEEEEd(context.lang);
    final weekday = DateFormat.E(context.lang);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Column(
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
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = math.max(
                      constraints.maxWidth / 7,
                      MediaQuery.textScalerOf(context).scale(48),
                    );
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final (index, day) in dates.indexed)
                            SizedBox(
                              width: width,
                              child: _DayButton(
                                weekday: weekday.format(parseDay(day)),
                                day: day,
                                count: agenda[day]!.length,
                                selected: day == _selectedDay,
                                onTap: isValidDay(day)
                                    ? () => _showDay(day, index)
                                    : null,
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
                const Divider(height: 18, indent: 8, endIndent: 8),
                Wrap(
                  alignment: WrapAlignment.spaceAround,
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
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final (index, day) in dates.indexed) ...[
          if (index > 0) const Divider(height: 18),
          Row(
            key: _headings[index],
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
                style: IconButton.styleFrom(
                  backgroundColor: theme.colorScheme.secondaryContainer,
                  foregroundColor: theme.colorScheme.primary,
                ),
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
            TaskCard(key: ValueKey(task.id), snapshot: snapshot, task: task),
        ],
      ],
    );
  }
}

class _DayButton extends StatelessWidget {
  const _DayButton({
    required this.weekday,
    required this.day,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String weekday;
  final String day;
  final int count;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final current = day == today();
    final foreground = selected
        ? colors.onPrimary
        : current
        ? colors.onPrimaryContainer
        : colors.onSurface;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    final date = parseDay(day);
    return Semantics(
      label: '${context.dayLabel(day)} · ${context.t.calendarTaskCount(count)}',
      button: true,
      selected: selected,
      enabled: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: selected
              ? colors.primary
              : current
              ? colors.primaryContainer
              : colors.surfaceContainerLow,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
              child: Column(
                children: [
                  Text(
                    weekday,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: foreground,
                    ),
                  ),
                  Text(
                    '${date.day}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: foreground,
                    ),
                  ),
                  const SizedBox(height: 3),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: count == 0
                          ? Colors.transparent
                          : foreground.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        count == 0 ? '' : '$count',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: foreground,
                          fontWeight: count == 0
                              ? FontWeight.normal
                              : FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
