// Decorative kitchen-garden drawing for the welcome screen, in the same grid
// language as the plan editor and in the colours of the chosen palette:
// blossoms in spring, leafy rows in summer and ripe grain in autumn.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/garden_database.dart';
import '../common/scene_parts.dart';

class GardenIllustration extends CustomPainter {
  const GardenIllustration(this.colors);

  final GardenColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 360, size.height / 190);
    canvas.drawColor(colors.plotGround, BlendMode.src);
    final gridPen = Paint()
      ..color = colors.plotGrid
      ..strokeWidth = .8;
    for (var i = 0; i < 360; i += 15) {
      canvas.drawLine(
        Offset(i.toDouble(), 0),
        Offset(i.toDouble(), 190),
        gridPen,
      );
    }
    for (var i = 0; i < 190; i += 15) {
      canvas.drawLine(
        Offset(0, i.toDouble()),
        Offset(360, i.toDouble()),
        gridPen,
      );
    }
    canvas.translate(175, 96);
    canvas.rotate(-.16);
    const beds = [
      Rect.fromLTWH(-130, -68, 96, 55),
      Rect.fromLTWH(-130, 0, 96, 64),
      Rect.fromLTWH(-19, -68, 67, 132),
      Rect.fromLTWH(63, -68, 67, 55),
      Rect.fromLTWH(63, 0, 67, 64),
    ];
    final outline = stroke(colors.bedOutline, 1.3);
    final random = math.Random(3);
    for (var n = 0; n < beds.length; n++) {
      final bed = beds[n];
      final shape = RRect.fromRectAndRadius(bed, const Radius.circular(5));
      canvas.drawRRect(
        shape.shift(const Offset(1.5, 2.5)),
        fill(colors.bedOutline.withValues(alpha: .25)),
      );
      canvas.drawRRect(shape, fill(colors.beds[n % colors.beds.length]));
      canvas.drawRRect(shape, outline);
      for (var x = bed.left + 12; x < bed.right - 5; x += 18) {
        for (var y = bed.top + 12; y < bed.bottom - 4; y += 17) {
          _plant(canvas, Offset(x, y), random);
        }
      }
    }
    canvas.restore();
  }

  void _plant(Canvas canvas, Offset at, math.Random random) {
    final leaf = colors.bedOutline;
    final (x, y) = (at.dx, at.dy);
    switch (colors.palette) {
      case GardenPalette.spring:
        canvas.drawPath(
          Path()
            ..moveTo(x, y + 5)
            ..quadraticBezierTo(x - 1, y + 1, x, y - 2),
          stroke(leaf, 1),
        );
        paintTinyFlower(
          canvas,
          Offset(x, y - 3),
          1.8,
          const [
            Color(0xffe8506e),
            Color(0xfff6c343),
            Color(0xffb69ae0),
            Color(0xffffffff),
          ][random.nextInt(4)].withValues(alpha: colors.dark ? .75 : 1),
          const Color(0xfff2b51c),
        );
      case GardenPalette.summer:
        canvas.drawPath(
          Path()
            ..moveTo(x, y + 3)
            ..quadraticBezierTo(x - 7, y + 1, x - 5, y - 5)
            ..quadraticBezierTo(x, y - 5, x, y + 3)
            ..quadraticBezierTo(x + 7, y + 1, x + 6, y - 6)
            ..quadraticBezierTo(x + 1, y - 5, x, y + 5),
          stroke(leaf, 1.15),
        );
      case GardenPalette.autumn:
        canvas.drawLine(Offset(x, y + 5), Offset(x, y - 3), stroke(leaf, .9));
        for (var i = 0; i < 3; i++) {
          for (final side in [-1.0, 1.0]) {
            canvas.drawOval(
              Rect.fromCenter(
                center: Offset(x + side * 1.3, y - 3 - i * 2.4),
                width: 2,
                height: 3.2,
              ),
              fill(leaf),
            );
          }
        }
    }
  }

  @override
  bool shouldRepaint(GardenIllustration oldDelegate) =>
      oldDelegate.colors != colors;
}
