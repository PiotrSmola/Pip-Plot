// Overview tab: a season summary, then short lists of crops that may
// be ready, crops growing with days since sowing, free places and recent work,
// chips for this month's sowing windows and crop notes, details on tap. The
// current day refreshes at local midnight and when the app resumes.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/calendar_day.dart';
import '../../data/garden_database.dart';
import '../../data/garden_snapshot.dart';
import '../../guide/crop_guide.dart';
import '../../guide/guide_tab.dart';
import '../../l10n/strings.dart';
import '../common/garden_icons.dart';
import '../common/garden_welcome.dart';
import '../common/localized.dart';
import '../common/sheets.dart';
import '../forms/garden_forms.dart';
import '../forms/job_form.dart';
import '../forms/planting_forms.dart';
import '../ornamental/ornamental_tab.dart';
import '../tasks/tasks_tab.dart';
import 'overview_model.dart';

final overviewTodayProvider = Provider<String>((ref) => today());

const _collapsedRows = 3;
const _recentDays = 6;

class OverviewTab extends ConsumerStatefulWidget {
  const OverviewTab({
    required this.snapshot,
    required this.guide,
    this.onCalendar,
    super.key,
  });

  final GardenSnapshot snapshot;
  final CropGuide guide;
  final VoidCallback? onCalendar;

  @override
  ConsumerState<OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends ConsumerState<OverviewTab> {
  late final AppLifecycleListener _lifecycle;
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refreshToday);
    _scheduleMidnight();
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(
      midnight.difference(now) + const Duration(seconds: 1),
      _refreshToday,
    );
  }

  void _refreshToday() {
    ref.invalidate(overviewTodayProvider);
    _scheduleMidnight();
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = widget.snapshot;
    final guide = widget.guide;
    final model = buildOverview(
      snapshot,
      guide,
      ref.watch(overviewTodayProvider),
    );
    final t = context.t;
    final theme = Theme.of(context);
    final today = model.today;
    final pending = snapshot
        .tasksOfSeason(snapshot.selectedSeason?.id)
        .where((task) => task.completedDay == null);
    final due = [
      ...pending.where((task) => task.day == today),
      ...pending.where((task) => task.day.compareTo(today) < 0),
    ];
    void sow({Bed? bed, String? cropId}) => showSowForm(
      context,
      ref,
      snapshot,
      guide,
      bed: bed,
      cropId: cropId,
      day: today,
    );
    void openPlanting(HarvestOutlook item) =>
        _showPlantingSheet(context, ref, snapshot, guide, item, today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (model.hasPlot) ...[
          Text(
            t.overviewToday(context.dayLabel(today)),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (!model.hasPlot)
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: MediaQuery.sizeOf(context).height * .87,
            ),
            child: const GardenWelcome(),
          )
        else if (model.bedCount == 0)
          _FirstStep(
            text: snapshot.selectedPlot!.ornamental
                ? t.emptyCollection
                : t.overviewNoBeds,
            action: snapshot.selectedPlot!.ornamental
                ? t.addOrnamental
                : t.addBed,
            onPressed: () => snapshot.selectedPlot!.ornamental
                ? showOrnamentalPlantForm(context, ref, snapshot, guide)
                : showBedForm(context, ref, snapshot),
          )
        else ...[
          _SeasonSummary(model),
          _ListSection(
            key: ValueKey(('due', snapshot.selectedSeason?.id)),
            title: t.dailyGarden,
            action: widget.onCalendar == null
                ? null
                : TextButton.icon(
                    onPressed: widget.onCalendar,
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: Text(t.calendarTitle),
                  ),
            rows: [
              for (final task in due)
                TaskCard(
                  key: ValueKey(task.id),
                  snapshot: snapshot,
                  task: task,
                  asOfDay: today,
                ),
            ],
            empty: t.dailyGardenEmpty,
          ),
          if (model.growingCount == 0)
            _FirstStep(
              text: t.overviewNothingGrowing,
              action: t.addPlant,
              onPressed: sow,
            ),
          if (model.ready.isNotEmpty)
            _ListSection(
              title: t.overviewReadyTitle,
              rows: [
                for (final item in model.ready)
                  _PlantingRow(
                    item: item,
                    guide: guide,
                    today: today,
                    onTap: () => openPlanting(item),
                  ),
              ],
            ),
          if (model.growing.isNotEmpty)
            _ListSection(
              title: t.overviewGrowingTitle,
              rows: [
                for (final item in model.growing)
                  _PlantingRow(
                    item: item,
                    guide: guide,
                    today: today,
                    onTap: () => openPlanting(item),
                  ),
              ],
            ),
          if (model.freePlaces.isNotEmpty)
            _ListSection(
              title: t.overviewFreeTitle,
              rows: [
                for (final item in model.freePlaces)
                  _Row(
                    icon: const Icon(Icons.crop_square_outlined, size: 20),
                    title: item.bed.name,
                    subtitle: switch (item.lastSowingDay) {
                      final day? => t.overviewLastSown(
                        _when(context, day, today),
                      ),
                      null => t.overviewNotSown,
                    },
                    onTap: () => sow(bed: item.bed),
                  ),
              ],
            ),
          _ListSection(
            title: t.recent,
            action: TextButton.icon(
              onPressed: () => showJobForm(context, ref, snapshot),
              icon: const Icon(Icons.add),
              label: Text(t.addJob),
            ),
            rows: [
              for (final job in model.jobs)
                _Row(
                  icon: WorkIcon(job.kind, size: 26),
                  title:
                      '${_jobLabel(job, t)} · '
                      '${_when(context, job.day, today)}',
                  subtitle: [
                    for (final id in snapshot.targetBedIds(job.id))
                      if (snapshot.bed(id) case final bed?) bed.name,
                  ].join(', '),
                  onTap: () => showJobForm(context, ref, snapshot, job: job),
                ),
            ],
            empty: t.overviewNoJobs,
          ),
        ],
        if (model.sowingNow.isNotEmpty)
          _ChipSection(
            title: t.overviewMonthTitle,
            onLandscape: !model.hasPlot,
            chips: [
              for (final item in model.sowingNow)
                _Chip(
                  highlighted: item.growing,
                  label: t.overviewSowChip(
                    item.crop.name(context.lang),
                    _monthSpan(context, item.months),
                  ),
                  onTap: () => showCropCard(
                    context,
                    guide,
                    item.crop,
                    (cropId) => sow(cropId: cropId),
                  ),
                ),
            ],
          ),
        if (model.cropNotes.isNotEmpty)
          _ChipSection(
            title: t.overviewNotesTitle,
            chips: [
              for (final notes in model.cropNotes)
                for (final (topic, facts) in [
                  (t.overviewTips, notes.content.tips),
                  (
                    t.overviewFertiliserOrganic,
                    notes.content.fertiliserOrganic,
                  ),
                  (
                    t.overviewFertiliserConventional,
                    notes.content.fertiliserConventional,
                  ),
                  (t.overviewPests, notes.content.pests),
                ])
                  if (facts.isNotEmpty)
                    _Chip(
                      label: t.overviewNotesChip(
                        notes.crop.name(context.lang),
                        topic,
                        facts.length,
                      ),
                      onTap: () => showSheet(
                        context,
                        '${notes.crop.name(context.lang)}: $topic',
                        _Facts(guide: guide, facts: facts),
                      ),
                    ),
            ],
          ),
      ],
    );
  }
}

