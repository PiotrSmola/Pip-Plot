// Summer pasture drawn in code: rolling green hills, a red barn, oaks, a
// wooden fence and grazing cows, sheep and pigs; a moonlit night variant.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'scene_parts.dart';

void paintSummerScene(Canvas canvas, bool dark, {required bool portrait}) {
  final sun = portrait
      ? const Offset(221, 71)
      : dark
      ? const Offset(392, 36)
      : const Offset(398, 34);
  final tone = SceneTone(
    dark: dark,
    night: const Color(0xff0f1c33),
    amount: .52,
  );
  final random = math.Random(7);
  if (dark) {
    paintSky(
      canvas,
      const [Color(0xff0b1630), Color(0xff1d3256), Color(0xff3c5a78)],
      const [0, .5, 1],
    );
    paintCirrus(canvas, tone, seed: 27);
    paintStars(
      canvas,
      random,
      90,
      const Rect.fromLTWH(0, 0, sceneWidth, 90),
      const Color(0xfff4f1dc),
    );
    paintMoon(canvas, sun, portrait ? 10 : 13, const Color(0xfff6efcf));
  } else {
    paintSky(
      canvas,
      const [Color(0xff7cc0e6), Color(0xffb6dff0), Color(0xffe9f6f2)],
      const [0, .55, 1],
    );
    paintCirrus(canvas, tone, seed: 27);
    paintSun(canvas, sun, portrait ? 10 : 13, const Color(0xfffff0a6));
  }
  final cloud = dark ? const Color(0xff2c4265) : const Color(0xffffffff);
  final cloudShade = dark ? const Color(0xff233759) : const Color(0xffd9ecf4);
  paintCloud(canvas, const Offset(70, 34), .9, cloud, cloudShade);
  paintCloud(canvas, const Offset(250, 22), .65, cloud, cloudShade);
  paintCloud(canvas, const Offset(330, 58), .5, cloud, cloudShade);
  if (!dark) {
    if (portrait) {
      paintBird(canvas, const Offset(284, 55), 3, const Color(0xff48594f));
      paintBird(canvas, const Offset(297, 60), 2.3, const Color(0xff48594f));
      paintBird(canvas, const Offset(285, 68), 2, const Color(0xff48594f));
    }
    paintBird(canvas, const Offset(180, 40), 3, const Color(0xff4b5a63));
    paintBird(canvas, const Offset(192, 34), 2.4, const Color(0xff4b5a63));
    paintBird(canvas, const Offset(202, 42), 2, const Color(0xff4b5a63));
  }
  paintHill(
    canvas,
    const [(0, 92), (90, 80), (190, 94), (300, 76), (400, 88), (480, 78)],
    tone(const Color(0xffa9cfa6)),
    tone(const Color(0xff97c08e)),
  );
  for (var x = 8.0; x < sceneWidth; x += 6 + random.nextDouble() * 11) {
    final ridgeY = 88 + math.sin(x / 40) * 6;
    paintDistantTree(
      canvas,
      Offset(x, ridgeY + 6),
      7 + random.nextDouble() * 6,
      tone(const Color(0xff6f9f62)),
      tone(const Color(0xff8dbb7b)),
    );
  }
  paintHill(
    canvas,
    const [(0, 104), (120, 96), (260, 108), (360, 98), (480, 104)],
    tone(const Color(0xff9ccb72)),
    tone(const Color(0xff86ba5e)),
  );
  final swaths = Path();
  for (var i = 0; i < 13; i++) {
    final x = i * 42.0 - 20;
    final y = 110 + math.sin(i * 1.7) * 2;
    for (var row = 0; row < 3; row++) {
      final base = y + row * 1.4;
      swaths
        ..moveTo(x, base)
        ..cubicTo(x + 9, base + 1, x + 17, base - 4, x + 39, base - 3)
        ..quadraticBezierTo(x + 19, base - 4.5, x + 9, base)
        ..close();
    }
  }
  canvas.drawPath(swaths, fill(tone(const Color(0xff83af60))));
  _paintBarn(canvas, const Offset(96, 103), tone, dark);
  canvas.save();
  canvas.translate(228, 108);
  canvas.scale(.59);
  _paintBarn(canvas, Offset.zero, tone, dark);
  canvas.restore();
  for (final (x, y, s) in [
    (203.0, 110.0, .38),
    (258.0, 109.0, .24),
    (265.0, 109.0, .36),
  ]) {
    paintTree(
      canvas,
      Offset(x, y),
      s,
      trunk: tone(const Color(0xff754b34)),
      leaf: tone(const Color(0xff659853)),
      light: tone(const Color(0xffa4c665)),
      shadow: tone(const Color(0xff436a3b)),
      seed: x.toInt(),
    );
  }
  paintTree(
    canvas,
    const Offset(312, 108),
    .62,
    trunk: tone(const Color(0xff6b4a33)),
    leaf: tone(const Color(0xff5e9a48)),
    light: tone(const Color(0xff84bb5f)),
    shadow: tone(const Color(0xff43773a)),
    seed: 3,
  );
  paintHill(
    canvas,
    const [(0, 118), (140, 112), (300, 120), (480, 112)],
    tone(const Color(0xff8cc160)),
    tone(const Color(0xff69a645)),
  );
  for (var i = 0; i < 60; i++) {
    final x = random.nextDouble() * sceneWidth;
    final y = 120 + random.nextDouble() * 20;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x, y), width: 5, height: 1.4),
      fill(tone(const Color(0xff79b351))),
    );
  }
  _paintClover(canvas, random, tone);
  paintFence(
    canvas,
    fromX: 0,
    toX: sceneWidth,
    y: 134,
    scale: .8,
    wood: tone(const Color(0xffb88b5a)),
    shade: tone(const Color(0xff8a6440)),
  );
  paintTree(
    canvas,
    const Offset(36, 140),
    1.15,
    trunk: tone(const Color(0xff6b4a33)),
    leaf: tone(const Color(0xff4f8f3e)),
    light: tone(const Color(0xff74ad52)),
    shadow: tone(const Color(0xff37682d)),
    seed: 11,
  );
  paintTree(
    canvas,
    const Offset(452, 136),
    .95,
    trunk: tone(const Color(0xff6b4a33)),
    leaf: tone(const Color(0xff578f3f)),
    light: tone(const Color(0xff7bb156)),
    shadow: tone(const Color(0xff3c6c30)),
    seed: 5,
  );
  paintSheep(canvas, const Offset(268, 146), .62, tone, grazing: true);
  paintSheep(canvas, const Offset(296, 143), .55, tone, flip: true);
  paintCow(canvas, const Offset(200, 151), .62, tone, grazing: true);
  canvas.drawOval(
    const Rect.fromLTWH(70, 172, 70, 12),
    fill(tone(const Color(0xff8a6a48))),
  );
  canvas.drawOval(
    const Rect.fromLTWH(80, 174, 44, 6),
    fill(tone(const Color(0xff9d7b55))),
  );
  paintGrass(
    canvas,
    random,
    count: 160,
    top: 140,
    bottom: 200,
    colors: [
      tone(const Color(0xff5b9a3c)),
      tone(const Color(0xff73b04a)),
      tone(const Color(0xff4c8833)),
    ],
  );
  paintCow(canvas, const Offset(372, 178), 1.02, tone, flip: true);
  paintCow(
    canvas,
    const Offset(250, 176),
    .9,
    tone,
    coat: const Color(0xffa86a3c),
    patch: const Color(0xfff4efe4),
    grazing: true,
  );
  paintSheep(canvas, const Offset(162, 182), .95, tone, flip: true);
  paintSheep(canvas, const Offset(196, 189), .8, tone, grazing: true);
  paintPig(canvas, const Offset(96, 181), .9, tone);
  paintPig(canvas, const Offset(128, 190), .78, tone, flip: true);
  paintGrass(
    canvas,
    random,
    count: 120,
    top: 186,
    bottom: 204,
    minHeight: 6,
    maxHeight: 14,
    colors: [
      tone(const Color(0xff4f8f35)),
      tone(const Color(0xff66a442)),
      tone(const Color(0xff3f7a2b)),
    ],
  );
  for (var i = 0; i < 26; i++) {
    final at = Offset(
      random.nextDouble() * sceneWidth,
      150 + random.nextDouble() * 48,
    );
    final size = .9 + (at.dy - 150) / 48 * 1.2;
    final petal = i % 3 == 0
        ? const Color(0xffffffff)
        : i % 3 == 1
        ? const Color(0xfff6d33c)
        : const Color(0xffe58fb5);
    paintTinyFlower(
      canvas,
      at,
      size,
      tone(petal),
      tone(const Color(0xfff2b51c)),
    );
  }
  _paintMeadowGrasses(canvas, random, tone);
  if (dark) {
    for (var i = 0; i < 16; i++) {
      paintFirefly(
        canvas,
        Offset(
          random.nextDouble() * sceneWidth,
          110 + random.nextDouble() * 80,
        ),
        .8 + random.nextDouble() * .6,
      );
    }
  } else {
    paintButterfly(
      canvas,
      const Offset(318, 162),
      1.2,
      const Color(0xfff4a640),
      const Color(0xff7a3d12),
      .3,
    );
  }
}

