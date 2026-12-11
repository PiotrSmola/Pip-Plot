// Autumn harvest drawn in code: a low golden sun, a line of turning trees,
// a striped stubble field with sheaves, a standing wheat field, round bales,
// a scarecrow, birds and detailed wheat ears in front; a dusk variant with a
// large harvest moon.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'scene_parts.dart';

const _foliage = [
  Color(0xffd9822b),
  Color(0xffc4552d),
  Color(0xffe7b23c),
  Color(0xffa8452a),
];

void paintAutumnScene(Canvas canvas, bool dark, {required bool portrait}) {
  final sun = portrait
      ? const Offset(248, 72)
      : dark
      ? const Offset(360, 70)
      : const Offset(360, 74);
  final tone = SceneTone(
    dark: dark,
    night: const Color(0xff2a1a2c),
    amount: .52,
  );
  final random = math.Random(5);
  if (dark) {
    paintSky(
      canvas,
      const [Color(0xff1a1430), Color(0xff3e2740), Color(0xff8a4a3a)],
      const [0, .55, 1],
    );
    paintCirrus(canvas, tone, seed: 51);
    paintStars(
      canvas,
      random,
      70,
      const Rect.fromLTWH(0, 0, sceneWidth, 70),
      const Color(0xfffff1dc),
    );
    paintGlow(canvas, sun, 70, const Color(0xfff2a65a).withValues(alpha: .35));
    paintMoon(canvas, sun, portrait ? 16 : 22, const Color(0xfff5c27a));
  } else {
    paintSky(
      canvas,
      const [Color(0xff9fc7dc), Color(0xfff3dca8), Color(0xfff2b473)],
      const [0, .55, 1],
    );
    paintCirrus(canvas, tone, seed: 51);
    paintSun(canvas, sun, portrait ? 15 : 18, const Color(0xfffff0c0));
    paintCloud(
      canvas,
      const Offset(110, 30),
      .75,
      const Color(0xfffff6e6),
      const Color(0xfff2d3b0),
    );
    paintCloud(
      canvas,
      const Offset(230, 52),
      .45,
      const Color(0xfffff6e6),
      const Color(0xfff2d3b0),
    );
  }
  final birdColor = dark ? const Color(0xff120c18) : const Color(0xff5a4030);
  for (final (x, y, s) in const [
    (190.0, 34.0, 3.2),
    (202.0, 40.0, 2.6),
    (178.0, 42.0, 2.6),
    (214.0, 46.0, 2.2),
    (166.0, 49.0, 2.2),
    (226.0, 52.0, 1.8),
  ]) {
    paintBird(
      canvas,
      portrait ? Offset(317 + (x - 190) * .62, y * .65 + 41) : Offset(x, y),
      s,
      birdColor,
    );
  }
  paintHill(
    canvas,
    const [(0, 98), (120, 88), (250, 100), (380, 90), (480, 96)],
    tone(const Color(0xffcfb98f)),
    tone(const Color(0xffbfa577)),
  );
  for (var x = 4.0; x < sceneWidth; x += 7 + random.nextDouble() * 9) {
    final color = _foliage[random.nextInt(_foliage.length)];
    paintDistantTree(
      canvas,
      Offset(x, 103 + math.sin(x / 50) * 3),
      8 + random.nextDouble() * 7,
      tone(color),
      tone(Color.lerp(color, Colors.white, .3)!),
    );
  }
  final stubble = ridge(106, const [(0, 106), (240, 104), (480, 108)]);
  canvas.drawPath(stubble, fill(tone(const Color(0xffdcb767))));
  canvas.save();
  canvas.clipPath(stubble);
  for (var i = -20; i <= 20; i++) {
    final bottomX = 240 + i * 34.0;
    canvas.drawPath(
      Path()
        ..moveTo(240 + i * 6.0, 104)
        ..lineTo(240 + i * 6.0 + 2, 104)
        ..lineTo(bottomX + 9, sceneHeight)
        ..lineTo(bottomX, sceneHeight)
        ..close(),
      fill(tone(const Color(0xffc99f4e))),
    );
  }
  final cutStems = Path();
  final looseStraw = Path();
  for (var row = -38; row <= 38; row++) {
    for (var y = 107.0; y < sceneHeight; y += 1.2 + (y - 104) * .075) {
      final depth = (y - 104) / (sceneHeight - 104);
      final x =
          240 + row * (6 + depth * 28) + random.nextDouble() * (1 + depth * 4);
      if (x < 0 || x > sceneWidth) continue;
      final base = y + (random.nextDouble() - .5) * (1 + depth * 5);
      final h = (.65 + depth * 2.8) * (.65 + random.nextDouble() * .7);
      final lean = (random.nextDouble() - .6) * h;
      cutStems
        ..moveTo(x + lean - h * .4, base - h * .7)
        ..lineTo(x, base)
        ..lineTo(x + lean + h * .17, base - h);
      looseStraw
        ..moveTo(x + h * .4, base)
        ..lineTo(x + h * 1.7, base - h * .55);
    }
  }
  canvas.drawPath(cutStems, stroke(tone(const Color(0xffac8137)), .45));
  canvas.drawPath(looseStraw, stroke(tone(const Color(0xfff2d48a)), .5));
  canvas.restore();
  _paintBale(canvas, const Offset(84, 120), .55, tone);
  _paintBale(canvas, const Offset(108, 122), .6, tone);
  for (final (x, y, s) in const [
    (170.0, 118.0, .45),
    (205.0, 117.0, .42),
    (240.0, 117.0, .4),
    (150.0, 130.0, .6),
    (198.0, 129.0, .58),
    (246.0, 128.0, .56),
    (128.0, 147.0, .8),
    (196.0, 146.0, .78),
  ]) {
    _paintStook(canvas, Offset(x, y), s, tone);
  }
  paintTree(
    canvas,
    const Offset(335, 118),
    .76,
    trunk: tone(const Color(0xff77432b)),
    leaf: tone(const Color(0xffd86f2d)),
    light: tone(const Color(0xfff8b537)),
    shadow: tone(const Color(0xffa04227)),
    seed: 17,
  );
  _paintBale(canvas, const Offset(269, 124), .52, tone);
  _paintBale(canvas, const Offset(255, 151), .89, tone);
  _paintScarecrow(canvas, const Offset(300, 140), .9, tone);
  final wheat = Path()
    ..moveTo(330, 200)
    ..lineTo(330, 150)
    ..cubicTo(380, 132, 420, 124, 480, 120)
    ..lineTo(480, 200)
    ..close();
  canvas.drawPath(
    wheat,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [tone(const Color(0xffe9c35a)), tone(const Color(0xffd9a43c))],
      ).createShader(const Rect.fromLTRB(330, 120, 480, 200)),
  );
  canvas.save();
  canvas.clipPath(wheat);
  for (var i = 0; i < 320; i++) {
    final x = 330 + random.nextDouble() * 150;
    final y = 122 + random.nextDouble() * 78;
    final h = 2 + (y - 122) / 78 * 5;
    canvas.drawLine(
      Offset(x, y),
      Offset(x + .6, y - h),
      stroke(
        tone(i.isEven ? const Color(0xfff3d57a) : const Color(0xffc48f31)),
        .7,
      ),
    );
  }
  canvas.restore();
  paintTree(
    canvas,
    const Offset(40, 150),
    1.1,
    trunk: tone(const Color(0xff5e4030)),
    leaf: tone(const Color(0xffd5742a)),
    light: tone(const Color(0xffeeae47)),
    shadow: tone(const Color(0xffa94a26)),
    seed: 13,
    blossoms: [tone(const Color(0xffe9c040)), tone(const Color(0xffb8402a))],
    blossomCount: 20,
  );
  final leaf = Path()
    ..moveTo(-2.8, .2)
    ..quadraticBezierTo(-1.9, -1.6, -.4, -1.4)
    ..lineTo(.2, -1.9)
    ..quadraticBezierTo(1.7, -1.4, 2.8, -.3)
    ..quadraticBezierTo(.3, 1.9, -2.8, .2)
    ..close();
  final vein = stroke(tone(const Color(0xff9a5c2c)), .26);
  for (var i = 0; i < 105; i++) {
    final x = random.nextDouble() * sceneWidth;
    final y = x < 128
        ? 76 + random.nextDouble() * 106
        : 108 + random.nextDouble() * 73;
    final size = .35 + (y - 76) * .006;
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate((random.nextDouble() - .5) * 2.9);
    canvas.scale(size);
    canvas.drawPath(leaf, fill(tone(_foliage[i % _foliage.length])));
    canvas.drawLine(const Offset(-3.4, .45), const Offset(2.1, -.2), vein);
    canvas.restore();
  }
  for (var i = 0; i < 52; i++) {
    final x = -4.0 + i * 9.4 + random.nextDouble() * 6;
    final y = 192.0 + random.nextDouble() * 15;
    _paintEar(
      canvas,
      Offset(x, y),
      .48 + random.nextDouble() * .26,
      (random.nextDouble() - .5) * .5,
      tone,
    );
  }
  for (var i = 0; i < 9; i++) {
    _paintCornflower(
      canvas,
      Offset(
        12 + i * 55 + random.nextDouble() * 22,
        186 + random.nextDouble() * 8,
      ),
      tone,
    );
  }
}

