// Verifies that every crop and work kind has an offline illustration.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/guide/crop_guide.dart';
import 'package:pip_plot/ui/common/crop_detail_painter.dart';
import 'package:pip_plot/ui/common/garden_icons.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Each guide species has a distinct painted foreground at card size',
    () async {
      final guide = CropGuide.parse(File(cropGuideAsset).readAsStringSync());
      final seen = <String>{};
      for (final crop in guide.crops) {
        final recorder = ui.PictureRecorder();
        const size = ui.Size(300, 76);
        CropDetailPainter(crop.id).paint(ui.Canvas(recorder), size);
        final picture = recorder.endRecording();
        final image = await picture.toImage(
          size.width.toInt(),
          size.height.toInt(),
        );
        picture.dispose();
        final data = await image.toByteData();
        image.dispose();
        final bytes = data!.buffer.asUint8List();
        expect(
          bytes.any((v) => v != 0),
          isTrue,
          reason: 'Missing detail for ${crop.id}',
        );
        expect(
          seen.add(base64Encode(bytes)),
          isTrue,
          reason: 'Repeated detail for ${crop.id}',
        );
      }
    },
  );

  test('Every crop and work kind loads its illustrations from the installed bundle', () async {
    final guide = CropGuide.parse(File(cropGuideAsset).readAsStringSync());
    final cropIcons = guide.crops.map((crop) => cropIconAsset(crop.id)).toSet();
    final cropBackdrops = guide.crops
        .map((crop) => cropBackdropAsset(crop.id))
        .toSet();
    expect(cropIcons, hasLength(guide.crops.length));
    expect(cropIcons, isNot(contains(cropIconAsset(null))));
    expect(cropBackdrops, isNot(contains(cropBackdropAsset(null))));
    expect(cropIconAsset(null), cropIconAsset('unrecognised_crop'));
    expect(cropBackdropAsset(null), cropBackdropAsset('unrecognised_crop'));
    final assets = {
      ...cropIcons,
      cropIconAsset(null),
      ...cropBackdrops,
      cropBackdropAsset(null),
      for (final kind in WorkKind.values) workIconAsset(kind),
    };
    for (final asset in assets) {
      final picture = await vg.loadPicture(SvgAssetLoader(asset), null);
      expect(picture.size.isEmpty, isFalse, reason: asset);
      picture.picture.dispose();
    }
  });
}
