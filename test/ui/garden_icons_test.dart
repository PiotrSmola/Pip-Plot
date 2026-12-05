// Verifies that every crop and work kind has an offline illustration.
import 'dart:io';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/guide/crop_guide.dart';
import 'package:pip_plot/ui/common/garden_icons.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Every crop and work kind loads its illustrations from the installed bundle', () async {
    final guide = CropGuide.parse(File(cropGuideAsset).readAsStringSync());
    expect(guide.crops.map((crop) => crop.id), containsAll(illustratedCropIds));
    expect(cropIconAsset(null), cropIconAsset('unrecognised_crop'));
    expect(cropBackdropAsset(null), cropBackdropAsset('unrecognised_crop'));
    final assets = {
      for (final crop in guide.crops) cropIconAsset(crop.id),
      cropIconAsset(null),
      for (final crop in guide.crops) cropBackdropAsset(crop.id),
      cropBackdropAsset(null),
      for (final kind in WorkKind.values) workIconAsset(kind),
    };
    expect(
      assets.length,
      2 * (illustratedCropIds.length + 1) + WorkKind.values.length,
    );
    for (final asset in assets) {
      final picture = await vg.loadPicture(SvgAssetLoader(asset), null);
      expect(picture.size.isEmpty, isFalse, reason: asset);
      picture.picture.dispose();
    }
  });
}