void _paintBale(Canvas canvas, Offset base, double scale, SceneTone tone) {
  canvas.save();
  canvas.translate(base.dx, base.dy);
  canvas.scale(scale);
  canvas.drawOval(
    const Rect.fromLTRB(-16, -2, 18, 2),
    fill(tone(const Color(0xff9c7a3a)).withValues(alpha: .6)),
  );
  canvas.drawRRect(
    RRect.fromLTRBR(-14, -22, 10, 0, const Radius.circular(3)),
    fill(tone(const Color(0xffd7ae55))),
  );
  for (var x = -12.0; x < 10; x += 3) {
    canvas.drawLine(
      Offset(x, -21),
      Offset(x, -1),
      stroke(tone(const Color(0xffb98d3c)), .6),
    );
  }
  canvas.drawOval(
    const Rect.fromLTRB(4, -22, 18, 0),
    fill(tone(const Color(0xffe6c06a))),
  );
  for (var r = 1.5; r < 7; r += 1.6) {
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(11, -11),
        width: r * 2,
        height: r * 3,
      ),
      stroke(tone(const Color(0xffb98d3c)), .55),
    );
  }
  canvas.restore();
}

void _paintStook(Canvas canvas, Offset base, double scale, SceneTone tone) {
  canvas.save();
  canvas.translate(base.dx, base.dy);
  canvas.scale(scale);
  canvas.drawOval(
    const Rect.fromLTRB(-14, -2, 16, 2.5),
    fill(tone(const Color(0xff8e6a30)).withValues(alpha: .55)),
  );
  const straw = Color(0xffe2bb5c);
  const strawDark = Color(0xffb48b36);
  const strawLight = Color(0xfff2d888);
  for (final lean in [-.28, .26, -.1, .1, 0.0]) {
    canvas.save();
    canvas.rotate(lean);
    final bundle = Path()
      ..moveTo(-4.5, 0)
      ..lineTo(-2.2, -14)
      ..lineTo(-4, -24)
      ..lineTo(4, -24)
      ..lineTo(2.2, -14)
      ..lineTo(4.5, 0)
      ..close();
    canvas.drawPath(bundle, fill(tone(lean == 0 ? straw : strawDark)));
    for (var x = -3.5; x <= 3.5; x += 1.2) {
      canvas.drawLine(
        Offset(x, -1),
        Offset(x * .55, -14),
        stroke(tone(strawLight), .35),
      );
    }
    canvas.drawRect(
      const Rect.fromLTRB(-2.6, -15.2, 2.6, -13.2),
      fill(tone(const Color(0xff8a5f22))),
    );
    for (var i = 0; i < 7; i++) {
      final x = -3.6 + i * 1.2;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, -26 - (i % 2) * 1.2),
          width: 1.6,
          height: 4,
        ),
        fill(tone(i.isEven ? strawLight : straw)),
      );
    }
    canvas.restore();
  }
  canvas.restore();
}

