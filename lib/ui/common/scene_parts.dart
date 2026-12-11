// Shared vector pieces for the seasonal scenes drawn in code: night tinting,
// sky, sun, moon, stars, clouds, hills, trees, fences, grass, flowers, birds,
// butterflies and the farm animals (cow, sheep, pig).
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

const sceneWidth = 480.0;
const sceneHeight = 200.0;

class SceneTone {
  const SceneTone({required this.dark, required this.night, this.amount = .5});

  final bool dark;
  final Color night;
  final double amount;

  Color call(Color day) => dark ? Color.lerp(day, night, amount)! : day;

  Color soft(Color day) => dark ? Color.lerp(day, night, amount * .7)! : day;
}

Paint fill(Color color) => Paint()..color = color;

Paint stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void paintSky(Canvas canvas, List<Color> colors, List<double> stops) {
  const rect = Rect.fromLTWH(0, 0, sceneWidth, sceneHeight);
  canvas.drawRect(
    Rect.fromLTRB(0, -sceneHeight, sceneWidth, sceneHeight),
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
        stops: stops,
      ).createShader(rect),
  );
}

void paintCirrus(Canvas canvas, SceneTone tone, {required int seed}) {
  final random = math.Random(seed);
  final wisps = Path();
  final edges = Path();
  for (var bank = 0; bank < 9; bank++) {
    final x = bank * 58.0 - 20 + random.nextDouble() * 18;
    final y = 21 + random.nextDouble() * 48;
    final rise = 2 + random.nextDouble() * 6;
    for (var i = 0; i < 7; i++) {
      final left = x + random.nextDouble() * 21;
      final base = y + random.nextDouble() * 6;
      final length = 12 + random.nextDouble() * 30;
      final crest = base - rise;
      wisps
        ..moveTo(left, base)
        ..quadraticBezierTo(left + length * .35, base, left + length, crest)
        ..quadraticBezierTo(left + length * .45, base + 2, left, base)
        ..close();
      edges
        ..moveTo(left + length * .55, base - rise * .28)
        ..lineTo(left + length, crest);
    }
  }
  final pearl = tone.soft(const Color(0xfffff5e5));
  canvas.drawPath(wisps, fill(pearl.withValues(alpha: tone.dark ? .16 : .55)));
  canvas.drawPath(
    edges,
    stroke(pearl.withValues(alpha: tone.dark ? .12 : .4), .24),
  );
}

void paintGlow(Canvas canvas, Offset center, double radius, Color color) {
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
          .createShader(Rect.fromCircle(center: center, radius: radius)),
  );
}

void paintSun(Canvas canvas, Offset center, double radius, Color color) {
  paintGlow(canvas, center, radius * 3.2, color.withValues(alpha: .45));
  paintGlow(canvas, center, radius * 1.8, color.withValues(alpha: .6));
  canvas.drawCircle(center, radius, fill(color));
  canvas.drawCircle(
    center.translate(-radius * .25, -radius * .25),
    radius * .55,
    fill(Colors.white.withValues(alpha: .25)),
  );
}

void paintMoon(
  Canvas canvas,
  Offset center,
  double radius,
  Color color, {
  Color? sky,
}) {
  paintGlow(canvas, center, radius * 3, color.withValues(alpha: .28));
  canvas.drawCircle(center, radius, fill(color));
  final crater = fill(Color.lerp(color, Colors.black, .12)!);
  canvas.drawCircle(
    center.translate(-radius * .3, -radius * .2),
    radius * .2,
    crater,
  );
  canvas.drawCircle(
    center.translate(radius * .25, radius * .3),
    radius * .14,
    crater,
  );
  canvas.drawCircle(
    center.translate(radius * .35, -radius * .35),
    radius * .09,
    crater,
  );
  if (sky != null) {
    canvas.drawCircle(
      center.translate(radius * .55, -radius * .25),
      radius * .95,
      fill(sky),
    );
  }
}

void paintStars(
  Canvas canvas,
  math.Random random,
  int count,
  Rect area,
  Color color,
) {
  for (var i = 0; i < count; i++) {
    final at = Offset(
      area.left + random.nextDouble() * area.width,
      area.top + math.pow(random.nextDouble(), 1.6) * area.height,
    );
    final size = .35 + random.nextDouble() * .75;
    final alpha = .45 + random.nextDouble() * .55;
    if (size > .95) {
      final sparkle = stroke(color.withValues(alpha: alpha), .35);
      canvas.drawLine(
        at.translate(-size * 2.4, 0),
        at.translate(size * 2.4, 0),
        sparkle,
      );
      canvas.drawLine(
        at.translate(0, -size * 2.4),
        at.translate(0, size * 2.4),
        sparkle,
      );
    }
    canvas.drawCircle(at, size, fill(color.withValues(alpha: alpha)));
  }
}

