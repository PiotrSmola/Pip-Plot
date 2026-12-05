// Home navigation with an inset surface, compact dock and overflow drawer.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

typedef GardenDestination = ({IconData icon, String label});

const gardenBarInset = 12.0;

class GardenBarSurface extends StatelessWidget {
  const GardenBarSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerHigh,
      elevation: 3,
      shadowColor: colors.shadow.withValues(alpha: .19),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class GardenDock extends StatelessWidget {
  const GardenDock({
    super.key,
    required this.destinations,
    required this.visibleCount,
    required this.moreLabel,
    required this.selected,
    required this.onSelect,
  });

  final List<GardenDestination> destinations;
  final int visibleCount;
  final String moreLabel;
  final int selected;
  final ValueChanged<int> onSelect;

  static const _maxWidth = 640.0;
  static const _innerInset = 6.0;

  static int slots(BuildContext context, double width, int destinations) {
    final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
    final slotWidth = (64 * scale).clamp(64.0, 108.0);
    final surfaceWidth = (width - 2 * gardenBarInset).clamp(0, _maxWidth);
    return ((surfaceWidth - 2 * _innerInset) / slotWidth).floor().clamp(
      2,
      destinations,
    );
  }

  static int _labelWidth(BuildContext context, String label) {
    final style = Theme.of(context).textTheme.labelMedium;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    var width = 0.0;
    for (final word in label.split(' ')) {
      painter.text = TextSpan(text: word, style: style);
      painter.layout();
      width = math.max(width, painter.width);
    }
    painter.dispose();
    return math.max(64, width.ceil() + 12);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(gardenBarInset, 4, gardenBarInset, 8),
      child: Align(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: GardenBarSurface(
            child: Padding(
              padding: const EdgeInsets.all(_innerInset),
              child: Row(
                children: [
                  for (var index = 0; index < visibleCount; index++)
                    Expanded(
                      flex: _labelWidth(context, destinations[index].label),
                      child: _DockButton(
                        destination: destinations[index],
                        selected: selected == index,
                        onTap: () => onSelect(index),
                      ),
                    ),
                  if (visibleCount < destinations.length)
                    Expanded(
                      flex: _labelWidth(context, moreLabel),
                      child: _DockButton(
                        destination: (icon: Icons.more_horiz, label: moreLabel),
                        selected: selected >= visibleCount,
                        onTap: () => Scaffold.of(context).openEndDrawer(),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _DockButton extends StatelessWidget {
  const _DockButton({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final GardenDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final foreground = selected
        ? colors.onSecondaryContainer
        : colors.onSurfaceVariant;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    return Semantics(
      button: true,
      selected: selected,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: selected ? colors.secondaryContainer : Colors.transparent,
          shape: shape,
          child: InkWell(
            onTap: onTap,
            customBorder: shape,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(destination.icon, size: 23, color: foreground),
                    const SizedBox(height: 3),
                    Text(
                      destination.label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: foreground,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
