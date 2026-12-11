// Seasonal illustration widget: paints the spring, summer or autumn scene in
// its day or dusk variant, scaled to cover any box, and keeps it out of the
// semantics tree because it is decoration only.
import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart';
import 'autumn_scene.dart';
import 'botanical_art.dart';
import 'scene_parts.dart';
import 'spring_scene.dart';
import 'summer_scene.dart';

class SeasonPageBackground extends StatelessWidget {
  const SeasonPageBackground({
    super.key,
    required this.palette,
    required this.welcome,
    this.revealForeground = false,
  });

  final GardenPalette palette;
  final bool welcome;
  final bool revealForeground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final surface = theme.scaffoldBackgroundColor;
    final alignment = switch (palette) {
      GardenPalette.spring => const Alignment(-.28, 0),
      GardenPalette.summer => const Alignment(.12, 0),
      GardenPalette.autumn => const Alignment(.24, 0),
    };
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          SeasonScene(
            palette: palette,
            dark: dark,
            alignment: alignment,
            page: true,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: welcome
                    ? <Color>[
                        surface.withValues(alpha: .98),
                        surface.withValues(alpha: dark ? .84 : .74),
                        surface.withValues(alpha: .025),
                        Colors.transparent,
                      ]
                    : [
                        surface.withValues(alpha: .98),
                        surface.withValues(alpha: .91),
                        surface.withValues(alpha: revealForeground ? .58 : .81),
                        surface.withValues(
                          alpha: revealForeground ? .14 : (dark ? .69 : .58),
                        ),
                      ],
                stops: welcome
                    ? const [0, .33, .57, 1]
                    : const [0, .35, .61, 1],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SeasonScene extends StatelessWidget {
  const SeasonScene({
    required this.palette,
    required this.dark,
    this.alignment = Alignment.center,
    this.page = false,
    super.key,
  });

  final GardenPalette palette;
  final bool dark;
  final Alignment alignment;
  final bool page;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: SeasonScenePainter(
          palette,
          dark: dark,
          alignment: alignment,
          page: page,
        ),
        foregroundPainter: page ? null : const PaperGrain(),
        size: Size.infinite,
        isComplex: true,
      ),
    ),
  );
}

class SeasonScenePainter extends CustomPainter {
  const SeasonScenePainter(
    this.palette, {
    required this.dark,
    this.alignment = Alignment.center,
    this.page = false,
  });

  final GardenPalette palette;
  final bool dark;
  final Alignment alignment;
  final bool page;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final scale = [
      size.width / sceneWidth,
      size.height * (page ? .68 : 1) / sceneHeight,
    ].reduce((a, b) => a > b ? a : b);
    final dx = (size.width - sceneWidth * scale) * (alignment.x + 1) / 2;
    final dy = page && sceneHeight * scale <= size.height
        ? size.height - (size.height * .064).clamp(0, 56) - sceneHeight * scale
        : (size.height - sceneHeight * scale) * (alignment.y + 1) / 2;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(dx, dy);
    canvas.scale(scale);
    final portrait = page && size.width < size.height;
    switch (palette) {
      case GardenPalette.spring:
        paintSpringScene(canvas, dark, portrait: portrait);
      case GardenPalette.summer:
        paintSummerScene(canvas, dark, portrait: portrait);
      case GardenPalette.autumn:
        paintAutumnScene(canvas, dark, portrait: portrait);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SeasonScenePainter oldDelegate) =>
      oldDelegate.page != page ||
      oldDelegate.palette != palette ||
      oldDelegate.dark != dark ||
      oldDelegate.alignment != alignment;
}