void paintCloud(
  Canvas canvas,
  Offset at,
  double scale,
  Color color,
  Color shade,
) {
  canvas.save();
  canvas.translate(at.dx, at.dy);
  canvas.scale(scale);
  const puffs = [
    (-18.0, 0.0, 9.0),
    (-8.0, -6.0, 11.0),
    (5.0, -9.0, 13.0),
    (18.0, -3.0, 10.0),
    (27.0, 2.0, 7.0),
    (0.0, 2.0, 10.0),
  ];
  for (final (x, y, r) in puffs) {
    canvas.drawCircle(Offset(x + 1.5, y + 2.5), r, fill(shade));
  }
  for (final (x, y, r) in puffs) {
    canvas.drawCircle(Offset(x, y), r, fill(color));
  }
  canvas.restore();
}

Path ridge(double baseY, List<(double, double)> points) {
  final path = Path()..moveTo(0, sceneHeight);
  path.lineTo(0, points.first.$2);
  for (var i = 0; i < points.length - 1; i++) {
    final (x0, y0) = points[i];
    final (x1, y1) = points[i + 1];
    final mx = (x0 + x1) / 2;
    path.cubicTo(mx, y0, mx, y1, x1, y1);
  }
  path
    ..lineTo(sceneWidth, baseY)
    ..lineTo(sceneWidth, sceneHeight)
    ..close();
  return path;
}

void paintHill(
  Canvas canvas,
  List<(double, double)> points,
  Color top,
  Color bottom,
) {
  final path = ridge(points.last.$2, points);
  final bounds = path.getBounds();
  canvas.drawPath(
    path,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top, bottom],
      ).createShader(bounds),
  );
  canvas.save();
  canvas.clipPath(path);
  final random = math.Random(bounds.top.round());
  final shade = Path();
  final glints = Path();
  for (var i = 0; i < 620; i++) {
    final x = random.nextDouble() * sceneWidth;
    final y = bounds.top + random.nextDouble() * bounds.height;
    final depth = (y - bounds.top) / bounds.height;
    final length = (2 + random.nextDouble() * 9) * (.6 + depth);
    final marks = i.isEven ? shade : glints;
    marks
      ..moveTo(x, y)
      ..quadraticBezierTo(x + length * .4, y - .6, x + length, y - .4)
      ..quadraticBezierTo(x + length * .45, y + depth + .25, x, y)
      ..close();
  }
  canvas.drawPath(
    shade,
    fill(Color.lerp(bottom, Colors.black, .14)!.withValues(alpha: .44)),
  );
  canvas.drawPath(
    glints,
    fill(Color.lerp(top, Colors.white, .45)!.withValues(alpha: .42)),
  );
  canvas.restore();
}

