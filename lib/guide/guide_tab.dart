// The crop guide tab: searchable, filterable list of crop cards with a detail sheet that shows
// sourced facts, a 12-month bar for sowing and harvest windows, the sources used and "Add to a place".
import 'dart:math' as math;

import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../ui/common/crop_icons.dart';
import 'crop_guide.dart';

enum _GroupFilter { all, vegetable, field }

class GuideTab extends StatefulWidget {
  const GuideTab({super.key, required this.guide, required this.onAddToPlace});

  final CropGuide guide;
  final void Function(String cropId) onAddToPlace;

  @override
  State<GuideTab> createState() => _GuideTabState();
}

class _GuideTabState extends State<GuideTab> {
  String _query = '';
  _GroupFilter _filter = _GroupFilter.all;

  bool _matches(CropProfile crop) {
    final groupOk = switch (_filter) {
      _GroupFilter.all => true,
      _GroupFilter.vegetable => crop.group == CropGroup.vegetable,
      _GroupFilter.field => crop.group == CropGroup.field,
    };
    final query = _query.trim().toLowerCase();
    return groupOk &&
        (query.isEmpty ||
            [
              crop.names.pl,
              crop.names.en,
              crop.latin,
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
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final filter in _GroupFilter.values)
              ChoiceChip(
                materialTapTargetSize: MaterialTapTargetSize.padded,
                selected: _filter == filter,
                onSelected: (_) => setState(() => _filter = filter),
                label: Text(switch (filter) {
                  _GroupFilter.all => t.guideFilterAll,
                  _GroupFilter.vegetable => t.guideFilterVegetables,
                  _GroupFilter.field => t.guideFilterField,
                }),
              ),
          ],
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

  void _openDetails(CropProfile crop) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: 0.9,
        child: _CropDetails(
          guide: widget.guide,
          crop: crop,
          onAddToPlace: () {
            Navigator.pop(sheetContext);
            widget.onAddToPlace(crop.id);
          },
        ),
      ),
    );
  }
}

class _CropCard extends StatelessWidget {
  const _CropCard({required this.crop, required this.onTap});

  final CropProfile crop;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Strings.of(context)!;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final scaler = MediaQuery.textScalerOf(context);
    final scaled = scaler.scale(91).clamp(91.0, 125.0);
    final largeText = scaler.scale(10) > 13;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, box) {
            final tile = math.min(scaled, box.maxWidth * .24);
            final texts = Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SceneText(
                  crop.name(language),
                  cropId: crop.id,
                  style: _fitWords(
                    crop.name(language),
                    theme.textTheme.headlineSmall!,
                    scaler,
                    Directionality.of(context),
                    box.maxWidth - tile - (largeText ? 18 : 46),
                  ),
                ),
                SceneText(
                  crop.latin,
                  cropId: crop.id,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (!crop.isVerified)
                  SceneText(
                    t.guideDraftBadge,
                    cropId: crop.id,
                    style: theme.textTheme.labelMedium,
                  ),
              ],
            );
            return MergeSemantics(
              child: Stack(
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(minHeight: tile),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          CropIconTile(crop.id, width: tile),
                          Expanded(
                            child: Stack(
                              children: [
                                Positioned.fill(child: CropBackdrop(crop.id)),
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    largeText ? 10 : 14,
                                    8,
                                    8,
                                    8,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(child: texts),
                                      if (!largeText)
                                        DecoratedBox(
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: cropTone(crop.id).deep
                                                .withValues(alpha: .55),
                                          ),
                                          child: const Icon(
                                            Icons.chevron_right,
                                            color: sceneText,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(onTap: onTap),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

TextStyle _fitWords(
  String text,
  TextStyle style,
  TextScaler scaler,
  TextDirection direction,
  double width,
) {
  var widest = 0.0;
  for (final word in text.split(' ')) {
    final painter = TextPainter(
      text: TextSpan(text: word, style: style),
      textDirection: direction,
      textScaler: scaler,
    )..layout();
    widest = math.max(widest, painter.width);
    painter.dispose();
  }
  if (widest <= width || width <= 0) return style;
  return style.copyWith(fontSize: style.fontSize! * width / widest * .98);
}

class _CropDetails extends StatelessWidget {
  const _CropDetails({
    required this.guide,
    required this.crop,
    required this.onAddToPlace,
  });

  final CropGuide guide;
  final CropProfile crop;
  final VoidCallback onAddToPlace;

  @override
  Widget build(BuildContext context) {
    final t = Strings.of(context)!;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final sources = guide.sourcesOf(crop);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      children: [
        Row(
          children: [
            CropIcon(crop.id, size: 64),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    crop.name(language),
                    style: theme.textTheme.headlineSmall,
                  ),
                  Text(
                    crop.latin,
                    style: const TextStyle(fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
          ],
        ),
        const Divider(height: 28),
        Text(t.guideNotes, style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(crop.notes.of(language)),
        const SizedBox(height: 16),
        if (crop.isVerified) ...[
          for (final topic in _topicOrder)
            if (crop.factsOf(topic).isNotEmpty) ...[
              Text(_topicLabel(t, topic), style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              for (final fact in crop.factsOf(topic))
                _FactTile(fact: fact, source: guide.sourceById(fact.sourceId)),
              const SizedBox(height: 12),
            ],
        ] else
          Text(
            t.guideCardInPreparation,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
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
                  Text('${source.publisher}, ${source.year}'),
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
        const SizedBox(height: 20),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: onAddToPlace,
          icon: const Icon(Icons.add_location_alt_outlined),
          label: Text(t.guideAddToPlace),
        ),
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
  FactTopic.sowingDepth,
  FactTopic.spacing,
  FactTopic.seedingRate,
  FactTopic.soil,
  FactTopic.sun,
  FactTopic.water,
  FactTopic.harvest,
  FactTopic.grainMoistureHarvest,
  FactTopic.grainMoistureStorage,
];

String _topicLabel(Strings t, FactTopic topic) => switch (topic) {
  FactTopic.sowing => t.guideTopicSowing,
  FactTopic.coverSowing => t.guideTopicCoverSowing,
  FactTopic.sowingDepth => t.guideTopicSowingDepth,
  FactTopic.spacing => t.guideTopicSpacing,
  FactTopic.soil => t.guideTopicSoil,
  FactTopic.sun => t.guideTopicSun,
  FactTopic.water => t.guideTopicWater,
  FactTopic.harvest => t.guideTopicHarvest,
  FactTopic.grainMoistureHarvest => t.guideTopicGrainMoistureHarvest,
  FactTopic.grainMoistureStorage => t.guideTopicGrainMoistureStorage,
  FactTopic.seedingRate => t.guideTopicSeedingRate,
};
