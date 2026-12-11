// Botanical details in the foreground of the guide landscapes. All coordinates
// use the last 144 units of a 100-unit high scene, anchored to the crop rows.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'scene_parts.dart' show fill, stroke;

class CropDetailPainter extends CustomPainter {
  const CropDetailPainter(this.cropId);

  final String? cropId;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || cropId == null) return;
    final unit = math.min(size.height / 100, size.width / 300);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(size.width - 144 * unit, size.height - 100 * unit);
    canvas.scale(unit);
    _Foreground(canvas).draw(cropId!, size.height / unit - 100);
    canvas.restore();
  }

  @override
  bool shouldRepaint(CropDetailPainter oldDelegate) =>
      oldDelegate.cropId != cropId;
}

const _green = Color(0xff3d7832);
const _sage = Color(0xff80ad40);
const _deep = Color(0xff204f35);
const _gold = Color(0xfff8b838);
const _red = Color(0xffda3331);
const _cream = Color(0xfffff1ae);

class _Foreground {
  _Foreground(this.canvas);
  final Canvas canvas;

  void draw(String crop, double extraHeight) {
    switch (crop) {
      case 'apple' || 'pear' || 'sour_cherry' || 'sweet_cherry' || 'plum':
        canvas.translate(0, -extraHeight);
        _orchard(crop);
      case 'blackcurrant' ||
          'redcurrant' ||
          'gooseberry' ||
          'highbush_blueberry' ||
          'strawberry' ||
          'raspberry':
        _berries(crop);
      case 'winter_wheat' || 'spring_wheat':
        _wheat(crop == 'winter_wheat');
      case 'corn_poppy' ||
          'cornflower' ||
          'cosmos' ||
          'dahlia' ||
          'rose' ||
          'tulip' ||
          'hydrangea' ||
          'forsythia' ||
          'flower_meadow':
        _border(crop);
      case 'carrot' || 'beet' || 'radish' || 'onion' || 'lettuce':
        for (final (x, y, s) in [
          (31.0, 87.0, .62),
          (69.0, 102.0, 1.0),
          (121.0, 105.0, .79),
          (145.0, 88.0, .61),
        ]) {
          _place(x, y, s, 0, () => _row(crop));
        }
      case 'pea' || 'bush_bean' || 'cucumber' || 'potato' || 'tomato':
        _vine(crop);
    }
  }

  void _place(
    double x,
    double y,
    double scale,
    double angle,
    VoidCallback draw,
  ) {
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(scale);
    canvas.rotate(angle);
    draw();
    canvas.restore();
  }

  static final _blade = Path()
    ..moveTo(0, 0)
    ..cubicTo(-8, -3, -9, -11, -1, -23)
    ..cubicTo(1, -19, 8, -14, 6, -7)
    ..quadraticBezierTo(5, -3, 0, 0);
  static final _half = Path()
    ..moveTo(0, 0)
    ..cubicTo(-8, -3, -9, -11, -1, -23)
    ..quadraticBezierTo(-2, -9, 0, 0);
  static final _veins = Path()
    ..moveTo(0, 1)
    ..quadraticBezierTo(-2, -8, -1, -22)
    ..moveTo(-.7, -5)
    ..lineTo(-5, -10)
    ..moveTo(-.7, -5)
    ..lineTo(5, -10)
    ..moveTo(-1, -10)
    ..lineTo(-5, -15)
    ..moveTo(-1, -9)
    ..lineTo(4, -14)
    ..moveTo(-1, -13)
    ..lineTo(2, -17);
  void _leaf(
    double x,
    double y,
    double angle,
    double length,
    Color green, {
    double breadth = 1,
  }) {
    _place(x, y, length / 23, angle, () {
      canvas.scale(breadth, 1);
      canvas.drawPath(_blade, fill(green));
      canvas.drawPath(_half, fill(const Color(0x35fff2a3)));
      canvas.drawPath(_blade, stroke(const Color(0x66425922), .48));
      canvas.drawPath(_veins, stroke(const Color(0x9ffff4aa), .48));
    });
  }