void paintTree(
  Canvas canvas,
  Offset base,
  double scale, {
  required Color trunk,
  required Color leaf,
  required Color light,
  required Color shadow,
  required int seed,
  List<Color> blossoms = const [],
  int blossomCount = 0,
}) {
  final random = math.Random(seed);
  canvas.save();
  canvas.translate(base.dx, base.dy);
  canvas.scale(scale);
  canvas.drawOval(
    const Rect.fromLTRB(-22, -2.5, 22, 2.5),
    fill(shadow.withValues(alpha: .35)),
  );
  final trunkPath = Path()
    ..moveTo(-3.6, 0)
    ..quadraticBezierTo(-2.4, -14, -2.2, -26)
    ..quadraticBezierTo(-9, -32, -13, -38)
    ..lineTo(-11, -39.5)
    ..quadraticBezierTo(-6, -34, -1.2, -31)
    ..lineTo(0.8, -42)
    ..lineTo(2.8, -42)
    ..lineTo(2.6, -31)
    ..quadraticBezierTo(7, -35, 11.5, -40)
    ..lineTo(13, -38.5)
    ..quadraticBezierTo(8, -31, 2.6, -25)
    ..quadraticBezierTo(2.6, -12, 4, 0)
    ..close();
  canvas.drawPath(trunkPath, fill(trunk));
  canvas.drawPath(
    Path()
      ..moveTo(1, -2)
      ..quadraticBezierTo(1.4, -14, 1.6, -24),
    stroke(Color.lerp(trunk, Colors.black, .25)!, .9),
  );
  const canopy = [
    (-14.0, -40.0, 11.0),
    (-4.0, -50.0, 13.0),
    (9.0, -47.0, 12.5),
    (16.0, -37.0, 9.5),
    (0.0, -37.0, 12.0),
    (-17.0, -31.0, 8.0),
    (8.0, -59.0, 9.0),
    (-8.0, -61.0, 8.5),
  ];
  final bark = Path()
    ..moveTo(-2, -.8)
    ..quadraticBezierTo(-.8, -13, -1.2, -25)
    ..moveTo(-1, -18)
    ..quadraticBezierTo(-6, -23, -10, -24)
    ..moveTo(1, -13)
    ..quadraticBezierTo(10, -22, 14, -30);
  canvas.drawPath(bark, stroke(trunk, 1.3));
  canvas.drawPath(bark, stroke(Color.lerp(trunk, light, .36)!, .55));
  for (final (x, y, r) in canopy) {
    canvas.drawCircle(Offset(x + 1.2, y + 2.2), r, fill(shadow));
  }
  final specks = [Path(), Path(), Path()];
  for (final (x, y, r) in canopy) {
    final bounds = Rect.fromCircle(center: Offset(x, y), radius: r);
    final wash = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [light, leaf, shadow],
        stops: const [0, .5, 1],
      ).createShader(bounds);
    final crown = Path()..addOval(bounds.deflate(.9));
    for (var i = 0; i < 19; i++) {
      final a = 2 * math.pi * i / 19;
      final center = Offset(
        x + math.cos(a) * r * .85,
        y + math.sin(a) * r * .85,
      );
      crown.addOval(
        Rect.fromCircle(center: center, radius: 1 + random.nextDouble() * 2.5),
      );
    }
    canvas.drawPath(crown, wash);
    for (var i = 0; i < 72; i++) {
      final angle = random.nextDouble() * math.pi * 2;
      final distance = math.sqrt(random.nextDouble()) * r * 1.12;
      final dx = math.cos(angle) * distance;
      final dy = math.sin(angle) * distance;
      final side = (dx + dy) / r + random.nextDouble() * 2 - 1;
      final mark = specks[side < -.44 ? 0 : (side > .47 ? 2 : 1)];
      final len = .85 + random.nextDouble() * 2.7;
      final left = x + dx - len * .5;
      final top = y + dy;
      mark
        ..moveTo(left, top)
        ..relativeQuadraticBezierTo(.3 * len, -.7 * len, len, -.3 * len)
        ..relativeQuadraticBezierTo(-.3 * len, .6 * len, -len, .3 * len)
        ..close();
    }
  }
  for (final (index, color) in [
    Color.lerp(light, Colors.white, .24)!,
    leaf,
    shadow,
  ].indexed) {
    canvas.drawPath(specks[index], fill(color.withValues(alpha: .78)));
  }
  for (var i = 0; i < blossomCount && blossoms.isNotEmpty; i++) {
    final (x, y, r) = canopy[random.nextInt(canopy.length)];
    final angle = random.nextDouble() * math.pi * 2;
    final distance = math.sqrt(random.nextDouble()) * r;
    paintTinyFlower(
      canvas,
      Offset(x + math.cos(angle) * distance, y + math.sin(angle) * distance),
      .8 + random.nextDouble() * .6,
      blossoms[random.nextInt(blossoms.length)],
      Colors.white.withValues(alpha: .85),
    );
  }
  canvas.restore();
}

void paintDistantTree(
  Canvas canvas,
  Offset base,
  double height,
  Color color,
  Color light,
) {
  canvas.save();
  canvas.translate(base.dx, base.dy);
  canvas.scale(height / 12);
  canvas.drawPath(
    Path()
      ..moveTo(0, 0)
      ..lineTo(.3, -7)
      ..lineTo(-2, -8),
    stroke(color, .75),
  );
  for (final (x, y, r) in const [
    (0.0, -9.6, 2.4),
    (-1.6, -7.2, 2.3),
    (1.6, -7.5, 2.4),
    (.1, -5.7, 2.8),
  ]) {
    canvas.drawCircle(Offset(x, y), r, fill(color));
    canvas.drawCircle(
      Offset(x - .42, y - .72),
      r * .73,
      fill(light.withValues(alpha: .83)),
    );
    canvas.drawOval(Rect.fromLTWH(x - 2, y - 1.6, 1.4, .84), fill(light));
  }
  canvas.restore();
}