class _SeasonSummary extends StatelessWidget {
  const _SeasonSummary(this.model);
  final OverviewModel model;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = Theme.of(context);
    final items = [
      (model.growingCount, t.statCrops, const CropIcon(null, size: 32)),
      (model.ready.length, t.statReady, const CropIcon('tomato', size: 32)),
      (
        model.freePlaces.length,
        t.statFree,
        const WorkIcon(WorkKind.sow, size: 32),
      ),
    ];
    return Semantics(
      container: true,
      label: _summary(context, model),
      excludeSemantics: true,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
          child: Column(
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final stacked =
                      constraints.maxWidth <
                      MediaQuery.textScalerOf(context).scale(296);
                  final stats = <Widget>[];
                  for (final (count, title, icon) in items) {
                    final number = Text(
                      '$count',
                      style: theme.textTheme.headlineSmall,
                    );
                    final label = Text(
                      title,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    );
                    stats.add(
                      stacked
                          ? Row(
                              spacing: 10,
                              children: [
                                icon,
                                number,
                                Flexible(child: label),
                              ],
                            )
                          : Expanded(
                              child: Column(
                                spacing: 3,
                                children: [
                                  Wrap(
                                    alignment: WrapAlignment.center,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 7,
                                    children: [icon, number],
                                  ),
                                  label,
                                ],
                              ),
                            ),
                    );
                  }
                  if (stacked) return Column(spacing: 8, children: stats);
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (index, stat) in stats.indexed) ...[
                        if (index > 0)
                          const SizedBox(
                            height: 52,
                            child: VerticalDivider(width: 6, indent: 5),
                          ),
                        stat,
                      ],
                    ],
                  );
                },
              ),
              if (model.lastJob case final job?) ...[
                const Divider(height: 22),
                Row(
                  children: [
                    Icon(
                      Icons.history,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        toBeginningOfSentenceCase(
                          t.overviewSummaryLastJob(
                            _jobLabel(job, t, lowercase: true),
                            _when(context, job.day, model.today),
                          ),
                          context.lang,
                        ),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String _summary(BuildContext context, OverviewModel model) {
  final t = context.t;
  final free = model.freePlaces.length;
  return [
    t.overviewSummaryGrowing(model.growingCount),
    if (model.ready.isNotEmpty) t.overviewSummaryReady(model.ready.length),
    if (free > 0) t.overviewSummaryFree(free),
    if (model.lastJob case final job?)
      t.overviewSummaryLastJob(
        _jobLabel(job, t, lowercase: true),
        _when(context, job.day, model.today),
      ),
  ].join(' · ');
}

String _dayText(BuildContext context, String day, String today) =>
    day.substring(0, 4) == today.substring(0, 4)
    ? context.dayLabel(day)
    : DateFormat.yMMMEd(context.lang).format(parseDay(day));

String _when(BuildContext context, String day, String today) {
  final days = daysBetween(day, today);
  return days >= 0 && days <= _recentDays
      ? context.t.overviewAgo(days)
      : _dayText(context, day, today);
}

String _monthSpan(BuildContext context, List<int> months) {
  final names = DateFormat.LLLL(context.lang);
  String name(int month) => names.format(DateTime(2000, month));
  return months.length == 1
      ? name(months.first)
      : '${name(months.first)}–${name(months.last)}';
}

String _monthOf(BuildContext context, DateTime month) =>
    DateFormat.MMMM(context.lang).dateSymbols.MONTHS[month.month - 1];

String _shortSpan(BuildContext context, MonthSpan span, int year) {
  final names = DateFormat.LLL(context.lang);
  final months = span.start == span.end
      ? names.format(span.start)
      : '${names.format(span.start)}–${names.format(span.end)}';
  return span.end.year == year ? months : '$months ${span.end.year}';
}

String _jobLabel(Job job, Strings t, {bool lowercase = false}) {
  if (job.kind == WorkKind.custom && job.note.trim().isNotEmpty) {
    return job.note.trim();
  }
  final label = workKindLabel(job.kind, t);
  return lowercase ? label.toLowerCase() : label;
}

String _sourcesLine(
  BuildContext context,
  CropGuide guide,
  List<CropFact> facts,
) => {
  for (final fact in facts)
    context.t.guideSourceLine(
      guide.sourceById(fact.sourceId)?.title ?? fact.sourceId,
      fact.page,
    ),
}.join('\n');

void _showPlantingSheet(
  BuildContext context,
  WidgetRef ref,
  GardenSnapshot snapshot,
  CropGuide guide,
  HarvestOutlook item,
  String today,
) {
  final t = context.t;
  final planting = item.planting;
  final theme = Theme.of(context);
  final muted = theme.textTheme.bodySmall?.copyWith(
    color: theme.colorScheme.onSurfaceVariant,
  );
  final days = item.daysSinceSowing;
  showSheet(
    context,
    [
      plantingName(planting, guide, context.lang),
      if (planting.variety.isNotEmpty) planting.variety,
    ].join(' · '),
    Builder(
      builder: (sheetContext) {
        void then(VoidCallback action) {
          Navigator.pop(sheetContext);
          action();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(item.bed.name),
            Text(
              [
                '${t.sown} · ${_dayText(context, planting.startDay, today)}',
                if (days >= 0) t.overviewDaysSinceSowing(days),
              ].join(' · '),
            ),
            if (item.harvestCount > 0)
              Text(t.overviewHarvestCount(item.harvestCount)),
            const SizedBox(height: 12),
            if (item.mayBeReady)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: _Badge(t.overviewReadyTitle),
              ),
            if (item.facts.isNotEmpty) ...[
              Text(switch (item.window) {
                HarvestWindow.open => t.overviewWindowOpen,
                HarvestWindow.passed => t.overviewWindowPassed,
                _ => t.overviewWindowNext,
              }),
              _Facts(guide: guide, facts: item.facts),
            ],
            if (item.window == HarvestWindow.noGuideMonths)
              Text(t.overviewNoGuideMonths, style: muted),
            if (item.window == HarvestWindow.customCrop)
              Text(t.overviewCustomCrop, style: muted),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => then(
                () => showHarvestForm(
                  context,
                  ref,
                  snapshot,
                  guide,
                  plantingId: planting.id,
                ),
              ),
              icon: const Icon(Icons.shopping_basket_outlined),
              label: Text(t.addHarvest),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => then(
                () => showJobForm(context, ref, snapshot, bedId: item.bed.id),
              ),
              icon: const Icon(Icons.add),
              label: Text(t.addJob),
            ),
          ],
        );
      },
    ),
  );
}

class _Facts extends StatelessWidget {
  const _Facts({required this.guide, required this.facts});

  final CropGuide guide;
  final List<CropFact> facts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lang = context.lang;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final fact in facts)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '• ${context.t.overviewFactWithContext(fact.label.of(lang), fact.value.of(lang), fact.context.of(lang))}',
            ),
          ),
        const SizedBox(height: 6),
        Text(
          _sourcesLine(context, guide, facts),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _FirstStep extends StatelessWidget {
  const _FirstStep({
    required this.text,
    required this.action,
    required this.onPressed,
  });

  final String text;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(text),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.add),
          label: Text(action),
        ),
      ],
    ),
  );
}

