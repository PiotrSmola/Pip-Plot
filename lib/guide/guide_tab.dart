// The crop guide tab: searchable, filterable list of crop cards with a detail sheet that shows
// sourced facts, a 12-month bar for sowing and harvest windows, care sections (fertilising, pests
// and diseases, tips), the sources used and "Add to a place".
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/common/garden_icons.dart';
import '../l10n/strings.dart';
import 'crop_guide.dart';

class GuideTab extends StatefulWidget {
  const GuideTab({
    super.key,
    required this.guide,
    required this.onAddToPlace,
    this.onPlan,
  });

  final CropGuide guide;
  final void Function(String cropId) onAddToPlace;
  final ValueChanged<CropProfile>? onPlan;

  @override
  State<GuideTab> createState() => _GuideTabState();
}

class _GuideTabState extends State<GuideTab> {
  String _query = '';
  CropGroup? _filter;

  bool _matches(CropProfile crop) {
    final query = _query.trim().toLowerCase();
    return (_filter == null || crop.group == _filter) &&
        (query.isEmpty ||
            [
              crop.names.pl,
              crop.names.en,
              ?crop.latin,
            ].any((name) => name.toLowerCase().contains(query)));
  }

  @override
  Widget build(BuildContext context) {
    final t = Strings.of(context)!;
    final crops = widget.guide.crops.where(_matches).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            labelText: t.guideSearchLabel,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            t.guideSearchHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: 8,
            children: [
              for (final filter in <CropGroup?>[null, ...CropGroup.values])
                ChoiceChip(
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  selected: _filter == filter,
                  labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: _filter == filter
                        ? Theme.of(context).colorScheme.onPrimary
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                  onSelected: (_) => setState(() => _filter = filter),
                  label: Text(switch (filter) {
                    null => t.guideFilterAll,
                    CropGroup.vegetable => t.guideFilterVegetables,
                    CropGroup.field => t.guideFilterField,
                    CropGroup.fruitTree => t.guideFilterFruitTrees,
                    CropGroup.fruitShrub => t.guideFilterFruitShrubs,
                    CropGroup.flower => t.guideFilterFlowers,
                    CropGroup.meadow => t.guideFilterMeadows,
                    CropGroup.ornamentalShrub => t.guideFilterOrnamentalShrubs,
                  }),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (crops.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Text(t.guideNoResults, textAlign: TextAlign.center),
          ),
        for (final crop in crops)
          _CropCard(crop: crop, onTap: () => _openDetails(crop)),
      ],
    );
  }

  void _openDetails(CropProfile crop) => showCropCard(
    context,
    widget.guide,
    crop,
    widget.onAddToPlace,
    onPlan: widget.onPlan == null ? null : () => widget.onPlan!(crop),
  );
}

Future<void> showCropCard(
  BuildContext context,
  CropGuide guide,
  CropProfile crop,
  void Function(String cropId)? onAddToPlace, {
  VoidCallback? onPlan,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (sheetContext) => FractionallySizedBox(
    heightFactor: 0.9,
    child: Column(
      children: [
        Expanded(
          child: _CropDetails(guide: guide, crop: crop),
        ),
        if (onPlan != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Align(
              alignment: AlignmentDirectional.center,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  onPlan();
                },
                icon: const Icon(Icons.event_available_outlined),
                label: Text(Strings.of(sheetContext)!.calendarFromGuide),
              ),
            ),
          ),
        if (onAddToPlace != null)
          SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () {
                  Navigator.pop(sheetContext);
                  onAddToPlace(crop.id);
                },
                icon: const Icon(Icons.add_location_alt_outlined),
                label: Text(Strings.of(sheetContext)!.guideAddToPlace),
              ),
            ),
          ),
      ],
    ),
  ),
);

class _CropCard extends StatelessWidget {
  const _CropCard({required this.crop, this.onTap});