void _paintScarecrow(Canvas canvas, Offset base, double scale, SceneTone tone) {
  canvas.save();
  canvas.translate(base.dx, base.dy);
  canvas.scale(scale);
  final pole = fill(tone(const Color(0xff6b4a2e)));
  canvas.drawRect(const Rect.fromLTRB(-1, -40, 1, 0), pole);
  canvas.drawRect(const Rect.fromLTRB(-16, -31, 16, -29), pole);
  canvas.drawPath(
    Path()
      ..moveTo(-12, -32)
      ..lineTo(12, -32)
      ..lineTo(9, -14)
      ..lineTo(-9, -14)
      ..close(),
    fill(tone(const Color(0xff3f6f8f))),
  );
  for (final y in [-28.0, -23.0, -18.0]) {
    canvas.drawLine(
      Offset(-10, y),
      Offset(10, y),
      stroke(tone(const Color(0xff2f5672)), .5),
    );
  }
  canvas.drawRect(
    const Rect.fromLTRB(-4, -24, 1, -19),
    fill(tone(const Color(0xffc4552d))),
  );
  for (final x in [-15.5, 15.5]) {
    for (var i = -1; i <= 1; i++) {
      canvas.drawLine(
        Offset(x, -30),
        Offset(x + x.sign * 2.5, -30 + i * 2),
        stroke(tone(const Color(0xffe2bb5c)), .7),
      );
    }
  }
  canvas.drawCircle(
    const Offset(0, -37),
    5,
    fill(tone(const Color(0xffe9d3a2))),
  );
  canvas.drawCircle(const Offset(-1.8, -37.5), .7, pole);
  canvas.drawCircle(const Offset(1.8, -37.5), .7, pole);
  canvas.drawPath(
    Path()
      ..moveTo(-2, -35)
      ..quadraticBezierTo(0, -33.8, 2, -35),
    stroke(tone(const Color(0xff6b4a2e)), .5),
  );
  canvas.drawRect(
    const Rect.fromLTRB(-9, -42, 9, -40.5),
    fill(tone(const Color(0xff7a5a2a))),
  );
  canvas.drawRRect(
    RRect.fromLTRBR(-5, -48, 5, -41, const Radius.circular(2)),
    fill(tone(const Color(0xff8a6a32))),
  );
  canvas.drawRect(
    const Rect.fromLTRB(-5, -43.5, 5, -42),
    fill(tone(const Color(0xffc4552d))),
  );
  canvas.restore();
}