void _paintMeadowGrasses(Canvas canvas, math.Random random, SceneTone tone) {
  final stems = Path();
  final husks = Path();
  final glints = Path();
  for (var patch = 0; patch < 44; patch++) {
    final x = patch * 11.0 + random.nextDouble() * 5;
    final y = 176 + random.nextDouble() * 25;
    final size = .55 + (y - 176) / 30;
    for (var stem = 0; stem < 3; stem++) {
      final base = x + random.nextDouble() * 4;
      final height = (5 + random.nextDouble() * 9) * size;
      final lean = (random.nextDouble() - .3) * height * .7;
      stems
        ..moveTo(base, y)
        ..quadraticBezierTo(
          base + lean * .18,
          y - height * .7,
          base + lean,
          y - height,
        );
      for (var grain = 0; grain < 7; grain++) {
        final t = grain / 7;
        final nodeX = base + lean * (.55 + t * .45);
        final nodeY = y - height + (1 - t) * 4.1 * size;
        final tipX = nodeX + (grain.isEven ? 1 : -1) * (1.7 - t) * size;
        final tipY = nodeY - size * 2;
        husks
          ..moveTo(nodeX, nodeY)
          ..quadraticBezierTo(tipX, nodeY - size * .2, tipX, tipY)
          ..quadraticBezierTo(nodeX, tipY + size * .3, nodeX, nodeY)
          ..close();
        glints
          ..moveTo(tipX, tipY)
          ..lineTo(tipX + (tipX - nodeX) * .5, tipY - size);
      }
    }
  }
  canvas.drawPath(stems, stroke(tone(const Color(0xff639044)), .38));
  canvas.drawPath(husks, fill(tone(const Color(0xffb3af61))));
  canvas.drawPath(glints, stroke(tone(const Color(0xffdbcd86)), .19));
}

