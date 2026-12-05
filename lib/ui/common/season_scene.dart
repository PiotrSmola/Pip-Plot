// Seasonal illustration widget: paints the spring, summer or autumn scene in
// its day or dusk variant, scaled to cover any box, and keeps it out of the
// semantics tree because it is decoration only.
import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart';
import 'autumn_scene.dart';
import 'scene_parts.dart';
import 'spring_scene.dart';
import 'summer_scene.dart';

class SeasonPageBackground extends StatelessWidget {
  const SeasonPageBackground({
    super.key,
    required this.palette,
    required this.welcome,
  });

  final GardenPalette palette;
  final bool welcome;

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
          SeasonScene(palette: palette, dark: dark, alignment: alignment),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  surface.withValues(alpha: dark ? .82 : .76),
                  surface.withValues(alpha: welcome ? .66 : .74),
                  surface.withValues(alpha: welcome ? .26 : (dark ? .70 : .65)),
                ],
                stops: const [0, .45, 1],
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
    super.key,
  });

  final GardenPalette palette;
  final bool dark;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: SeasonScenePainter(palette, dark: dark, alignment: alignment),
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
  });

  final GardenPalette palette;
  final bool dark;
  final Alignment alignment;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final scale = [
      size.width / sceneWidth,
      size.height / sceneHeight,
    ].reduce((a, b) => a > b ? a : b);
    final dx = (size.width - sceneWidth * scale) * (alignment.x + 1) / 2;
    final dy = (size.height - sceneHeight * scale) * (alignment.y + 1) / 2;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(dx, dy);
    canvas.scale(scale);
    switch (palette) {
      case GardenPalette.spring:
        paintSpringScene(canvas, dark);
      case GardenPalette.summer:
        paintSummerScene(canvas, dark);
      case GardenPalette.autumn:
        paintAutumnScene(canvas, dark);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SeasonScenePainter oldDelegate) =>
      oldDelegate.palette != palette ||
      oldDelegate.dark != dark ||
      oldDelegate.alignment != alignment;
}
