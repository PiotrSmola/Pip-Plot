// Reusable paper grain, sprout mark and seasonal margin illustrations.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart' show GardenPalette;
import 'scene_parts.dart' show fill, stroke;

class PaperGrain extends CustomPainter {
  const PaperGrain();

  static final _grain = _paper();

  static Paint _paper() {
    const edge = 256;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final random = math.Random(621);
    double point() => random.nextDouble() * edge;
    for (final ink in [const Color(0xff594530), const Color(0xfffff8dd)]) {
      for (final (count, radius, alpha) in [
        (11500, 1.2, .048),
        (3500, 1.9, .028),
        (420, 4.0, .013),
      ]) {
        final specks = List.generate(count, (_) => Offset(point(), point()));
        canvas.drawPoints(
          ui.PointMode.points,
          specks,
          stroke(ink.withValues(alpha: alpha), radius),
        );
      }
      final threads = Path();
      for (var i = 0; i < 490; i++) {
        final x = point();
        final y = point();
        threads
          ..moveTo(x, y)
          ..relativeLineTo(
            1 + random.nextDouble() * 6,
            random.nextDouble() * 4 - 2,
          );
      }
      canvas.drawPath(threads, stroke(ink.withValues(alpha: .057), .8));
    }
    final picture = recorder.endRecording();
    final tile = picture.toImageSync(edge, edge);
    picture.dispose();
    final shader = ui.ImageShader(
      tile,
      TileMode.repeated,
      TileMode.repeated,
      Matrix4.diagonal3Values(.63, .63, 1).storage,
    );
    tile.dispose();
    return Paint()..shader = shader;
  }

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawRect(Offset.zero & size, _grain);

  @override
  bool shouldRepaint(PaperGrain oldDelegate) => false;
}

class GardenMark extends CustomPainter {
  const GardenMark(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 36, size.height / 36);
    canvas.drawCircle(const Offset(9, 7), 4.2, fill(const Color(0xffefa642)));
    canvas.drawPath(
      Path()
        ..moveTo(18, 30)
        ..quadraticBezierTo(15, 9, 33, 4)
        ..quadraticBezierTo(33, 18, 19, 19)
        ..close(),
      fill(color),
    );
    canvas.drawPath(
      Path()
        ..moveTo(17, 26)
        ..quadraticBezierTo(5, 26, 2, 14)
        ..quadraticBezierTo(14, 13, 17, 26),
      fill(const Color(0xff739b4c)),
    );
    canvas.drawPath(
      Path()
        ..moveTo(3, 32)
        ..quadraticBezierTo(16, 25, 33, 32)
        ..moveTo(18, 29)
        ..lineTo(17, 21),
      stroke(color, 2.4),
    );
    canvas.drawPath(
      Path()
        ..moveTo(20, 17)
        ..quadraticBezierTo(22, 12, 29, 8)
        ..moveTo(8, 18)
        ..lineTo(15, 24),
      stroke(const Color(0xbbfffbdd), 1.25),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(GardenMark oldDelegate) => oldDelegate.color != color;
}

class BotanicalSprig extends StatelessWidget {
  const BotanicalSprig(this.palette, {super.key, this.width = 120});
  final GardenPalette? palette;
  final double width;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(width),
      painter: _Sprig(
        palette ?? GardenPalette.spring,
        Theme.of(context).brightness == Brightness.dark,
      ),
    ),
  );
}