void _paintClover(Canvas canvas, math.Random random, SceneTone tone) {
  final leaflets = Path();
  final veins = Path();
  final heads = Path();
  final florets = Path();
  for (var patch = 0; patch < 65; patch++) {
    final x = random.nextDouble() * sceneWidth;
    final y = 129 + random.nextDouble() * 66;
    final size = .5 + (y - 129) / 66;
    for (var sprig = 0; sprig < 5; sprig++) {
      final at = Offset(
        x + random.nextDouble() * 12,
        y + random.nextDouble() * 5,
      );
      for (var leaf = 0; leaf < 3; leaf++) {
        final angle = leaf * math.pi * 2 / 3 + patch;
        final tip = Offset(math.cos(angle), math.sin(angle)) * size;
        final side = Offset(-tip.dy, tip.dx) * .7;
        final end = at + tip * 1.9;
        final left = at + tip + side * 1.7;
        final right = at + tip - side * 1.7;
        leaflets
          ..moveTo(at.dx, at.dy)
          ..quadraticBezierTo(left.dx, left.dy, end.dx, end.dy)
          ..quadraticBezierTo(right.dx, right.dy, at.dx, at.dy)
          ..close();
        veins
          ..moveTo(at.dx, at.dy)
          ..lineTo(end.dx, end.dy);
      }
      if (sprig == 0) {
        final head = at.translate(size, -size * 2.7);
        veins
          ..moveTo(at.dx, at.dy)
          ..lineTo(head.dx, head.dy);
        heads.addOval(Rect.fromCircle(center: head, radius: size));
        florets.addOval(
          Rect.fromCircle(
            center: head.translate(-size * .3, -size * .4),
            radius: size * .5,
          ),
        );
      }
    }
  }
  canvas.drawPath(leaflets, fill(tone(const Color(0xff63924c))));
  canvas.drawPath(veins, stroke(tone(const Color(0xffa6c778)), .23));
  canvas.drawPath(heads, fill(tone(const Color(0xffd697a6))));
  canvas.drawPath(florets, fill(tone(const Color(0xfff5e5d7))));
}

