// Decorative kitchen-garden drawing for the welcome screen, in the same grid
// language as the plan editor.
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

class GardenIllustration extends CustomPainter {
  const GardenIllustration();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 360, size.height / 190);
    canvas.drawColor(const Color(0xffe6ead7), BlendMode.src);
    final gridPen = Paint()
      ..color = const Color(0xffcdd4bc)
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
    final outline = Paint()
      ..color = moss
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    final leaf = Paint()
      ..color = moss.withValues(alpha: .8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15;
    for (var n = 0; n < beds.length; n++) {
      final bed = beds[n];
      final shape = RRect.fromRectAndRadius(bed, const Radius.circular(5));
      canvas.drawRRect(shape, Paint()..color = bedColors[n % bedColors.length]);
      canvas.drawRRect(shape, outline);
      for (var x = bed.left + 12; x < bed.right - 5; x += 18) {
        for (var y = bed.top + 12; y < bed.bottom - 4; y += 17) {
          canvas.drawPath(
            Path()
              ..moveTo(x, y + 3)
              ..quadraticBezierTo(x - 7, y + 1, x - 5, y - 5)
              ..quadraticBezierTo(x, y - 5, x, y + 3)
              ..quadraticBezierTo(x + 7, y + 1, x + 6, y - 6)
              ..quadraticBezierTo(x + 1, y - 5, x, y + 5),
            leaf,
          );
        }
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(GardenIllustration oldDelegate) => false;
}