void paintFence(
  Canvas canvas, {
  required double fromX,
  required double toX,
  required double y,
  required double scale,
  required Color wood,
  required Color shade,
}) {
  final postHeight = 15 * scale;
  final spacing = 22 * scale;
  final rail = 2.2 * scale;
  for (final railY in [y - postHeight * .78, y - postHeight * .38]) {
    canvas.drawRect(Rect.fromLTRB(fromX, railY, toX, railY + rail), fill(wood));
    canvas.drawRect(
      Rect.fromLTRB(fromX, railY + rail * .65, toX, railY + rail),
      fill(shade),
    );
  }
  for (var x = fromX; x <= toX; x += spacing) {
    final post = Path()
      ..moveTo(x - 1.6 * scale, y)
      ..lineTo(x - 1.6 * scale, y - postHeight)
      ..lineTo(x, y - postHeight - 2 * scale)
      ..lineTo(x + 1.6 * scale, y - postHeight)
      ..lineTo(x + 1.6 * scale, y)
      ..close();
    canvas.drawPath(post, fill(wood));
    canvas.drawRect(
      Rect.fromLTRB(x + .5 * scale, y - postHeight, x + 1.6 * scale, y),
      fill(shade),
    );
  }
}

void paintGrass(
  Canvas canvas,
  math.Random random, {
  required int count,
  required double top,
  required double bottom,
  required List<Color> colors,
  double minHeight = 3,
  double maxHeight = 9,
}) {
  final blades = List.generate(colors.length, (_) => Path());
  final veins = Path();
  for (var i = 0; i < count; i++) {
    final depth = random.nextDouble();
    final y = top + depth * (bottom - top);
    final x = random.nextDouble() * sceneWidth;
    final height =
        (minHeight + random.nextDouble() * (maxHeight - minHeight)) *
        (.5 + depth * .7);
    final wind = math.sin(x / 32 + y / 16) * height * .32;
    final color = random.nextInt(colors.length);
    for (var blade = -1; blade <= 1; blade++) {
      final base = x + blade * (.5 + depth);
      final h = height * (.55 + random.nextDouble() * .52);
      final tip = base + wind + blade * h * .38;
      final width = .28 + depth * .48;
      blades[(color + blade.abs()) % colors.length]
        ..moveTo(base - width, y)
        ..quadraticBezierTo(base - width, y - h * .53, tip, y - h)
        ..quadraticBezierTo(base + width * .7, y - h * .45, base + width, y)
        ..close();
      if (blade == 0) {
        veins
          ..moveTo(base, y)
          ..quadraticBezierTo(base, y - h * .42, tip, y - h);
      }
    }
  }
  for (var i = 0; i < colors.length; i++) {
    canvas.drawPath(blades[i], fill(colors[i]));
  }
  canvas.drawPath(
    veins,
    stroke(Color.lerp(colors.first, Colors.white, .28)!, .17),
  );
}

void paintTinyFlower(
  Canvas canvas,
  Offset at,
  double size,
  Color petal,
  Color center,
) {
  for (var i = 0; i < 5; i++) {
    final angle = i * math.pi * 2 / 5;
    canvas.drawCircle(
      at.translate(math.cos(angle) * size, math.sin(angle) * size),
      size * .75,
      fill(petal),
    );
  }
  canvas.drawCircle(at, size * .5, fill(center));
}

void paintDaisy(
  Canvas canvas,
  Offset at,
  double size,
  SceneTone tone, {
  Color petal = const Color(0xffffffff),
  Color center = const Color(0xfff2b51c),
  double stemHeight = 14,
}) {
  canvas.drawPath(
    Path()
      ..moveTo(at.dx, at.dy + stemHeight)
      ..quadraticBezierTo(at.dx - 2, at.dy + stemHeight * .5, at.dx, at.dy),
    stroke(tone(const Color(0xff4f8a3a)), .9),
  );
  for (var i = 0; i < 12; i++) {
    final angle = i * math.pi * 2 / 12;
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(angle);
    canvas.drawOval(
      Rect.fromLTWH(size * .3, -size * .22, size, size * .44),
      fill(tone(petal)),
    );
    canvas.restore();
  }
  canvas.drawCircle(at, size * .42, fill(tone(center)));
  canvas.drawCircle(
    at.translate(-size * .12, -size * .12),
    size * .18,
    fill(tone(const Color(0xffffe08a))),
  );
}

