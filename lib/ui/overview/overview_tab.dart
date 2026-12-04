// Overview tab: the selected season at a glance with harvest windows, days
// since the last sowing per place, recent work, guide sowing windows open this
// month, crop notes and a clear first step for a new garden.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/calendar_day.dart';
import '../../data/garden_database.dart';
import '../../data/garden_snapshot.dart';
import '../../guide/crop_guide.dart';
import '../common/localized.dart';
import '../forms/garden_forms.dart';
import '../forms/job_form.dart';
import '../forms/planting_forms.dart';
import '../plan/garden_illustration.dart';
import 'overview_model.dart';

final overviewTodayProvider = Provider<String>((ref) => today());

class OverviewTab extends ConsumerWidget {
  const OverviewTab({required this.snapshot, required this.guide, super.key});

  final GardenSnapshot snapshot;
  final CropGuide guide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = buildOverview(
      snapshot,
      guide,
      ref.watch(overviewTodayProvider),
    );
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.t.overviewToday(context.dayLabel(model.today)),
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        if (!model.hasPlot)
          _FirstPlot(ref: ref)
        else if (model.bedCount == 0)
          _FirstStep(
            icon: Icons.grid_view_outlined,
            text: context.t.overviewNoBeds,
            action: context.t.addBed,
            onPressed: () => showBedForm(context, ref, snapshot),
          )
        else ...[
          _Stats(model: model),
          const SizedBox(height: 14),
          if (model.harvest.isEmpty)
            _FirstStep(
              icon: Icons.grass,
              text: context.t.overviewNothingGrowing,
              action: context.t.addPlant,
              onPressed: () => showSowForm(context, ref, snapshot, guide),
            )
          else
            _Section(
              icon: Icons.shopping_basket_outlined,
              title: context.t.overviewHarvestTitle,
              children: [
                for (final item in model.harvest)
                  _HarvestEntry(
                    item: item,
                    today: model.today,
                    guide: guide,
                    onHarvest: () => showHarvestForm(
                      context,
                      ref,
                      snapshot,
                      guide,
                      plantingId: item.planting.id,
                    ),
                  ),
              ],
            ),
          _Section(
            icon: Icons.timelapse,
            title: context.t.overviewSowingsTitle,
            children: [
              for (final item in model.sowings)
                _SowingEntry(
                  item: item,
                  today: model.today,
                  guide: guide,
                  onHarvest: () => showHarvestForm(
                    context,
                    ref,
                    snapshot,
                    guide,
                    plantingId: item.active?.id,
                  ),
                  onSow: () =>
                      showSowForm(context, ref, snapshot, guide, bed: item.bed),
                  onJob: () =>
                      showJobForm(context, ref, snapshot, bedId: item.bed.id),
                ),
            ],
          ),
          _Section(
            icon: Icons.menu_book_outlined,
            title: context.t.recent,
            children: [
              if (model.recentJobs.isEmpty)
                _Line(context.t.overviewNoJobs)
              else
                for (final job in model.recentJobs)
                  _JobEntry(
                    job: job,
                    today: model.today,
                    snapshot: snapshot,
                    onTap: () => showJobForm(context, ref, snapshot, job: job),
                  ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => showJobForm(context, ref, snapshot),
                  icon: const Icon(Icons.add),
                  label: Text(context.t.addJob),
                ),
              ),
            ],
          ),
        ],
        if (model.tips.isNotEmpty)
          _Section(
            icon: Icons.calendar_month_outlined,
            title: context.t.overviewMonthTitle,
            children: [
              for (final tips in _byCrop(model.tips))
                _TipEntry(
                  tips: tips,
                  guide: guide,
                  onSow: model.hasPlot && !tips.first.growing
                      ? () => showSowForm(
                          context,
                          ref,
                          snapshot,
                          guide,
                          cropId: tips.first.crop.id,
                        )
                      : null,
                ),
            ],
          ),
        if (model.cropNotes.isNotEmpty)
          _Section(
            icon: Icons.lightbulb_outline,
            title: context.t.overviewNotesTitle,
            children: [
              for (final notes in model.cropNotes)
                _NotesEntry(notes: notes, guide: guide),
            ],
          ),
      ],
    );
  }
}