class _Sprig extends CustomPainter {
  const _Sprig(this.palette, this.dark);
  final GardenPalette palette;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 120, size.height / 120);
    final autumn = palette == GardenPalette.autumn;
    final twig = dark ? const Color(0xffbfc381) : const Color(0xff736334);
    final shades = autumn
        ? [
            const Color(0xffa7532d),
            const Color(0xffe2963c),
            const Color(0xff9b8839),
          ]
        : [
            const Color(0xff347158),
            const Color(0xff78984b),
            const Color(0xff9ebd66),
          ];
    canvas.drawPath(
      Path()
        ..moveTo(119, 4)
        ..quadraticBezierTo(88, 19, 69, 53)
        ..quadraticBezierTo(57, 78, 27, 83)
        ..moveTo(93, 24)
        ..quadraticBezierTo(81, 43, 91, 77)
        ..moveTo(73, 47)
        ..quadraticBezierTo(56, 44, 31, 53)
        ..moveTo(57, 69)
        ..lineTo(59, 95),
      stroke(twig, 1.8),
    );

    void leaf(double x, double y, double length, double angle, int shade) {
      final color = shades[shade];
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      canvas.scale(length / 30);
      final blade = Path()
        ..moveTo(0, 0)
        ..cubicTo(5, -11, 19, -9, 30, 0)
        ..cubicTo(21, 3, 11, 12, 0, 0);
      canvas.drawPath(blade, fill(color));
      canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..cubicTo(5, -11, 19, -9, 30, 0)
          ..quadraticBezierTo(12, -2, 0, 0),
        fill(const Color(0x33fffec1)),
      );
      final veins = Path()
        ..moveTo(-1, 0)
        ..quadraticBezierTo(14, -2, 28, 0);
      for (var i = 4.0; i < 19; i += 4.5) {
        veins
          ..moveTo(i, -.5)
          ..lineTo(i + 4, -5)
          ..moveTo(i + 1, -.5)
          ..lineTo(i + 4, 3.8);
      }
      canvas.drawPath(veins, stroke(const Color(0x98fff6bf), .52));
      canvas.restore();
    }

    leaf(96, 22, 29, -2.14, 0);
    leaf(95, 22, 25, .26, 2);
    leaf(79, 40, 34, -2.4, 1);
    leaf(88, 51, 30, -.45, 0);
    leaf(89, 59, 28, .46, 1);
    leaf(91, 70, 30, 1.24, 2);
    leaf(57, 47, 24, -2.56, 2);
    leaf(54, 47, 29, 2.64, 0);
    leaf(60, 66, 21, -2.77, 1);
    leaf(36, 81, 31, 3.03, 1);
    leaf(32, 82, 25, 2.24, 2);
    leaf(52, 73, 28, 1.94, 0);
    leaf(59, 82, 28, 1.36, 1);

    void bloom(double x, double y, double radius) {
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(radius / 12);
      if (autumn) {
        for (final (dx, dy) in [(0.0, 7.0), (-5.0, -2.0), (6.0, -4.0)]) {
          canvas.drawCircle(Offset(dx, dy), 5.4, fill(const Color(0xffba4329)));
          canvas.drawCircle(
            Offset(dx - 1.6, dy - 1.3),
            3.2,
            fill(const Color(0xffeb6533)),
          );
          canvas.drawCircle(
            Offset(dx - 2, dy - 2),
            1.2,
            fill(const Color(0x99fff2ae)),
          );
          canvas.drawCircle(
            Offset(dx + 1.6, dy + 2),
            1.0,
            fill(const Color(0xff773426)),
          );
        }
      } else {
        final summer = palette == GardenPalette.summer;
        final petals = summer ? 12 : 5;
        for (var i = 0; i < petals; i++) {
          canvas.rotate(2 * math.pi / petals);
          final petal = Rect.fromCenter(
            center: const Offset(0, -6.4),
            width: summer ? 4.7 : 10.4,
            height: 12.5,
          );
          canvas.drawOval(
            petal,
            fill(summer ? const Color(0xfff9c14d) : const Color(0xffffd6d7)),
          );
          canvas.drawOval(
            petal,
            stroke(
              summer ? const Color(0xffe89b32) : const Color(0xffe48f97),
              .52,
            ),
          );
          canvas.drawPath(
            Path()
              ..moveTo(0, 0)
              ..lineTo(-1.6, -8)
              ..lineTo(0, -6)
              ..lineTo(1, -9)
              ..close(),
            fill(summer ? const Color(0xffe88a25) : const Color(0xfffa969f)),
          );
        }
        canvas.drawCircle(
          Offset.zero,
          summer ? 5 : 3.2,
          fill(summer ? const Color(0xff764523) : const Color(0xffce6444)),
        );
        for (var i = 0; i < 8; i++) {
          canvas.rotate(math.pi / 4);
          canvas.drawCircle(
            const Offset(0, 3.5),
            .72,
            fill(const Color(0xffffd970)),
          );
        }
        canvas.drawCircle(Offset.zero, 1.4, fill(const Color(0xffffdf7b)));
      }
      canvas.restore();
    }

    bloom(83, 42, 16);
    bloom(33, 49, 9);
    bloom(65, 70, 12.5);
    bloom(75, 85, 8);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Sprig oldDelegate) =>
      oldDelegate.palette != palette || oldDelegate.dark != dark;
}
