// Keeps both eyes visible in the upright, mirrored and grazing summer portraits.
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:pip_plot/ui/common/scene_parts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Summer pasture faces in daylight and at dusk', () async {
    final faces = <void Function(ui.Canvas, SceneTone)>[
      (canvas, tone) => paintCow(canvas, const ui.Offset(-8, 48), 1, tone),
      (canvas, tone) => paintCow(
        canvas,
        const ui.Offset(42, 28),
        1,
        tone,
        flip: true,
        grazing: true,
      ),
      (canvas, tone) =>
          paintSheep(canvas, const ui.Offset(32, 32), 1, tone, flip: true),
      (canvas, tone) =>
          paintSheep(canvas, const ui.Offset(-1, 29), 1, tone, grazing: true),
      (canvas, tone) =>
          paintPig(canvas, const ui.Offset(32, 28), 1, tone, flip: true),
    ];
    const tile = ui.Rect.fromLTWH(0, 0, 32, 30);
    const scale = 4;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)..scale(scale.toDouble());
    for (final dark in [false, true]) {
      final tone = SceneTone(
        dark: dark,
        night: const ui.Color(0xff0f1c33),
        amount: .52,
      );
      for (var i = 0; i < faces.length; i++) {
        canvas.save();
        canvas.translate(i * tile.width, dark ? tile.height : 0);
        canvas.clipRect(tile);
        canvas.drawRect(tile, fill(tone(const ui.Color(0xff8cc160))));
        faces[i](canvas, tone);
        canvas.restore();
      }
    }
    final picture = recorder.endRecording();
    addTearDown(picture.dispose);
    final image = await picture.toImage(
      (tile.width * scale * faces.length).round(),
      (tile.height * scale * 2).round(),
    );
    addTearDown(image.dispose);
    await expectLater(
      image,
      matchesGoldenFile('goldens/summer_animal_faces.png'),
    );
  });
}