class _FirstPlot extends StatelessWidget {
  const _FirstPlot({required this.ref});

  final WidgetRef ref;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ClipRRect(
        borderRadius: BorderRadius.all(Radius.circular(18)),
        child: AspectRatio(
          aspectRatio: 1.9,
          child: CustomPaint(painter: GardenIllustration()),
        ),
      ),
      const SizedBox(height: 24),
      Text(context.t.welcome, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      Text(context.t.welcomeText),
      const SizedBox(height: 18),
      FilledButton.icon(
        onPressed: () => showPlotForm(context, ref),
        icon: const Icon(Icons.add),
        label: Text(context.t.newPlot),
      ),
      const SizedBox(height: 14),
    ],
  );
}

class _FirstStep extends StatelessWidget {
  const _FirstStep({
    required this.icon,
    required this.text,
    required this.action,
    required this.onPressed,
  });

  final IconData icon;
  final String text;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(icon, size: 40, color: colors.primary),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onPressed,
              icon: const Icon(Icons.add),
              label: Text(action),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.model});

  final OverviewModel model;

  @override
  Widget build(BuildContext context) {
    final stats = [
      (context.t.overviewStatGrowing, model.growingCount, Icons.grass),
      (
        context.t.overviewStatReady,
        model.mayBeReadyCount,
        Icons.shopping_basket_outlined,
      ),
      (
        context.t.overviewStatFree,
        model.freeBedCount,
        Icons.crop_square_outlined,
      ),
    ];
    final stacked = MediaQuery.textScalerOf(context).scale(10) > 14;
    final tiles = [
      for (final (label, count, icon) in stats)
        _StatTile(label: label, count: count, icon: icon, wide: stacked),
    ];
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final tile in tiles)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: tile),
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, tile) in tiles.indexed) ...[
            if (index > 0) const SizedBox(width: 8),
            Expanded(child: tile),
          ],
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.count,
    required this.icon,
    required this.wide,
  });

  final String label;
  final int count;
  final IconData icon;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final number = Text(
      '$count',
      style: theme.textTheme.headlineSmall?.copyWith(
        color: colors.onSecondaryContainer,
      ),
    );
    final caption = Text(
      label,
      style: theme.textTheme.labelLarge?.copyWith(
        color: colors.onSecondaryContainer,
      ),
    );
    return Semantics(
      container: true,
      label: context.t.overviewStatLabel(label, count),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.secondaryContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: wide
              ? Row(
                  children: [
                    Icon(icon, color: colors.onSecondaryContainer),
                    const SizedBox(width: 12),
                    number,
                    const SizedBox(width: 12),
                    Expanded(child: caption),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, color: colors.onSecondaryContainer),
                    const SizedBox(height: 6),
                    number,
                    caption,
                  ],
                ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Row(
                children: [
                  Icon(icon, color: theme.colorScheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(title, style: theme.textTheme.titleLarge),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            for (final (index, child) in children.indexed) ...[
              if (index > 0) const Divider(height: 1),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({
    required this.leading,
    required this.title,
    required this.lines,
    this.actions = const [],
  });

  final Widget leading;
  final String title;
  final List<Widget> lines;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        leading,
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    ...lines,
                  ],
                ),
              ),
              if (actions.isNotEmpty)
                Wrap(spacing: 4, runSpacing: 0, children: actions),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line(this.text, {this.muted = false});

  final String text;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(
        text,
        style: muted
            ? theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              )
            : theme.textTheme.bodyMedium,
      ),
    );
  }
}

class _CropBadge extends StatelessWidget {
  const _CropBadge({this.highlighted = false});

  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: 22,
        backgroundColor: highlighted ? bedColors[1] : colors.secondaryContainer,
        child: Icon(
          Icons.eco_outlined,
          color: highlighted ? ink : colors.onSecondaryContainer,
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 2),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bedColors[1],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Text(
            text,
            style: theme.textTheme.labelLarge?.copyWith(color: ink),
          ),
        ),
      ),
    );
  }
}