void paintTulip(
  Canvas canvas,
  Offset base,
  double scale,
  Color petal,
  SceneTone tone, {
  double lean = 0,
}) {
  canvas.save();
  canvas.translate(base.dx, base.dy);
  canvas.scale(scale);
  final stem = tone(const Color(0xff3f7f36));
  canvas.drawPath(
    Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(lean * .4, -12, lean, -24),
    stroke(stem, 1.4),
  );
  canvas.drawPath(
    Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(-7, -6, -6, -16)
      ..quadraticBezierTo(-2, -8, 0.6, -2)
      ..close(),
    fill(tone(const Color(0xff5c9a45))),
  );
  canvas.drawPath(
    Path()
      ..moveTo(0.4, 0)
      ..quadraticBezierTo(7, -4, 7.5, -12)
      ..quadraticBezierTo(2.5, -7, 0.4, -3)
      ..close(),
    fill(tone(const Color(0xff4c8a3c))),
  );
  canvas.translate(lean, -24);
  final dark = Color.lerp(petal, Colors.black, .22)!;
  final light = Color.lerp(petal, Colors.white, .3)!;
  canvas.drawPath(
    Path()
      ..moveTo(-5, -1)
      ..quadraticBezierTo(-6, -8, -4.5, -11)
      ..lineTo(-2, -7)
      ..lineTo(0, -12)
      ..lineTo(2, -7)
      ..lineTo(4.5, -11)
      ..quadraticBezierTo(6, -8, 5, -1)
      ..quadraticBezierTo(0, 2.5, -5, -1)
      ..close(),
    fill(tone(petal)),
  );
  canvas.drawPath(
    Path()
      ..moveTo(-1.8, 0.8)
      ..quadraticBezierTo(-3, -6, 0, -12)
      ..quadraticBezierTo(3, -6, 1.8, 0.8)
      ..close(),
    fill(tone(dark)),
  );
  canvas.drawPath(
    Path()
      ..moveTo(-4, -2)
      ..quadraticBezierTo(-4.6, -6, -3.6, -8.5),
    stroke(tone(light), .9),
  );
  canvas.restore();
}

void paintBird(Canvas canvas, Offset at, double size, Color color) {
  canvas.drawPath(
    Path()
      ..moveTo(at.dx - size, at.dy - size * .2)
      ..quadraticBezierTo(at.dx - size * .5, at.dy - size * .65, at.dx, at.dy)
      ..quadraticBezierTo(
        at.dx + size * .5,
        at.dy - size * .65,
        at.dx + size,
        at.dy - size * .2,
      ),
    stroke(color, size * .22),
  );
}

void paintButterfly(
  Canvas canvas,
  Offset at,
  double size,
  Color wing,
  Color spot,
  double angle,
) {
  canvas.save();
  canvas.translate(at.dx, at.dy);
  canvas.rotate(angle);
  canvas.scale(size);
  for (final side in [-1.0, 1.0]) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(side * 2.4, -1.6),
        width: 4.4,
        height: 4.2,
      ),
      fill(wing),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(side * 1.9, 1.6), width: 3.2, height: 3),
      fill(Color.lerp(wing, Colors.black, .12)!),
    );
    canvas.drawCircle(Offset(side * 2.6, -1.9), .7, fill(spot));
  }
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(-.45, -3, .9, 6),
      const Radius.circular(.45),
    ),
    fill(const Color(0xff3a2a2a)),
  );
  final antenna = stroke(const Color(0xff3a2a2a), .25);
  canvas.drawLine(const Offset(0, -3), const Offset(-1.2, -4.6), antenna);
  canvas.drawLine(const Offset(0, -3), const Offset(1.2, -4.6), antenna);
  canvas.restore();
}

void paintBee(Canvas canvas, Offset at, double size) {
  canvas.save();
  canvas.translate(at.dx, at.dy);
  canvas.scale(size);
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(-.6, -2.2), width: 2.6, height: 3),
    fill(Colors.white.withValues(alpha: .75)),
  );
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(.8, -2.3), width: 2.4, height: 2.8),
    fill(Colors.white.withValues(alpha: .65)),
  );
  canvas.drawOval(
    Rect.fromCenter(center: Offset.zero, width: 4.6, height: 3),
    fill(const Color(0xfff4c430)),
  );
  final band = fill(const Color(0xff2f2620));
  canvas.drawRect(const Rect.fromLTWH(-.6, -1.4, .7, 2.8), band);
  canvas.drawRect(const Rect.fromLTWH(.8, -1.3, .6, 2.6), band);
  canvas.drawCircle(const Offset(2.4, 0), .9, band);
  canvas.restore();
}

void paintFirefly(Canvas canvas, Offset at, double size) {
  paintGlow(
    canvas,
    at,
    size * 4,
    const Color(0xfffff3a0).withValues(alpha: .5),
  );
  canvas.drawCircle(at, size * .6, fill(const Color(0xfffffbd6)));
}

