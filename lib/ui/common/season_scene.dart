// Seasonal illustration widget: paints the spring, summer or autumn scene in
// its day or dusk variant, scaled to cover any box, and keeps it out of the
// semantics tree because it is decoration only.
import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart';
import 'autumn_scene.dart';
import 'scene_parts.dart';
import 'spring_scene.dart';
import 'summer_scene.dart';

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