String _sourceLine(BuildContext context, CropGuide guide, CropFact fact) =>
    context.t.guideSourceLine(
      guide.sourceById(fact.sourceId)?.title ?? fact.sourceId,
      fact.page,
    );

String _sourcesLine(
  BuildContext context,
  CropGuide guide,
  List<CropFact> facts,
) => {for (final fact in facts) _sourceLine(context, guide, fact)}.join('\n');

String _dayText(BuildContext context, String day, String today) =>
    day.substring(0, 4) == today.substring(0, 4)
    ? context.dayLabel(day)
    : DateFormat.yMMMEd(context.lang).format(parseDay(day));

String _sowingLine(BuildContext context, String day, int days, String today) =>
    [
      if (days >= 0) context.t.overviewDaysSinceSowing(days),
      '${context.t.sown} · ${_dayText(context, day, today)}',
    ].join('\n');

class _HarvestEntry extends StatelessWidget {
  const _HarvestEntry({
    required this.item,
    required this.today,
    required this.guide,
    required this.onHarvest,
  });

  final HarvestOutlook item;
  final String today;
  final CropGuide guide;
  final VoidCallback onHarvest;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final planting = item.planting;
    final name = plantingName(planting, guide, context.lang);
    return _Entry(
      leading: _CropBadge(highlighted: item.mayBeReady),
      title: [
        name,
        if (planting.variety.isNotEmpty) planting.variety,
      ].join(' · '),
      lines: [
        _Line(item.bed.name),
        _Line(
          _sowingLine(context, planting.startDay, item.daysSinceSowing, today),
        ),
        if (item.mayBeReady) _Badge(t.overviewStatReady),
        if (item.facts.isNotEmpty) ...[
          _Line(item.mayBeReady ? t.overviewWindowOpen : t.overviewWindowNext),
          for (final fact in item.facts)
            _Line(
              '• ${t.overviewFact(fact.label.of(context.lang), fact.value.of(context.lang))}',
            ),
          _Line(_sourcesLine(context, guide, item.facts), muted: true),
        ],
        if (item.mayBeReady) _Line(t.overviewMayBeReadyHint),
        if (item.window == HarvestWindow.noGuideMonths)
          _Line(t.overviewNoGuideMonths, muted: true),
        if (item.window == HarvestWindow.customCrop)
          _Line(t.overviewCustomCrop, muted: true),
        if (item.harvestCount > 0)
          _Line(t.overviewHarvestCount(item.harvestCount)),
      ],
      actions: [
        TextButton.icon(
          onPressed: onHarvest,
          icon: const Icon(Icons.shopping_basket_outlined),
          label: Text(
            t.addHarvest,
            semanticsLabel: '${t.addHarvest}: $name, ${item.bed.name}',
          ),
        ),
      ],
    );
  }
}

class _SowingEntry extends StatelessWidget {
  const _SowingEntry({
    required this.item,
    required this.today,
    required this.guide,
    required this.onHarvest,
    required this.onSow,
    required this.onJob,
  });

  final SowingAge item;
  final String today;
  final CropGuide guide;
  final VoidCallback onHarvest;
  final VoidCallback onSow;
  final VoidCallback onJob;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final bed = item.bed.name;
    final active = item.active;
    return _Entry(
      leading: ExcludeSemantics(
        child: CircleAvatar(
          radius: 22,
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
          child: Text(
            '${item.daysSinceSowing ?? '–'}',
            maxLines: 1,
            style: Theme.of(context).textTheme.labelLarge,
            textScaler: TextScaler.noScaling,
          ),
        ),
      ),
      title: bed,
      lines: [
        _Line(
          active == null ? t.empty : plantingName(active, guide, context.lang),
        ),
        _Line(switch ((item.lastSowingDay, item.daysSinceSowing)) {
          (final day?, final days?) => _sowingLine(context, day, days, today),
          _ => t.overviewNeverSown,
        }),
      ],
      actions: [
        if (active != null)
          TextButton.icon(
            onPressed: onHarvest,
            icon: const Icon(Icons.shopping_basket_outlined),
            label: Text(t.addHarvest, semanticsLabel: '${t.addHarvest}: $bed'),
          )
        else
          TextButton.icon(
            onPressed: onSow,
            icon: const Icon(Icons.grass),
            label: Text(t.addPlant, semanticsLabel: '${t.addPlant}: $bed'),
          ),
        TextButton.icon(
          onPressed: onJob,
          icon: const Icon(Icons.add),
          label: Text(t.addJob, semanticsLabel: '${t.addJob}: $bed'),
        ),
      ],
    );
  }
}