void _paintEyes(
  Canvas canvas,
  SceneTone tone, {
  required Offset near,
  required Offset far,
  required double radius,
}) {
  final rim = fill(tone.soft(const Color(0xfffff2da)));
  final iris = fill(tone(const Color(0xff352a27)));
  for (final (center, size) in [(near, radius), (far, radius * .84)]) {
    canvas.drawCircle(center, size, rim);
    canvas.drawCircle(
      center.translate(size * .12, size * .08),
      size * .65,
      iris,
    );
  }
}

void paintCow(
  Canvas canvas,
  Offset feet,
  double scale,
  SceneTone tone, {
  bool flip = false,
  bool grazing = false,
  Color coat = const Color(0xfff7f4ee),
  Color patch = const Color(0xff2b2a2e),
}) {
  canvas.save();
  canvas.translate(feet.dx, feet.dy);
  canvas.scale(flip ? -scale : scale, scale);
  final body = tone(coat);
  final bodyShade = tone(Color.lerp(coat, const Color(0xff8a7f70), .25)!);
  final dark = tone(patch);
  final hoof = tone(const Color(0xff3a3330));
  final pink = tone(const Color(0xffeeb3ab));
  canvas.drawOval(
    const Rect.fromLTRB(-24, -2, 22, 2.2),
    fill(const Color(0xff1d2a12).withValues(alpha: .22)),
  );
  void leg(double x, Color color) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, -17, 4.2, 17),
        const Radius.circular(1.6),
      ),
      fill(color),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - .2, -2.6, 4.6, 2.6),
        const Radius.circular(.8),
      ),
      fill(hoof),
    );
  }

  leg(-14, bodyShade);
  leg(11, bodyShade);
  final tail = Path()
    ..moveTo(-21, -31)
    ..quadraticBezierTo(-26, -24, -24.5, -12);
  canvas.drawPath(tail, stroke(body, 1.8));
  canvas.drawPath(tail, stroke(bodyShade, .6));
  canvas.drawOval(const Rect.fromLTWH(-26.4, -14, 3.6, 5.4), fill(dark));
  final torso = RRect.fromLTRBR(-23, -35, 17, -14, const Radius.circular(9));
  canvas.drawRRect(torso, fill(body));
  canvas.save();
  canvas.clipRRect(torso);
  canvas.drawRect(const Rect.fromLTRB(-23, -21, 17, -14), fill(bodyShade));
  for (final (x, y, w, h, angle) in const [
    (-11.0, -29.0, 14.0, 10.0, .3),
    (5.0, -21.0, 11.0, 8.0, -.4),
    (-21.0, -19.0, 8.0, 7.0, .2),
    (13.0, -32.0, 7.0, 6.0, .5),
    (-2.0, -35.0, 6.0, 4.0, 0.0),
  ]) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(angle);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w, height: h),
      fill(dark),
    );
    canvas.restore();
  }
  canvas.drawRect(
    const Rect.fromLTRB(-23, -35, 17, -32),
    fill(Colors.white.withValues(alpha: tone.dark ? .05 : .25)),
  );
  canvas.restore();
  canvas.drawOval(const Rect.fromLTWH(-1, -16, 9, 5.5), fill(pink));
  for (final x in [0.6, 3.2, 5.8]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, -11.5, 1.2, 2),
        const Radius.circular(.6),
      ),
      fill(pink),
    );
  }
  leg(-19, body);
  leg(7, body);
  canvas.drawCircle(const Offset(-17, -15.2), 2.2, fill(dark));
  if (grazing) {
    canvas.drawPath(
      Path()
        ..moveTo(9, -35)
        ..quadraticBezierTo(20, -33, 25.5, -22)
        ..lineTo(18.5, -12.5)
        ..quadraticBezierTo(14, -19, 10, -19)
        ..close(),
      fill(body),
    );
    canvas.save();
    canvas.translate(20, -21);
    canvas.rotate(.9);
    canvas.translate(-14, 33);
  } else {
    canvas.drawPath(
      Path()
        ..moveTo(10, -35)
        ..quadraticBezierTo(16, -38, 20, -36)
        ..lineTo(20, -26)
        ..quadraticBezierTo(15, -22, 11, -20)
        ..close(),
      fill(body),
    );
    canvas.save();
  }
  final head = Path()
    ..moveTo(17, -38)
    ..quadraticBezierTo(23, -41, 28.5, -37.5)
    ..quadraticBezierTo(31, -32, 30.5, -27)
    ..lineTo(19, -27)
    ..quadraticBezierTo(16, -32, 17, -38)
    ..close();
  canvas.drawPath(
    Path()
      ..moveTo(19.5, -38)
      ..quadraticBezierTo(18.5, -44, 16, -44.5),
    stroke(tone(const Color(0xffeadfc4)), 1.4),
  );
  canvas.drawPath(
    Path()
      ..moveTo(25.5, -38.5)
      ..quadraticBezierTo(26, -44.5, 28.5, -45),
    stroke(tone(const Color(0xffeadfc4)), 1.4),
  );
  canvas.save();
  canvas.translate(28, -37.5);
  canvas.rotate(-.4);
  canvas.drawOval(const Rect.fromLTWH(-1, -1.6, 6, 3.2), fill(bodyShade));
  canvas.restore();
  canvas.save();
  canvas.translate(16.5, -37);
  canvas.rotate(-.5);
  canvas.drawOval(const Rect.fromLTWH(-6, -1.8, 7, 3.6), fill(body));
  canvas.drawOval(const Rect.fromLTWH(-5, -1, 4.6, 2), fill(pink));
  canvas.restore();
  canvas.drawPath(head, fill(body));
  canvas.save();
  canvas.clipPath(head);
  canvas.drawOval(const Rect.fromLTWH(20.5, -42, 9, 9), fill(dark));
  canvas.restore();
  canvas.drawRRect(
    RRect.fromLTRBR(19, -31.5, 32, -23.5, const Radius.circular(4)),
    fill(pink),
  );
  canvas.drawOval(const Rect.fromLTWH(28, -29, 1.6, 1.3), fill(hoof));
  canvas.drawOval(const Rect.fromLTWH(22.5, -29, 1.6, 1.3), fill(hoof));
  _paintEyes(
    canvas,
    tone,
    near: const Offset(20.8, -34.5),
    far: const Offset(28, -34.9),
    radius: 1.55,
  );
  canvas.restore();
  canvas.restore();
}

