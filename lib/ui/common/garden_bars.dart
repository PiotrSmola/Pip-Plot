// Floating chrome of the home screen: the inset top bar, the bottom dock
// whose highlight covers icon and label, the measured number of destinations
// that fit next to a "More" item, and the side drawer with the rest.
import 'dart:math' as math;

import 'package:flutter/semantics.dart' show SemanticsRole;
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

const chromeMargin = 12.0;
const _dockPadding = 6.0;
const _dockMaxWidth = 640.0;
const _itemPadding = 12.0;
const _itemGap = 2.0;
const _iconSize = 24.0;

BoxDecoration chromeDecoration(BuildContext context, double radius) {
  final garden = GardenColors.of(context);
  return BoxDecoration(
    color: garden.chrome,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: garden.chromeBorder),
    boxShadow: garden.chromeShadows,
  );
}

bool dockIsHorizontal(BuildContext context) =>
    MediaQuery.sizeOf(context).height < 480;

TextStyle dockLabelStyle(BuildContext context) =>
    Theme.of(context).textTheme.labelMedium!;

int dockCapacity(BuildContext context, List<String> labels, String moreLabel) {
  final media = MediaQuery.of(context);
  final horizontal = dockIsHorizontal(context);
  final style = dockLabelStyle(context);
  double need(String label) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textScaler: media.textScaler,
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout();
    final text = painter.width;
    painter.dispose();
    final content = horizontal
        ? _iconSize + 8 + text
        : math.max(_iconSize, text);
    return math.max(64, content + 2 * _itemPadding + 2 * _itemGap);
  }

  final width =
      math.min(
        _dockMaxWidth,
        media.size.width - media.padding.horizontal - 2 * chromeMargin,
      ) -
      2 * _dockPadding;
  final needs = [for (final label in labels) need(label)];
  if (needs.isEmpty || labels.length * needs.reduce(math.max) <= width) {
    return labels.length;
  }
  final more = need(moreLabel);
  for (var shown = labels.length - 1; shown > 1; shown--) {
    final widest = [...needs.take(shown), more].reduce(math.max);
    if ((shown + 1) * widest <= width) return shown;
  }
  return 1;
}

class FloatingTopBar extends StatelessWidget implements PreferredSizeWidget {
  const FloatingTopBar({
    required this.height,
    required this.brand,
    required this.actions,
    this.season,
    this.seasonYear,
    this.seasonTooltip,
    this.onSeason,
    super.key,
  });

  final double height;
  final String brand;
  final String? season;
  final String? seasonYear;
  final String? seasonTooltip;
  final VoidCallback? onSeason;
  final List<Widget> actions;

  static double heightFor(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final content = math.max(
      scaler.scale(24) * 1.25,
      scaler.scale(15) * 1.3 + 20,
    );
    return 8 + math.max(60, content + 12);
  }

  @override
  Size get preferredSize => Size.fromHeight(height);