class _Heading extends StatelessWidget {
  const _Heading({required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 3),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        ?action,
      ],
    ),
  );
}

class _ListSection extends StatefulWidget {
  const _ListSection({
    required this.title,
    required this.rows,
    this.action,
    this.empty,
    super.key,
  });

  final String title;
  final List<Widget> rows;
  final Widget? action;
  final String? empty;

  @override
  State<_ListSection> createState() => _ListSectionState();
}

class _ListSectionState extends State<_ListSection> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    final shown = expanded ? rows : rows.take(_collapsedRows).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(title: widget.title, action: widget.action),
        if (rows.isEmpty && widget.empty != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(widget.empty!),
          ),
        if (shown.isNotEmpty && shown.first is! TaskCard)
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (index, row) in shown.indexed) ...[
                  if (index > 0)
                    const Divider(height: 1, indent: 14, endIndent: 14),
                  row,
                ],
              ],
            ),
          )
        else
          ...shown,
        if (rows.length > _collapsedRows)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => setState(() => expanded = !expanded),
              child: Text(
                expanded
                    ? context.t.overviewShowLess
                    : context.t.overviewShowAll(rows.length),
              ),
            ),
          ),
      ],
    );
  }
}

class _ChipSection extends StatelessWidget {
  const _ChipSection({
    required this.title,
    required this.chips,
    this.onLandscape = false,
  });
  final bool onLandscape;