class _JobEntry extends StatelessWidget {
  const _JobEntry({
    required this.job,
    required this.today,
    required this.snapshot,
    required this.onTap,
  });

  final Job job;
  final String today;
  final GardenSnapshot snapshot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final beds = [
      for (final id in snapshot.targetBedIds(job.id))
        if (snapshot.bed(id) case final bed?) bed.name,
    ].join(', ');
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: _Entry(
          leading: ExcludeSemantics(
            child: CircleAvatar(
              radius: 22,
              backgroundColor: colors.secondaryContainer,
              child: Icon(switch (job.kind) {
                WorkKind.water => Icons.water_drop_outlined,
                WorkKind.sow => Icons.grass,
                _ => Icons.yard_outlined,
              }, color: colors.onSecondaryContainer),
            ),
          ),
          title: workKindLabel(job.kind, context.t),
          lines: [
            _Line(_dayText(context, job.day, today)),
            if (beds.isNotEmpty) _Line(beds),
            if (job.note.isNotEmpty) _Line(job.note, muted: true),
          ],
        ),
      ),
    );
  }
}

List<List<SeasonalTip>> _byCrop(List<SeasonalTip> tips) {
  final groups = <String, List<SeasonalTip>>{};
  for (final tip in tips) {
    (groups[tip.crop.id] ??= []).add(tip);
  }
  return groups.values.toList();
}

List<Widget> _factLines(
  BuildContext context,
  CropGuide guide,
  List<CropFact> facts,
) {
  final lang = context.lang;
  return [
    for (final fact in facts)
      _Line(
        '• ${context.t.overviewFactWithContext(fact.label.of(lang), fact.value.of(lang), fact.context.of(lang))}',
      ),
    _Line(_sourcesLine(context, guide, facts), muted: true),
  ];
}

class _TipEntry extends StatelessWidget {
  const _TipEntry({required this.tips, required this.guide, this.onSow});

  final List<SeasonalTip> tips;
  final CropGuide guide;
  final VoidCallback? onSow;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final first = tips.first;
    final name = first.crop.name(context.lang);
    return _Entry(
      leading: _CropBadge(highlighted: first.growing),
      title: name,
      lines: [
        _Line(first.growing ? t.overviewGrowingNow : t.overviewNotGrowing),
        _Line(t.overviewSowingOpen),
        ..._factLines(context, guide, [for (final tip in tips) tip.fact]),
      ],
      actions: [
        if (onSow case final onSow?)
          TextButton.icon(
            onPressed: onSow,
            icon: const Icon(Icons.grass),
            label: Text(t.addPlant, semanticsLabel: '${t.addPlant}: $name'),
          ),
      ],
    );
  }
}

class _NotesEntry extends StatelessWidget {
  const _NotesEntry({required this.notes, required this.guide});

  final CropNotes notes;
  final CropGuide guide;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final lang = context.lang;
    final content = notes.content;
    final groups = [
      (t.overviewTips, content.tips),
      (t.overviewFertiliserOrganic, content.fertiliserOrganic),
      (t.overviewFertiliserIntegrated, content.fertiliserIntegrated),
      (t.overviewPests, content.pests),
    ];
    return _Entry(
      leading: const _CropBadge(),
      title: notes.crop.name(lang),
      lines: [
        for (final (heading, facts) in groups)
          if (facts.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                heading,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            ..._factLines(context, guide, facts),
          ],
      ],
    );
  }
}
