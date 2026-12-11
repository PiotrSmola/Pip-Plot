// Spring meadow drawn in code: blossoming cherry trees, striped flower
// fields on the hills, a meadow full of tulips, daisies and grape hyacinths,
// butterflies and bees; a violet dusk variant with stars and a crescent moon.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'scene_parts.dart';

const _petals = [
  Color(0xffffffff),
  Color(0xfff7d64a),
  Color(0xfff28db2),
  Color(0xffb69ae0),
  Color(0xffff9a76),
  Color(0xff8fb8f0),
];

void paintSpringScene(Canvas canvas, bool dark, {required bool portrait}) {
  final sun = portrait
      ? const Offset(222, 69)
      : dark
      ? const Offset(84, 32)
      : const Offset(88, 34);
  final tone = SceneTone(
    dark: dark,
    night: const Color(0xff241b3d),
    amount: .5,
  );
  final random = math.Random(21);
  const duskSky = Color(0xff2a2050);
  if (dark) {
    paintSky(
      canvas,
      const [Color(0xff16122e), duskSky, Color(0xff6a4373), Color(0xffb7798e)],
      const [0, .4, .8, 1],
    );
    paintCirrus(canvas, tone, seed: 11);
    paintStars(
      canvas,
      random,
      70,
      const Rect.fromLTWH(0, 0, sceneWidth, 70),
      const Color(0xfffff4f8),
    );
    paintMoon(
      canvas,
      sun,
      portrait ? 10 : 11,
      const Color(0xfffbeedd),
      sky: duskSky,
    );
  } else {
    paintSky(
      canvas,
      const [Color(0xffa9d6f0), Color(0xffd7ecf4), Color(0xfffbe6ec)],
      const [0, .55, 1],
    );
    paintCirrus(canvas, tone, seed: 11);
    paintSun(canvas, sun, portrait ? 10 : 12, const Color(0xfffff1b8));
    paintCloud(
      canvas,
      const Offset(300, 30),
      .7,
      Colors.white,
      const Color(0xffe8e2f0),
    );
    paintCloud(
      canvas,
      const Offset(420, 50),
      .5,
      Colors.white,
      const Color(0xffe8e2f0),
    );
  }
  paintHill(
    canvas,
    const [(0, 96), (110, 84), (230, 98), (340, 82), (480, 94)],
    tone(const Color(0xffc8e2bd)),
    tone(const Color(0xffb3d6a2)),
  );
  canvas.save();
  canvas.clipPath(
    ridge(100, const [(0, 108), (150, 98), (290, 110), (480, 100)]),
  );
  paintHill(
    canvas,
    const [(0, 108), (150, 98), (290, 110), (480, 100)],
    tone(const Color(0xffa6d18a)),
    tone(const Color(0xff92c574)),
  );
  const stripes = [
    Color(0xfff2a2bf),
    Color(0xfff6dd6a),
    Color(0xffc5a5ea),
    Color(0xffff9f86),
    Color(0xfffcfcfc),
  ];
  for (var i = 0; i < 14; i++) {
    final x0 = 250.0 + i * 16;
    final stripe = Path()
      ..moveTo(x0, 96)
      ..lineTo(x0 + 8, 96)
      ..lineTo(x0 + 40 + i * 10, 130)
      ..lineTo(x0 + 22 + i * 10, 130)
      ..close();
    canvas.drawPath(stripe, fill(tone(stripes[i % stripes.length])));
  }
  canvas.restore();
  for (var x = 6.0; x < 240; x += 7 + random.nextDouble() * 10) {
    paintDistantTree(
      canvas,
      Offset(x, 100 + math.sin(x / 30) * 3),
      6 + random.nextDouble() * 5,
      tone(const Color(0xff7fae6c)),
      tone(const Color(0xffeab9cc)),
    );
  }
  paintHill(
    canvas,
    const [(0, 122), (130, 114), (280, 124), (400, 114), (480, 118)],
    tone(const Color(0xff97cb72)),
    tone(const Color(0xff7ab95a)),
  );
  for (final (x, y, s, seed) in const [
    (54.0, 146.0, 1.15, 2),
    (222.0, 121.0, .40, 6),
    (168.0, 124.0, .72, 4),
    (132.0, 134.0, .88, 8),
    (246.0, 138.0, .89, 11),
    (430.0, 142.0, 1.0, 9),
  ]) {
    paintTree(
      canvas,
      Offset(x, y),
      s,
      trunk: tone(const Color(0xff6e4c45)),
      leaf: tone(const Color(0xfff4bfd2)),
      light: tone(const Color(0xfffde4ec)),
      shadow: tone(const Color(0xffd98fae)),
      seed: seed,
      blossoms: [tone(const Color(0xffffffff)), tone(const Color(0xfffaa8c6))],
      blossomCount: 72,
    );
  }
  final path = Path()
    ..moveTo(195, 120)
    ..cubicTo(242, 125, 155, 136, 208, 156)
    ..quadraticBezierTo(239, 169, 215, 200)
    ..lineTo(260, 200)
    ..cubicTo(263, 157, 191, 153, 198, 140)
    ..cubicTo(205, 129, 231, 124, 195, 120);
  canvas.drawPath(path, stroke(tone(const Color(0xff80ae53)), 1.5));
  canvas.drawPath(path, fill(tone(const Color(0xffefd59d))));
  canvas.save();
  canvas.clipPath(path);
  final gravel = math.Random(75);
  for (var i = 0; i < 460; i++) {
    final y = 120 + gravel.nextDouble() * 80;
    final w = (y - 110) * .052;
    canvas.drawOval(
      Rect.fromLTWH(181 + gravel.nextDouble() * 80, y, w, w * .23),
      fill(tone(i.isEven ? const Color(0xffffebbd) : const Color(0xffd5b17a))),
    );
  }
  canvas.restore();
  final petals = Path();
  for (final (baseX, baseY, spread) in const [
    (54.0, 107.0, 40.0),
    (168.0, 102.0, 26.0),
    (222.0, 104.0, 15.0),
    (430.0, 109.0, 38.0),
  ]) {
    for (var i = 0; i < 22; i++) {
      final drift = random.nextDouble();
      final x = baseX + (drift * 1.6 - .35) * spread;
      final y = baseY + drift * 18 + random.nextDouble() * 12;
      petals
        ..moveTo(x, y)
        ..quadraticBezierTo(x + .4, y - 1.5, x + 2.4, y - 1.4)
        ..quadraticBezierTo(x + 1.7, y + .5, x, y)
        ..close();
    }
  }
  canvas.drawPath(petals, fill(tone(const Color(0xfff8c3d2))));
  for (var i = 0; i < 54; i++) {
    final x = random.nextDouble() * sceneWidth;
    final y = 124 + random.nextDouble() * 39;
    final petal = tone(_petals[random.nextInt(_petals.length)]);
    for (var flower = 0; flower < 5; flower++) {
      final head = Offset(
        x + random.nextDouble() * 10,
        y + random.nextDouble() * 3,
      );
      paintTinyFlower(
        canvas,
        head,
        .34 + (y - 124) * .014,
        petal,
        tone(const Color(0xffe6be65)),
      );
    }
  }
  for (var i = 0; i < 220; i++) {
    final depth = math.pow(random.nextDouble(), .8).toDouble();
    final at = Offset(random.nextDouble() * sceneWidth, 124 + depth * 50);
    paintTinyFlower(
      canvas,
      at,
      .5 + depth * 1.1,
      tone(_petals[random.nextInt(_petals.length)]),
      tone(const Color(0xfff6c437)),
    );
  }
  paintGrass(
    canvas,
    random,
    count: 170,
    top: 144,
    bottom: 200,
    colors: [
      tone(const Color(0xff6aaa48)),
      tone(const Color(0xff82bd5b)),
      tone(const Color(0xff5a9a3d)),
    ],
  );
  const tulips = [
    Color(0xffe8506e),
    Color(0xfff6c343),
    Color(0xffd9468f),
    Color(0xffff8c5a),
    Color(0xff9b6bd6),
    Color(0xfff27ea9),
  ];
  for (var i = 0; i < 26; i++) {
    final x = 12.0 + i * 18.5 + random.nextDouble() * 12;
    final y = 186 + random.nextDouble() * 16;
    paintTulip(
      canvas,
      Offset(x, y),
      .7 + random.nextDouble() * .35,
      tulips[i % tulips.length],
      tone,
      lean: (random.nextDouble() - .5) * 6,
    );
  }
  for (var i = 0; i < 19; i++) {
    _paintGrapeHyacinth(
      canvas,
      Offset(
        20 + i * 25 + random.nextDouble() * 14,
        196 + random.nextDouble() * 4,
      ),
      .8 + random.nextDouble() * .3,
      tone,
    );
  }
  for (var i = 0; i < 21; i++) {
    paintDaisy(
      canvas,
      Offset(
        6 + i * 23 + random.nextDouble() * 14,
        178 + random.nextDouble() * 18,
      ),
      2.2 + random.nextDouble() * 1.4,
      tone,
    );
  }
  paintGrass(
    canvas,
    random,
    count: 90,
    top: 192,
    bottom: 204,
    minHeight: 6,
    maxHeight: 12,
    colors: [tone(const Color(0xff5b9a3c)), tone(const Color(0xff4c8a33))],
  );
  if (dark) {
    for (var i = 0; i < 14; i++) {
      paintFirefly(
        canvas,
        Offset(
          random.nextDouble() * sceneWidth,
          120 + random.nextDouble() * 70,
        ),
        .7 + random.nextDouble() * .5,
      );
    }
  } else {
    paintButterfly(
      canvas,
      const Offset(232, 150),
      1.5,
      const Color(0xfff3a3c4),
      const Color(0xff7a3359),
      -.3,
    );
    paintButterfly(
      canvas,
      const Offset(318, 140),
      1.2,
      const Color(0xfff7d64a),
      const Color(0xff8a5a10),
      .4,
    );
    paintButterfly(
      canvas,
      const Offset(140, 158),
      1.1,
      const Color(0xff9ec3f2),
      const Color(0xff2f4f8a),
      .1,
    );
    paintBee(canvas, const Offset(372, 168), 1.4);
    paintBee(canvas, const Offset(98, 178), 1.2);
  }
}

void _paintGrapeHyacinth(
  Canvas canvas,
  Offset base,
  double scale,
  SceneTone tone,
) {
  canvas.save();
  canvas.translate(base.dx, base.dy);
  canvas.scale(scale);
  canvas.drawLine(
    Offset.zero,
    const Offset(0, -12),
    stroke(tone(const Color(0xff4b8a3a)), 1),
  );
  for (var row = 0; row < 6; row++) {
    final y = -12.0 - row * 1.8;
    final width = 3.2 - row * .4;
    for (final x in [-width / 2, width / 2]) {
      canvas.drawCircle(
        Offset(x, y),
        1.1,
        fill(
          tone(row.isEven ? const Color(0xff4b4fb8) : const Color(0xff5f66cf)),
        ),
      );
    }
    canvas.drawCircle(
      Offset(0, y - .9),
      1,
      fill(tone(const Color(0xff6f78dc))),
    );
  }
  canvas.restore();
}