  final CropProfile crop;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Strings.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final language = Localizations.localeOf(context).languageCode;
    final cropTitle = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(crop.name(language), style: theme.textTheme.titleLarge),
        if (crop.latin case final latin?)
          Text(
            latin,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontStyle: FontStyle.italic,
              color: colors.onSurfaceVariant,
            ),
          ),
        if (onTap != null && !crop.isVerified)
          Text(
            t.guideDraftBadge,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
      ],
    );
    const iconWidth = 48.0 * 1.2;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          PositionedDirectional(
            start: iconWidth,
            end: 0,
            top: 0,
            bottom: 0,
            child: CropBackdrop(crop.id),
          ),
          PositionedDirectional(
            start: 0,
            width: iconWidth,
            top: 0,
            bottom: 0,
            child: ColoredBox(
              color: crop.group == CropGroup.field
                  ? colors.tertiaryContainer
                  : colors.secondaryContainer,
              child: Center(child: CropIcon(crop.id, size: 43.2)),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  iconWidth + 13,
                  14,
                  8,
                  14,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final titleSize = MediaQuery.textScalerOf(context)
                        .scale(22);
                    return Row(
                      children: [
                        Expanded(child: cropTitle),
                        if (onTap != null &&
                            constraints.maxWidth >= titleSize * 8 + 28) ...[
                          const SizedBox(width: 4),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colors.surfaceContainerLow.withValues(
                                alpha: .85,
                              ),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.all(3),
                              child: Icon(Icons.chevron_right, size: 19),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CropDetails extends StatelessWidget {
  const _CropDetails({required this.guide, required this.crop});

  final CropGuide guide;
  final CropProfile crop;

  @override
  Widget build(BuildContext context) {
    final t = Strings.of(context)!;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final sources = guide.sourcesOf(crop);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      children: [
        _CropCard(crop: crop),
        const SizedBox(height: 16),
        Text(t.guideNotes, style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(crop.notes.of(language)),
        const SizedBox(height: 16),
        if (!crop.isVerified) ...[
          Text(
            crop.facts.isEmpty
                ? t.guideCardInPreparation
                : t.guideReferenceOnly,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
        ],
        for (final topic in _topicOrder)
          if (crop.factsOf(topic).isNotEmpty) ...[
            Semantics(
              header: true,
              child: Text(
                _topicLabel(t, topic),
                style: theme.textTheme.titleLarge,
              ),
            ),
            if (_topicNote(t, topic) case final note?)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  note,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            const SizedBox(height: 4),
            for (final fact in crop.factsOf(topic))
              _FactTile(fact: fact, source: guide.sourceById(fact.sourceId)),
            const SizedBox(height: 12),
          ],
        if (sources.isNotEmpty) ...[
          const Divider(height: 28),
          Text(t.guideSources, style: theme.textTheme.titleLarge),
          for (final source in sources)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(source.title, style: theme.textTheme.titleSmall),
                  Text(
                    [
                      source.publisher,
                      if (source.year case final year?) '$year',
                    ].join(', '),
                  ),
                  SelectableText(source.url),
                  Text(
                    source.licence.of(language),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _FactTile extends StatelessWidget {
  const _FactTile({required this.fact, required this.source});

  final CropFact fact;
  final GuideSource? source;

  @override
  Widget build(BuildContext context) {
    final t = Strings.of(context)!;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(fact.label.of(language), style: theme.textTheme.titleSmall),
          if (fact.pestKind != null || fact.latin != null)
            Text.rich(
              TextSpan(
                children: [
                  if (fact.pestKind case final kind?)
                    TextSpan(text: _pestKindLabel(t, kind)),
                  if (fact.pestKind != null && fact.latin != null)
                    const TextSpan(text: ' · '),
                  if (fact.latin case final latin?) ..._latinSpans(latin),
                ],
              ),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          Text(
            fact.value.of(language),
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(fact.context.of(language), style: theme.textTheme.bodyMedium),
          if (fact.months.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: MonthBar(
                label: fact.label.of(language),
                months: fact.months,
              ),
            ),
          Text(
            t.guideSourceLine(source?.title ?? fact.sourceId, fact.page),
            style: muted,
          ),
        ],
      ),
    );
  }
}

final _openNomenclature = RegExp(r'^(.*?)( spp?\.)$');

List<TextSpan> _latinSpans(String latin) {
  const italic = TextStyle(fontStyle: FontStyle.italic);
  final match = _openNomenclature.firstMatch(latin);
  if (match == null) return [TextSpan(text: latin, style: italic)];
  return [
    TextSpan(text: match.group(1), style: italic),
    TextSpan(text: match.group(2)),
  ];
}

class MonthBar extends StatelessWidget {
  const MonthBar({super.key, required this.label, required this.months});

  final String label;
  final List<int> months;

  @override
  Widget build(BuildContext context) {
    final t = Strings.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final active = months.toSet();
    final names = DateFormat.MMMM(locale);
    final initials = DateFormat('LLLLL', locale);
    final spoken = [
      for (final month in active.toList()..sort())
        names.format(DateTime(2000, month)),
    ].join(', ');
    return Semantics(
      label: t.guideMonthsLabel(label, spoken),
      container: true,
      excludeSemantics: true,
      child: Column(
        children: [
          Row(
            children: [
              for (var month = 1; month <= 12; month++)
                Expanded(
                  child: Container(
                    height: 12,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      color: active.contains(month)
                          ? colors.primary
                          : colors.surfaceContainerHighest,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              for (var month = 1; month <= 12; month++)
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      initials.format(DateTime(2000, month)),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: active.contains(month)
                            ? colors.onSurface
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

const _topicOrder = [
  FactTopic.sowing,
  FactTopic.coverSowing,
  FactTopic.planting,
  FactTopic.sowingDepth,
  FactTopic.spacing,
  FactTopic.seedingRate,
  FactTopic.soil,
  FactTopic.sun,
  FactTopic.height,
  FactTopic.rootDepth,
  FactTopic.water,
  FactTopic.flowering,
  FactTopic.pruning,
  FactTopic.mowing,
  FactTopic.harvest,
  FactTopic.daysToHarvest,
  FactTopic.grainMoistureHarvest,
  FactTopic.grainMoistureStorage,
  FactTopic.fertiliserOrganic,
  FactTopic.fertiliserConventional,
  FactTopic.pest,
  FactTopic.protection,
  FactTopic.tip,
];

String _topicLabel(Strings t, FactTopic topic) => switch (topic) {
  FactTopic.sowing => t.guideTopicSowing,
  FactTopic.coverSowing => t.guideTopicCoverSowing,
  FactTopic.sowingDepth => t.guideTopicSowingDepth,
  FactTopic.spacing => t.guideTopicSpacing,
  FactTopic.soil => t.guideTopicSoil,
  FactTopic.sun => t.guideTopicSun,
  FactTopic.height => t.guideTopicHeight,
  FactTopic.rootDepth => t.guideTopicRootDepth,
  FactTopic.water => t.guideTopicWater,
  FactTopic.harvest => t.guideTopicHarvest,
  FactTopic.grainMoistureHarvest => t.guideTopicGrainMoistureHarvest,
  FactTopic.grainMoistureStorage => t.guideTopicGrainMoistureStorage,
  FactTopic.seedingRate => t.guideTopicSeedingRate,
  FactTopic.daysToHarvest => t.guideTopicDaysToHarvest,
  FactTopic.fertiliserOrganic => t.guideTopicFertiliserOrganic,
  FactTopic.fertiliserConventional => t.guideTopicFertiliserConventional,
  FactTopic.pest => t.guideTopicPest,
  FactTopic.tip => t.guideTopicTip,
  FactTopic.planting => t.guideTopicPlanting,
  FactTopic.pruning => t.guideTopicPruning,
  FactTopic.flowering => t.guideTopicFlowering,
  FactTopic.mowing => t.guideTopicMowing,
  FactTopic.protection => t.guideTopicProtection,
};

String? _topicNote(Strings t, FactTopic topic) => switch (topic) {
  FactTopic.fertiliserOrganic => t.guideNoteFertiliserOrganic,
  FactTopic.fertiliserConventional => t.guideNoteFertiliserConventional,
  FactTopic.pest => t.guideNotePest,
  FactTopic.protection => t.guideNoteProtection,
  _ => null,
};

String _pestKindLabel(Strings t, PestKind kind) => switch (kind) {
  PestKind.pest => t.guidePestKindPest,
  PestKind.disease => t.guidePestKindDisease,
};