void _paintEar(
  Canvas canvas,
  Offset base,
  double scale,
  double lean,
  SceneTone tone,
) {
  canvas.save();
  canvas.translate(base.dx, base.dy);
  canvas.rotate(lean);
  canvas.scale(scale);
  canvas.drawPath(
    Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(1, -14, 0, -26),
    stroke(tone(const Color(0xffc9a04a)), .9),
  );
  canvas.drawPath(
    Path()
      ..moveTo(0, -6)
      ..quadraticBezierTo(5, -10, 7, -17),
    stroke(tone(const Color(0xffd7b15a)), .8),
  );
  final grain = tone(const Color(0xffe8bf55));
  final grainDark = tone(const Color(0xffc5952f));
  final awn = stroke(tone(const Color(0xffe0bc6a)), .3);
  for (var i = 0; i < 7; i++) {
    final y = -26.0 - i * 2.3;
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(side * 1.1, y);
      canvas.rotate(side * .45);
      canvas.drawOval(
        const Rect.fromLTWH(-1.1, -2.2, 2.2, 4.2),
        fill(side < 0 ? grainDark : grain),
      );
      canvas.drawLine(const Offset(0, -2), Offset(side * 1.5, -8.5), awn);
      canvas.restore();
    }
  }
  canvas.drawOval(const Rect.fromLTWH(-1, -44, 2, 4), fill(grain));
  canvas.drawLine(const Offset(0, -43), const Offset(0, -51), awn);
  canvas.restore();
}

void _paintCornflower(Canvas canvas, Offset base, SceneTone tone) {
  canvas.drawLine(
    base,
    base.translate(1, -14),
    stroke(tone(const Color(0xff6a8a4a)), .8),
  );
  final head = base.translate(1, -15);
  for (var i = 0; i < 8; i++) {
    final angle = i * math.pi / 4;
    canvas.save();
    canvas.translate(head.dx, head.dy);
    canvas.rotate(angle);
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(-1, -3.2)
        ..lineTo(0, -4)
        ..lineTo(1, -3.2)
        ..close(),
      fill(tone(const Color(0xff3f6fd1))),
    );
    canvas.restore();
  }
  canvas.drawCircle(head, 1, fill(tone(const Color(0xff27428f))));
}