  static TextStyle brandStyle(BuildContext context) => TextStyle(
    fontFamily: serifFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.1,
    color: Theme.of(context).colorScheme.onSurface,
  );

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final colors = Theme.of(context).colorScheme;
    final labelStyle = Theme.of(context).textTheme.labelLarge!;
    double measure(String text, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textScaler: MediaQuery.textScalerOf(context),
        textDirection: Directionality.of(context),
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        chromeMargin + padding.left,
        padding.top + 8,
        chromeMargin + padding.right,
        0,
      ),
      child: DecoratedBox(
        decoration: chromeDecoration(context, 24),
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final brandWidth = measure(brand, brandStyle(context));
                final seasonWidth = season == null
                    ? 0
                    : measure('${season!} · ${seasonYear ?? ''}', labelStyle) +
                          72;
                final fixed = actions.length * 48 + 40;
                final showBrand =
                    constraints.maxWidth - fixed >= brandWidth + seasonWidth;
                final chipWidth = math.max(
                  48.0,
                  constraints.maxWidth -
                      fixed -
                      (showBrand ? brandWidth + 8 : 0),
                );
                return Row(
                  children: [
                    const SizedBox(width: 8),
                    Icon(Icons.spa_outlined, color: colors.primary),
                    const SizedBox(width: 8),
                    if (showBrand)
                      Text(brand, style: brandStyle(context), maxLines: 1),
                    const Spacer(),
                    if (season case final season?)
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: chipWidth),
                        child: Tooltip(
                          message: seasonTooltip ?? '',
                          excludeFromSemantics: true,
                          child: TextButton(
                            onPressed: onSeason,
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              backgroundColor: colors.surface.withValues(
                                alpha: .7,
                              ),
                              shape: const StadiumBorder(),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    season,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (seasonYear case final year?)
                                  Text(' · $year', maxLines: 1),
                                const SizedBox(width: 2),
                                const Icon(Icons.expand_more, size: 20),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ...actions,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class GardenDock extends StatelessWidget {
  const GardenDock({
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.visibleCount,
    required this.moreLabel,
    required this.onMore,
    super.key,
  });

  final List<NavigationDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final int visibleCount;
  final String moreLabel;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final horizontal = dockIsHorizontal(context);
    final overflow = visibleCount < destinations.length;
    final slots = overflow ? visibleCount + 1 : destinations.length;
    final localizations = MaterialLocalizations.of(context);
    Widget item(
      int slot,
      Widget icon,
      String label,
      bool selected,
      VoidCallback onTap,
    ) => Expanded(
      child: _DockItem(
        icon: icon,
        label: label,
        selected: selected,
        horizontal: horizontal,
        hint: localizations.tabLabel(tabIndex: slot + 1, tabCount: slots),
        onTap: onTap,
      ),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        chromeMargin + padding.left,
        0,
        chromeMargin + padding.right,
        chromeMargin + padding.bottom,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _dockMaxWidth),
          child: DecoratedBox(
            decoration: chromeDecoration(context, 28),
            child: Material(
              type: MaterialType.transparency,
              child: Padding(
                padding: const EdgeInsets.all(_dockPadding),
                child: Semantics(
                  container: true,
                  explicitChildNodes: true,
                  role: SemanticsRole.tabBar,
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < slots; i++)
                          if (overflow && i == visibleCount)
                            item(
                              i,
                              const Icon(Icons.more_horiz),
                              moreLabel,
                              selectedIndex >= visibleCount,
                              onMore,
                            )
                          else
                            item(
                              i,
                              destinations[i].icon,
                              destinations[i].label,
                              selectedIndex == i,
                              () => onDestinationSelected(i),
                            ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.horizontal,
    required this.hint,
    required this.onTap,
  });

  final Widget icon;
  final String label;
  final bool selected;
  final bool horizontal;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = selected
        ? colors.onPrimaryContainer
        : colors.onSurfaceVariant;
    final text = Text(
      label,
      maxLines: 1,
      softWrap: false,
      style: dockLabelStyle(context).copyWith(color: foreground),
    );
    final content = IconTheme.merge(
      data: IconThemeData(color: foreground, size: _iconSize),
      child: horizontal
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [icon, const SizedBox(width: 8), text],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [icon, const SizedBox(height: 4), text],
            ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _itemGap),
      child: Semantics(
        container: true,
        role: SemanticsRole.tab,
        selected: selected,
        label: label,
        hint: hint,
        onTap: onTap,
        child: ExcludeSemantics(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(22),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              constraints: BoxConstraints(minHeight: horizontal ? 48 : 60),
              padding: const EdgeInsets.symmetric(
                horizontal: _itemPadding,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? colors.primaryContainer
                    : colors.primaryContainer.withValues(alpha: 0),
                borderRadius: BorderRadius.circular(22),
              ),
              alignment: Alignment.center,
              child: FittedBox(fit: BoxFit.scaleDown, child: content),
            ),
          ),
        ),
      ),
    );
  }
}

class GardenMoreDrawer extends StatelessWidget {
  const GardenMoreDrawer({
    required this.title,
    required this.destinations,
    required this.firstIndex,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.footer = const [],
    super.key,
  });

  final String title;
  final List<NavigationDestination> destinations;
  final int firstIndex;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Drawer(
      semanticLabel: title,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 20, 12, 20),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Semantics(
                header: true,
                child: Text(title, style: theme.textTheme.headlineSmall),
              ),
            ),
            for (var i = firstIndex; i < destinations.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: ListTile(
                  minTileHeight: 56,
                  selected: i == selectedIndex,
                  selectedTileColor: colors.primaryContainer,
                  selectedColor: colors.onPrimaryContainer,
                  iconColor: colors.onSurfaceVariant,
                  shape: const StadiumBorder(),
                  leading: destinations[i].icon,
                  title: Text(destinations[i].label),
                  onTap: () {
                    Navigator.pop(context);
                    onDestinationSelected(i);
                  },
                ),
              ),
            if (footer.isNotEmpty) const Divider(height: 24),
            ...footer,
          ],
        ),
      ),
    );
  }
}