void paintSheep(
  Canvas canvas,
  Offset feet,
  double scale,
  SceneTone tone, {
  bool flip = false,
  bool grazing = false,
}) {
  canvas.save();
  canvas.translate(feet.dx, feet.dy);
  canvas.scale(flip ? -scale : scale, scale);
  final wool = tone(const Color(0xfff6f2e6));
  final woolShade = tone(const Color(0xffd9d1bd));
  final woolLight = tone(const Color(0xffffffff));
  final face = tone(const Color(0xff3b3536));
  canvas.drawOval(
    const Rect.fromLTRB(-15, -1.8, 15, 1.8),
    fill(const Color(0xff1d2a12).withValues(alpha: .22)),
  );
  for (final x in [-9.0, -4.5, 4.0, 8.5]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, -9, 2.3, 9),
        const Radius.circular(1),
      ),
      fill(x == -4.5 || x == 8.5 ? Color.lerp(face, Colors.black, .2)! : face),
    );
  }
  const puffs = [
    (-11.5, -14.5, 5.8),
    (-6.5, -19.5, 6.2),
    (0.5, -21.0, 6.4),
    (7.5, -19.0, 6.0),
    (11.5, -14.0, 5.4),
    (6.0, -10.5, 6.0),
    (-2.0, -10.0, 6.2),
    (-9.5, -10.5, 5.4),
    (0.0, -15.5, 8.5),
  ];
  for (final (x, y, r) in puffs) {
    canvas.drawCircle(Offset(x + .8, y + 1), r, fill(woolShade));
  }
  for (final (x, y, r) in puffs) {
    canvas.drawCircle(Offset(x, y), r, fill(wool));
  }
  for (final (x, y, r) in puffs.take(5)) {
    canvas.drawCircle(
      Offset(x - r * .3, y - r * .35),
      r * .38,
      fill(woolLight),
    );
  }
  for (final (x, y) in const [(-6.0, -14.0), (3.0, -13.0), (-1.0, -18.0)]) {
    canvas.drawArc(
      Rect.fromCircle(center: Offset(x, y), radius: 2),
      .5,
      2.4,
      false,
      stroke(woolShade, .6),
    );
  }
  canvas.save();
  if (grazing) {
    canvas.translate(13, -14);
    canvas.rotate(.9);
    canvas.translate(-13, 14);
  }
  canvas.save();
  canvas.translate(16, -17);
  canvas.rotate(.35);
  canvas.drawOval(const Rect.fromLTWH(2.4, -4.7, 5.3, 2.4), fill(face));
  canvas.drawOval(
    Rect.fromCenter(center: Offset.zero, width: 9.5, height: 10.5),
    fill(face),
  );
  _paintEyes(
    canvas,
    tone,
    near: const Offset(-1.7, -.45),
    far: const Offset(2.6, -.9),
    radius: 1.28,
  );
  canvas.drawOval(
    const Rect.fromLTWH(.2, 1.4, 2.3, 1.4),
    fill(tone(const Color(0xff201e21))),
  );
  canvas.restore();
  canvas.save();
  canvas.translate(12.5, -20.5);
  canvas.rotate(-.6);
  canvas.drawOval(const Rect.fromLTWH(-5, -1.3, 6, 2.6), fill(face));
  canvas.drawOval(
    const Rect.fromLTWH(-4.2, -.6, 3.8, 1.2),
    fill(tone(const Color(0xffc98f8a))),
  );
  canvas.restore();
  canvas.drawCircle(const Offset(13.1, -22.6), 3.2, fill(wool));
  canvas.drawCircle(const Offset(12.2, -23.4), 1.3, fill(woolLight));
  canvas.restore();
  canvas.restore();
}