void _paintBarn(Canvas canvas, Offset base, SceneTone tone, bool dark) {
  canvas.save();
  canvas.translate(base.dx, base.dy);
  final wall = tone(const Color(0xffb5452f));
  final wallShade = tone(const Color(0xff8f3424));
  final roof = tone(const Color(0xff5e3a30));
  final trim = tone(const Color(0xfff3ece0));
  canvas.drawRect(const Rect.fromLTRB(-30, -18, 10, 0), fill(wall));
  canvas.drawPath(
    Path()
      ..moveTo(-33, -17)
      ..lineTo(-10, -32)
      ..lineTo(13, -17)
      ..close(),
    fill(roof),
  );
  canvas.drawPath(
    Path()
      ..moveTo(-26, -18)
      ..lineTo(-10, -28)
      ..lineTo(6, -18)
      ..close(),
    fill(wall),
  );
  for (var x = -28.0; x < 10; x += 3) {
    canvas.drawLine(Offset(x, -17), Offset(x, 0), stroke(wallShade, .4));
  }
  canvas.drawRect(const Rect.fromLTRB(-17, -12, -3, 0), fill(wallShade));
  final cross = stroke(trim, .9);
  canvas.drawRect(const Rect.fromLTRB(-17, -12, -3, 0), cross);
  canvas.drawLine(const Offset(-17, -12), const Offset(-3, 0), cross);
  canvas.drawLine(const Offset(-3, -12), const Offset(-17, 0), cross);
  final window = dark ? const Color(0xffffd47a) : tone(const Color(0xfff3ece0));
  if (dark) paintGlow(canvas, const Offset(-10, -21), 9, window);
  canvas.drawRect(const Rect.fromLTRB(-12.5, -23.5, -7.5, -19), fill(window));
  canvas.drawRect(const Rect.fromLTRB(10, -14, 26, 0), fill(wallShade));
  canvas.drawPath(
    Path()
      ..moveTo(10, -14)
      ..lineTo(13, -17)
      ..lineTo(28, -14)
      ..lineTo(26, -14)
      ..close(),
    fill(roof),
  );
  canvas.drawRRect(
    RRect.fromLTRBR(28, -30, 37, 0, const Radius.circular(4)),
    fill(tone(const Color(0xffc9c3b6))),
  );
  canvas.drawOval(
    const Rect.fromLTRB(28, -33, 37, -27),
    fill(tone(const Color(0xff8f8a80))),
  );
  for (var y = -26.0; y < 0; y += 4) {
    canvas.drawLine(
      Offset(28.5, y),
      Offset(36.5, y),
      stroke(tone(const Color(0xffa9a397)), .4),
    );
  }
  canvas.restore();
}