  final String title;
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(title: title),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: chips),
      ],
    );
    return onLandscape
        ? Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: content,
            ),
          )
        : content;
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.highlighted = false,
  });

  final Widget icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      minTileHeight: 70,
      leading: GardenStamp(
        icon,
        color: highlighted ? bedColors[1] : colors.secondaryContainer,
      ),
      title: Text(title),
      subtitle: subtitle.isEmpty ? null : Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

class _PlantingRow extends StatelessWidget {
  const _PlantingRow({
    required this.item,
    required this.guide,
    required this.today,
    required this.onTap,
  });

  final HarvestOutlook item;
  final CropGuide guide;
  final String today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final days = item.daysSinceSowing;
    final span = item.span;
    final year = parseDay(today).year;
    return _Row(
      icon: CropIcon(item.planting.cropId, size: 34),
      highlighted: item.mayBeReady,
      title:
          '${plantingName(item.planting, guide, context.lang)} · '
          '${item.bed.name}',
      subtitle: [
        if (days >= 0) t.overviewDaysSinceSowing(days),
        if (span != null && item.window == HarvestWindow.upcoming)
          span.start.year == year
              ? t.overviewHarvestFrom(_monthOf(context, span.start))
              : t.overviewHarvestFromYear(
                  _monthOf(context, span.start),
                  '${span.start.year}',
                ),
        if (span != null && item.window == HarvestWindow.passed)
          t.overviewHarvestPassed(_shortSpan(context, span, year)),
      ].join(' · '),
      onTap: onTap,
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: colors.outlineVariant),
    );
    return Semantics(
      button: true,
      child: Material(
        color: highlighted ? colors.secondaryContainer : colors.surface,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.eco_outlined,
                      size: 18,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(child: Text(label)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: bedColors[1],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(color: ink),
        ),
      ),
    ),
  );
}