void paintPig(
  Canvas canvas,
  Offset feet,
  double scale,
  SceneTone tone, {
  bool flip = false,
}) {
  canvas.save();
  canvas.translate(feet.dx, feet.dy);
  canvas.scale(flip ? -scale : scale, scale);
  final skin = tone(const Color(0xfff4b4b9));
  final shade = tone(const Color(0xffe39aa3));
  final light = tone(const Color(0xfffad3d5));
  final deep = tone(const Color(0xff9a4f58));
  canvas.drawOval(
    const Rect.fromLTRB(-17, -1.8, 19, 1.8),
    fill(const Color(0xff1d2a12).withValues(alpha: .22)),
  );
  for (final x in [-8.5, 7.0]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, -6, 3.4, 6),
        const Radius.circular(1.2),
      ),
      fill(shade),
    );
  }
  canvas.drawPath(
    Path()
      ..moveTo(-15, -13)
      ..cubicTo(-19.5, -16.5, -22, -11.5, -18.5, -10.5)
      ..cubicTo(-16, -10, -16.5, -14.5, -20, -14.6),
    stroke(shade, 1.3),
  );
  final torso = Rect.fromCenter(
    center: const Offset(0, -11.5),
    width: 32,
    height: 17,
  );
  canvas.drawOval(torso, fill(skin));
  canvas.save();
  canvas.clipPath(Path()..addOval(torso));
  canvas.drawRect(const Rect.fromLTRB(-16, -8, 16, -3), fill(shade));
  canvas.drawOval(const Rect.fromLTWH(-11, -19.5, 18, 6), fill(light));
  canvas.restore();
  for (final x in [-12.0, 4.0]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, -6.5, 3.6, 6.5),
        const Radius.circular(1.2),
      ),
      fill(skin),
    );
    canvas.drawRect(Rect.fromLTWH(x, -1.4, 3.6, 1.4), fill(deep));
  }
  canvas.drawPath(
    Path()
      ..moveTo(17, -17.5)
      ..lineTo(21.3, -21.4)
      ..quadraticBezierTo(22.3, -17, 19.5, -16)
      ..close(),
    fill(shade),
  );
  canvas.drawCircle(const Offset(15, -12.5), 6.8, fill(skin));
  canvas.drawPath(
    Path()
      ..moveTo(10.5, -16.5)
      ..lineTo(12, -23)
      ..lineTo(16.5, -18)
      ..close(),
    fill(shade),
  );
  canvas.drawPath(
    Path()
      ..moveTo(11.8, -17.5)
      ..lineTo(12.6, -21.2)
      ..lineTo(15, -18.4)
      ..close(),
    fill(deep.withValues(alpha: .45)),
  );
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(18.5, -10.7), width: 7.1, height: 4.5),
    fill(shade),
  );
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(17.2, -10.6), width: .9, height: 1.4),
    fill(deep),
  );
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(20.1, -10.9), width: .9, height: 1.4),
    fill(deep),
  );
  _paintEyes(
    canvas,
    tone,
    near: const Offset(14, -14.6),
    far: const Offset(19.5, -15.1),
    radius: 1.19,
  );
  canvas.drawPath(
    Path()
      ..moveTo(16.5, -8.5)
      ..quadraticBezierTo(18, -7.4, 19.5, -8.3),
    stroke(deep, .5),
  );
  canvas.restore();
}
