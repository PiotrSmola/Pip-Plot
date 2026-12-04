// Tests for crop and work pictures: every guide crop and work kind has its
// bundled SVG files, the files are registered, parse and stay within the asset
// budget, the icon widgets draw a known crop, fall back to the generic plant
// and stay out of semantics, and crop scenes paint cached images under
// outlined text.
import 'dart:io';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/guide/crop_guide.dart';
import 'package:pip_plot/ui/common/crop_icons.dart';

String assetOf(WidgetTester tester, Finder icon) {
  final picture = tester.widget<SvgPicture>(
    find.descendant(of: icon, matching: find.byType(SvgPicture)),
  );
  return (picture.bytesLoader as SvgAssetLoader).assetName;
}

Finder drawnPictures() => find.byWidgetPredicate(
  (widget) => widget.runtimeType.toString() == '_RawPictureVectorGraphicWidget',
);

void main() {
  test('Every guide crop has an icon and a background', () {
    final guide = CropGuide.parse(
      File('assets/guide/crops.json').readAsStringSync(),
    );
    final ids = guide.crops.map((crop) => crop.id).toSet();
    expect(ids, guideCropIconIds);
    for (final id in [...ids, genericCropIconId]) {
      expect(File(cropIconAsset(id)).existsSync(), isTrue, reason: id);
      expect(File(cropBackgroundAsset(id)).existsSync(), isTrue, reason: id);
    }
  });

  test('Artwork stays within the asset budget', () {
    final files = Directory('assets/icons')
        .listSync(recursive: true)
        .whereType<File>()
        .toList();
    final total = files.fold(0, (sum, file) => sum + file.lengthSync());
    expect(total, lessThanOrEqualTo(2 * 1024 * 1024));
    for (final file in files.where((file) => file.path.endsWith('.svg'))) {
      final text = file.readAsStringSync();
      final limit = file.path.contains('/backgrounds/') ? 200 : 6;
      expect(
        file.lengthSync(),
        lessThanOrEqualTo(limit * 1024),
        reason: file.path,
      );
      for (final banned in ['<image', 'base64', '<filter', 'feGaussianBlur']) {
        expect(text, isNot(contains(banned)), reason: file.path);
      }
    }
  });

  test('Every crop picture has a colour tone', () {
    for (final id in [
      ...guideCropIconIds,
      genericCropIconId,
      null,
      'kohlrabi',
    ]) {
      final tone = cropTone(id);
      expect(tone.deep.computeLuminance(), lessThan(.05), reason: id);
      expect(tone.tile.computeLuminance(), greaterThan(.6), reason: id);
    }
    expect(cropTone('kohlrabi'), same(cropTone(genericCropIconId)));
  });

  test('Every work kind has its own icon file', () {
    final assets = WorkKind.values.map(workKindIconAsset).toSet();
    expect(assets, hasLength(WorkKind.values.length));
    for (final asset in assets) {
      expect(File(asset).existsSync(), isTrue, reason: asset);
    }
  });

  test('Unknown and custom crops use the generic plant', () {
    expect(cropIconAsset(null), 'assets/icons/crops/generic.svg');
    expect(cropIconAsset('kohlrabi'), 'assets/icons/crops/generic.svg');
    expect(cropBackgroundAsset(null), 'assets/icons/backgrounds/generic.svg');
    expect(cropIconAsset('carrot'), 'assets/icons/crops/carrot.svg');
  });

  test('The icon folders and their licence are bundled', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final entry in [
      'assets/icons/LICENSE.txt',
      'assets/icons/crops/',
      'assets/icons/work/',
      'assets/icons/backgrounds/',
    ]) {
      expect(pubspec, contains('- $entry'));
    }
    expect(
      File('assets/icons/LICENSE.txt').readAsStringSync(),
      contains('CC0-1.0'),
    );
  });

  testWidgets('Icons draw known and unknown crops', (tester) async {
    await tester.runAsync(precacheGardenArt);
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            CropIcon('carrot', key: Key('carrot'), size: 48),
            CropIcon('kohlrabi', key: Key('unknown'), size: 48),
            CropIcon(null, key: Key('custom')),
            WorkKindIcon(WorkKind.water, key: Key('water')),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(drawnPictures(), findsNWidgets(4));
    expect(
      assetOf(tester, find.byKey(const Key('carrot'))),
      'assets/icons/crops/carrot.svg',
    );
    expect(
      assetOf(tester, find.byKey(const Key('unknown'))),
      'assets/icons/crops/generic.svg',
    );
    expect(
      assetOf(tester, find.byKey(const Key('custom'))),
      'assets/icons/crops/generic.svg',
    );
    expect(tester.getSize(find.byKey(const Key('carrot'))), const Size(48, 48));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Icons are decorative unless they carry a label', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.runAsync(precacheGardenArt);
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            CropIcon('tomato'),
            CropIcon('onion', semanticLabel: 'Onion'),
            WorkKindIcon(WorkKind.weed, semanticLabel: 'Weeding'),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(find.bySemanticsLabel('Onion'), findsOneWidget);
    expect(find.bySemanticsLabel('Weeding'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('tomato')), findsNothing);
    semantics.dispose();
  });

  testWidgets('Crop scenes paint cached images under outlined text', (
    tester,
  ) async {
    await tester.runAsync(precacheGardenArt);
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            SizedBox(width: 240, height: 90, child: CropBackdrop('tomato')),
            SizedBox(width: 240, height: 90, child: CropBackdrop('kohlrabi')),
            SceneText('Pomidor', cropId: 'tomato'),
          ],
        ),
      ),
    );
    await tester.pump();
    final scenes = find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint &&
          widget.painter.runtimeType.toString() == '_ScenePainter',
    );
    expect(scenes, findsNWidgets(2));
    final text = tester.widget<Text>(find.text('Pomidor'));
    expect(text.style?.color, sceneText);
    expect(text.style?.shadows, hasLength(8));
    expect(tester.takeException(), isNull);
  });
}