  void _round(Offset at, double radius, Color color, {double height = 1}) {
    final oval = Rect.fromCenter(
      center: at,
      width: radius * 2,
      height: radius * 2 * height,
    );
    canvas.drawOval(
      oval,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.52),
          radius: .79,
          colors: [
            Color.lerp(color, _cream, .46)!,
            color,
            Color.lerp(color, const Color(0xff240f20), .49)!,
          ],
          stops: const [0, .48, 1],
        ).createShader(oval),
    );
    canvas.drawOval(oval, stroke(const Color(0x66371c26), .65));
    canvas.drawOval(
      Rect.fromCenter(
        center: at.translate(-radius * .34, -radius * .48 * height),
        width: radius * .43,
        height: radius * .25,
      ),
      fill(const Color(0xa6fff6dc)),
    );
  }

  void _row(String crop) {
    final beet = crop == 'beet';
    final carrot = crop == 'carrot';
    final lettuce = crop == 'lettuce';
    if (lettuce) {
      for (var i = 0; i < 11; i++) {
        final angle = (i - 5) * .315;
        _leaf(
          0,
          -8,
          angle,
          i.isEven ? 33 : 39,
          i.isEven ? _green : _sage,
          breadth: 1.55,
        );
      }
      _round(const Offset(0, -23), 20, const Color(0xffa3cc4e));
      for (final sign in [-1.0, 1.0]) {
        _leaf(
          sign * 4,
          -5,
          sign * .55,
          34,
          const Color(0xff8eba3c),
          breadth: 1.56,
        );
        _leaf(0, -6, sign * .22, 25, const Color(0xffc7df68), breadth: 1.35);
      }
    } else {
      for (var i = -3; i <= 3; i++) {
        final angle = i * .28;
        final length = (i.isEven ? 45.0 : 38.0) - i.abs() * 2;
        if (carrot) {
          _place(0, -23, 1, angle, () {
            canvas.drawLine(
              Offset.zero,
              Offset(0, -length),
              stroke(_green, 1.2),
            );
            for (var k = 1; k <= 4; k++) {
              final y = -k * length / 5;
              final l = 15.0 - k * 1.6;
              _leaf(0, y, -.8, l, _green, breadth: .58);
              _leaf(0, y, .82, l, _sage, breadth: .65);
            }
          });
        } else {
          _leaf(
            0,
            -22,
            angle,
            length,
            i.isEven ? _sage : _green,
            breadth: crop == 'onion' ? .25 : 1,
          );
          if (beet) {
            canvas.drawLine(
              const Offset(0, -21),
              Offset(
                math.sin(angle) * length * .76,
                -22 - math.cos(angle) * length * .76,
              ),
              stroke(const Color(0xff963048), 1.25),
            );
          }
        }
      }
      final skin = switch (crop) {
        'beet' => const Color(0xff9f2254),
        'radish' => const Color(0xffef2254),
        'onion' => const Color(0xffe6a439),
        _ => const Color(0xffff7422),
      };
      _round(
        Offset(0, carrot ? -9 : -14),
        carrot ? 13 : 18,
        skin,
        height: carrot ? 1.52 : 1,
      );
      for (var i = 0; i < 4; i++) {
        final line = Path();
        if (crop == 'onion') {
          line
            ..moveTo(0, -31)
            ..quadraticBezierTo((i - 1.6) * 17, -18, (i - 1.6) * 4, 1);
        } else {
          final y = -23.0 + i * 5;
          final x = i.isEven ? -11.0 : 3.0;
          line
            ..moveTo(x, y)
            ..relativeQuadraticBezierTo(3, 1.6, 7, .4);
        }
        canvas.drawPath(line, stroke(const Color(0x66ffedbc), 1.15));
      }
    }
    canvas.drawPath(
      Path()
        ..moveTo(-29, 0)
        ..quadraticBezierTo(-21, -12, -12, -6)
        ..quadraticBezierTo(2, -3, 10, -8)
        ..quadraticBezierTo(24, -11, 32, 1)
        ..close(),
      fill(const Color(0xff73422a)),
    );
    for (var i = 0; i < 13; i++) {
      canvas.drawOval(
        Rect.fromLTWH(
          -23 + i * 3.6,
          -5.5 + math.sin(i * 1.5) * 2,
          2.4 + i % 3,
          1.55,
        ),
        fill(i.isEven ? const Color(0xffc0874b) : const Color(0xff462719)),
      );
    }
  }

  void _vine(String crop) {
    final pod = crop == 'pea' || crop == 'bush_bean';
    final stem = Path()
      ..moveTo(106, 106)
      ..cubicTo(44, 76, 108, 33, 48, 31)
      ..moveTo(78, 61)
      ..quadraticBezierTo(114, 29, 143, 54)
      ..moveTo(31, 96)
      ..quadraticBezierTo(37, 71, 81, 69);
    canvas.drawPath(stem, stroke(_deep, 3));
    canvas.drawPath(stem, stroke(_sage, 1.1));
    for (final (x, y, a, l) in [
      (56.0, 32.0, -1.23, 31.0),
      (73.0, 43.0, .45, 28.0),
      (76.0, 53.0, -1.27, 29.0),
      (133.0, 49.0, .48, 33.0),
      (84.0, 91.0, -1.36, 41.0),
      (111.0, 94.0, .98, 39.0),
      (130.0, 97.0, 1.44, 30.0),
      (100.0, 104.0, -.52, 33.0),
      (38.0, 84.0, -1.24, 28.0),
    ]) {
      _leaf(x, y, a, l, _deep, breadth: 1.18);
      _leaf(x, y, a - .68, l * .79, _sage);
    }
    if (pod) {
      canvas.drawPath(
        Path()
          ..moveTo(51, 32)
          ..cubicTo(45, 8, 24, 18, 37, 22)
          ..quadraticBezierTo(43, 22, 40, 16),
        stroke(_green, 1.1),
      );
    }
    if (crop == 'potato') {
      for (final (x, y, r) in [
        (64.0, 52.0, 17.0),
        (89.0, 69.0, 14.0),
        (129.0, 80.0, 15.0),
        (37.0, 77.0, 11.0),
      ]) {
        _bloom(x, y, r, const Color(0xffb498e4), 5);
      }
      return;
    }
    for (final (x, y, s, angle) in [
      (134.0, 61.0, .77, .15),
      (87.0, 54.0, .84, -.26),
      (69.0, 42.0, 1.0, .35),
    ]) {
      _place(x, y, s, angle, () {
        if (crop == 'tomato') {
          _round(const Offset(0, 20), 19, _red, height: .92);
          for (var i = 0; i < 5; i++) {
            _leaf(0, 4, (i - 2) * .82 + math.pi, 11, _green, breadth: .45);
          }
        } else {
          canvas.rotate(-.07);
          final pea = crop == 'pea';
          final cucumber = crop == 'cucumber';
          final path = Path()
            ..moveTo(0, 0)
            ..cubicTo(-13, 10, -15, 37, -3, 51)
            ..quadraticBezierTo(0, 54, 4, 50)
            ..cubicTo(-2, 33, 11, 7, 0, 0);
          if (!pea && !cucumber) canvas.scale(.58, 1.07);
          canvas.drawPath(path, fill(cucumber ? _green : _sage));
          canvas.drawPath(path, stroke(_deep, 1.2));
          canvas.drawPath(
            Path()
              ..moveTo(-1, 4)
              ..quadraticBezierTo(-14, 28, -1, 50),
            stroke(const Color(0xffc7d957), 1.35),
          );
          if (pea) {
            for (var i = 0; i < 5; i++) {
              _round(
                Offset(-3.3 - math.sin(i * .8) * 2, 10.0 + i * 8),
                3.7,
                const Color(0xffbada4b),
              );
            }
          }
          if (cucumber) {
            for (var i = 0; i < 20; i++) {
              canvas.drawCircle(
                Offset(
                  -1.6 - math.sin(i * .17) * 5 + 3 * math.sin(i * 4),
                  6.0 + i * 2,
                ),
                .65,
                fill(_cream),
              );
            }
          }
        }
      });
    }
    _bloom(57, 38, 7, pod ? const Color(0xfff4ddff) : _gold, 5);
    _bloom(119, 87, 6, pod ? const Color(0xfffff7dd) : _gold, 5);
  }

  void _wheat(bool winter) {
    final husk = winter ? const Color(0xff93ad69) : const Color(0xffefb738);
    final lit = winter ? const Color(0xffe6f3c8) : const Color(0xffffe580);
    final shaft = winter ? const Color(0xff456e52) : const Color(0xff995d22);
    for (final (x, y, s, a) in [
      (12.0, 66.0, .62, -.3),
      (38.0, 69.0, .85, .25),
      (106.0, 72.0, .75, -.08),
      (132.0, 68.0, .83, .31),
      (76.0, 62.0, 1.0, -.17),
    ]) {
      _place(x, y, s, a, () {
        canvas.drawLine(
          const Offset(0, 59),
          const Offset(0, -29),
          stroke(shaft, 2.1),
        );
        _leaf(0, 36, .57, 45, shaft, breadth: .26);
        _leaf(0, 42, -.8, 43, husk, breadth: .32);
        for (var i = 0; i < 6; i++) {
          for (final side in [-1.0, 1.0]) {
            final y = -i * 5.0 + side * .96;
            canvas.drawLine(
              Offset(5 * side, y - 7),
              Offset(9 * side, y - 19),
              stroke(lit, .8),
            );
            _leaf(
              0,
              y,
              -.02 + side * .54,
              12,
              side > 0 ? husk : lit,
              breadth: .78,
            );
          }
        }
        _leaf(0, -25, 0, 13, lit, breadth: .74);
      });
    }
  }

  void _orchard(String crop) {
    final branch = Path()
      ..moveTo(154, -2)
      ..cubicTo(95, 5, 85, 40, 4, 30)
      ..moveTo(108, 11)
      ..quadraticBezierTo(119, 28, 149, 51);
    canvas.drawPath(branch, stroke(const Color(0xff5d3729), 5));
    canvas.drawPath(
      branch.shift(const Offset(0, -1.2)),
      stroke(const Color(0xffbf844b), 1.2),
    );
    for (final (x, y, a, l) in [
      (29.0, 31.0, -1.91, 31.0),
      (47.0, 30.0, -.84, 39.0),
      (51.0, 30.0, .36, 31.0),
      (74.0, 25.0, 1.88, 33.0),
      (101.0, 14.0, -.64, 29.0),
      (119.0, 25.0, 1.56, 35.0),
      (141.0, 43.0, 3.38, 34.0),
      (29.0, 30.0, .26, 20.0),
    ]) {
      _leaf(x, y, a, l, _deep);
      _leaf(x, y, a + .78, l * .86, _sage);
    }
    final cherry = crop.endsWith('cherry');
    for (final (x, y, s) in [
      (24.0, 31.0, .62),
      (129.0, 35.0, .8),
      (65.0, 27.0, 1.0),
    ]) {
      _place(x, y, s, -.15, () {
        final skin = switch (crop) {
          'sour_cherry' => const Color(0xffa71740),
          'plum' => const Color(0xff74396f),
          'pear' => const Color(0xffc7ba32),
          _ => _red,
        };
        if (cherry) {
          canvas.drawPath(
            Path()
              ..moveTo(-13, 31)
              ..quadraticBezierTo(-3, 13, 0, 0)
              ..quadraticBezierTo(1, 21, 10, 37),
            stroke(_green, 1.9),
          );
          _round(const Offset(-13, 32), 12, skin);
          _round(const Offset(9, 39), 13, skin);
        } else {
          canvas.drawLine(
            Offset.zero,
            const Offset(0, 16),
            stroke(const Color(0xff603a20), 2.3),
          );
          if (crop == 'pear') {
            canvas.drawPath(
              Path()
                ..moveTo(-17, 31)
                ..cubicTo(-8, 24, -13, 8, -2, 8)
                ..cubicTo(10, 8, 7, 23, 16, 30)
                ..close(),
              fill(skin),
            );
            _round(const Offset(0, 35), 19, skin);
            for (var i = 0; i < 22; i++) {
              canvas.drawCircle(
                Offset(math.sin(i * 7) * 13, 31.0 + math.cos(i * 2) * 10),
                .5,
                fill(const Color(0xff866229)),
              );
            }
          } else if (crop == 'plum') {
            _round(const Offset(0, 31), 17, skin, height: 1.26);
            canvas.drawPath(
              Path()
                ..moveTo(4, 12)
                ..quadraticBezierTo(13, 33, 3, 51),
              stroke(const Color(0xff552755), 1.1),
            );
          } else {
            final apple = Path()
              ..moveTo(0, 16)
              ..cubicTo(-24, 4, -28, 31, -16, 48)
              ..cubicTo(-9, 57, -4, 52, 1, 52)
              ..cubicTo(11, 58, 18, 47, 21, 33)
              ..cubicTo(26, 12, 10, 10, 0, 16);
            canvas.drawPath(
              apple,
              Paint()
                ..shader = const RadialGradient(
                  center: Alignment(-.45, -.58),
                  radius: .85,
                  colors: [
                    Color(0xffffb048),
                    Color(0xffde3622),
                    Color(0xff9a142a),
                  ],
                ).createShader(apple.getBounds()),
            );
            canvas.drawPath(
              Path()
                ..moveTo(-15, 28)
                ..quadraticBezierTo(-14, 20, -7, 20),
              stroke(const Color(0x99ffedb9), 2.6),
            );
          }
        }
        _leaf(0, 4, -1.96, 24, _green);
      });
    }
  }

  void _berries(String crop) {
    final skin = switch (crop) {
      'blackcurrant' => const Color(0xff41294b),
      'highbush_blueberry' => const Color(0xff415d98),
      'gooseberry' => const Color(0xff94b838),
      'raspberry' => const Color(0xffd12a4d),
      _ => _red,
    };
    final stem = Path()
      ..moveTo(17, 100)
      ..quadraticBezierTo(58, 10, 153, 30)
      ..moveTo(95, 110)
      ..quadraticBezierTo(126, 84, 120, 21);
    canvas.drawPath(stem, stroke(_green, 3));
    for (final (x, y, angle) in [
      (43.0, 57.0, -1.25),
      (62.0, 42.0, -.46),
      (89.0, 33.0, -.21),
      (120.0, 28.0, .99),
      (114.0, 80.0, -.8),
      (44.0, 99.0, -1.1),
      (88.0, 106.0, .35),
    ]) {
      _leaf(x, y, angle, 39, _deep, breadth: 1.22);
      _leaf(x, y, angle - 1, 31, _sage, breadth: 1.35);
      _leaf(x, y, angle + .8, 30, _green);
    }
    for (final (x, y, s) in [
      (35.0, 60.0, .63),
      (134.0, 54.0, .87),
      (73.0, 38.0, 1.0),
    ]) {
      _place(x, y, s, .08, () {
        canvas.drawLine(Offset.zero, const Offset(-1, 22), stroke(_green, 1.7));
        if (crop == 'strawberry') {
          final fruit = Path()
            ..moveTo(0, 50)
            ..cubicTo(-34, 19, -13, 9, 0, 15)
            ..cubicTo(15, 8, 29, 25, 0, 50);
          canvas.drawPath(
            fruit,
            Paint()
              ..shader = const LinearGradient(
                colors: [
                  Color(0xfffd7540),
                  Color(0xffd20b32),
                  Color(0xff900a27),
                ],
              ).createShader(fruit.getBounds()),
          );
          for (var j = 0; j < 4; j++) {
            for (var k = 0; k < 4 - j; k++) {
              canvas.drawOval(
                Rect.fromLTWH(-10.0 + 6 * k + 3 * j, 21 + j * 6.4, 1.75, 2.95),
                fill(_cream),
              );
            }
          }
        } else if (crop == 'raspberry') {
          for (var row = 0; row < 5; row++) {
            final n = [3, 4, 4, 3, 2][row];
            for (var i = 0; i < n; i++) {
              _round(
                Offset((i - (n - 1) / 2) * 7.5, 17.0 + row * 6.7),
                5.4,
                skin,
              );
            }
          }
        } else if (crop == 'gooseberry') {
          _round(const Offset(-10, 22), 12, skin, height: 1.12);
          _round(const Offset(10, 32), 14, skin, height: 1.12);
          for (final x in [-10.0, 10.0]) {
            final y = x < 0 ? 22.0 : 32.0;
            for (final k in [-1, 0, 1]) {
              canvas.drawPath(
                Path()
                  ..moveTo(x, y - 13)
                  ..quadraticBezierTo(x + 13 * k, y, x, y + 13),
                stroke(const Color(0x90fff5af), .9),
              );
            }
            canvas.drawCircle(
              Offset(x, y + 13.5),
              1.8,
              fill(const Color(0xff564637)),
            );
          }
        } else {
          canvas.drawLine(
            const Offset(0, 8),
            const Offset(-2, 50),
            stroke(_green, 1.2),
          );
          for (final (x, y) in [
            (-9.0, 13.0),
            (8.0, 16.0),
            (0.0, 23.0),
            (-12.0, 28.0),
            (11.0, 31.0),
            (-2.0, 37.0),
            (5.0, 46.0),
            (-5.0, 52.0),
          ]) {
            _round(Offset(x, y), crop == 'highbush_blueberry' ? 9 : 7.8, skin);
            canvas.drawCircle(
              Offset(x + 2, y + 2),
              1.85,
              fill(const Color(0xff472331)),
            );
          }
        }
        for (var i = -2; i <= 2; i++) {
          _leaf(0, 10, math.pi + i * .61, 12, _green, breadth: .61);
        }
      });
    }
  }

  void _bloom(
    double x,
    double y,
    double radius,
    Color petal,
    int count, {
    int layers = 1,
    bool pointed = false,
  }) {
    _place(x, y, radius, 0, () {
      final blade = Path()..moveTo(0, 0);
      if (pointed) {
        blade
          ..quadraticBezierTo(-.25, -.6, 0, -1)
          ..quadraticBezierTo(.25, -.6, 0, 0);
      } else {
        final w = 3.7 / count;
        blade
          ..cubicTo(-w * .8, -.25, -w, -1.06, 0, -.96)
          ..cubicTo(w * .8, -1.11, w * .85, -.37, 0, 0);
      }
      for (var row = 0; row < layers; row++) {
        canvas.save();
        canvas.scale(1 - row * .2);
        canvas.rotate(row * 1.72);
        final light = Color.lerp(petal, _cream, .18 + .10 * row)!;
        final petals = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              light,
              petal,
              Color.lerp(petal, const Color(0xff631233), .5)!,
            ],
          ).createShader(const Rect.fromLTRB(-1, -1, 1, 0));
        for (var i = 0; i < count; i++) {
          canvas.rotate(2 * math.pi / count);
          canvas.drawPath(blade, petals);
          canvas.drawPath(blade, stroke(const Color(0x55ffe9cb), .037));
          canvas.drawLine(
            const Offset(0, -.3),
            const Offset(0, -.73),
            stroke(const Color(0x50fff1bc), .045),
          );
        }
        canvas.restore();
      }
      canvas.drawCircle(Offset.zero, .235, fill(const Color(0xff692437)));
      for (var i = 0; i < 8; i++) {
        canvas.rotate(math.pi / 4);
        canvas.drawCircle(const Offset(0, .22), .056, fill(_gold));
      }
      canvas.drawCircle(Offset.zero, .11, fill(_gold));
    });
  }

  void _border(String crop) {
    for (var i = 0; i < 13; i++) {
      final length = 23.0 + math.sin(i) * 10;
      _leaf(
        i * 11.7,
        103,
        math.sin(i * 3) * .65,
        length,
        i.isEven ? _green : _sage,
        breadth: .58,
      );
    }
    for (final (x, y, r) in [
      (25.0, 66.0, 16.0),
      (90.0, 72.0, 14.0),
      (128.0, 80.0, 17.0),
      (66.0, 45.0, 23.0),
    ]) {
      final kind = crop == 'flower_meadow'
          ? (x == 66
                ? 'corn_poppy'
                : x == 25
                ? 'cosmos'
                : 'cornflower')
          : crop;
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..quadraticBezierTo(x + 7, 83, x - 6, 104),
        stroke(_deep, 2.4),
      );
      _leaf(x + 1, y + 26, -1.2, 27, _green);
      _leaf(x + 1, y + 21, .89, 22, _sage);
      switch (kind) {
        case 'tulip':
          _place(x, y, r, 0, () {
            final cup = Path()
              ..moveTo(0, .81)
              ..quadraticBezierTo(-1, .58, -.77, -.94)
              ..lineTo(-.39, -.56)
              ..lineTo(-.09, -1.11)
              ..lineTo(.3, -.56)
              ..lineTo(.74, -.98)
              ..quadraticBezierTo(1, .54, 0, .81);
            canvas.drawPath(
              cup,
              Paint()
                ..shader = const LinearGradient(
                  colors: [
                    Color(0xfff69836),
                    Color(0xffe53645),
                    Color(0xffa62348),
                  ],
                ).createShader(cup.getBounds()),
            );
            canvas.drawPath(
              Path()
                ..moveTo(0, .74)
                ..quadraticBezierTo(-.54, .1, -.09, -1.04)
                ..quadraticBezierTo(.4, -.14, 0, .74),
              fill(const Color(0xffff6d49)),
            );
            canvas.drawPath(
              Path()
                ..moveTo(-.51, -.47)
                ..quadraticBezierTo(-.64, .15, -.3, .44),
              stroke(const Color(0xfffcb652), .074),
            );
          });
        case 'hydrangea':
          canvas.drawCircle(Offset(x, y), r, fill(const Color(0xff58558e)));
          for (var i = 0; i < 12; i++) {
            final a = i * 2.4;
            final d = math.sqrt(i / 12) * r * .9;
            _bloom(
              x + math.cos(a) * d,
              y + math.sin(a) * d,
              r * .38,
              i.isEven ? const Color(0xff749be2) : const Color(0xffa67dd9),
              4,
            );
          }
        case 'forsythia':
          for (var i = 0; i < 6; i++) {
            _bloom(x + (i.isEven ? -8 : 8), y - 13 + i * 7, r * .48, _gold, 4);
          }
        case 'rose':
          _bloom(x, y, r, const Color(0xffdb2350), 6, layers: 4);
        case 'dahlia':
          _bloom(
            x,
            y,
            r,
            const Color(0xfff57432),
            14,
            layers: 4,
            pointed: true,
          );
        case 'cosmos':
          _bloom(x, y, r, const Color(0xffec68ab), 9);
        case 'cornflower':
          _bloom(
            x,
            y,
            r,
            const Color(0xff3e68df),
            14,
            layers: 2,
            pointed: true,
          );
        default:
          _bloom(x, y, r, _red, 5);
          canvas.drawCircle(
            Offset(x, y),
            r * .23,
            fill(const Color(0xff311f27)),
          );
      }
    }
  }
}
