// Pictures that identify crops and garden work: bundled SVG icons for every
// guide crop and work kind, a generic plant for custom crops, crop scenes
// behind guide rows with a readability scrim, and precaching of all of them.
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart';

const guideCropIconIds = {
  'carrot',
  'radish',
  'lettuce',
  'bush_bean',
  'pea',
  'beet',
  'onion',
  'cucumber',
  'tomato',
  'potato',
  'spring_wheat',
  'winter_wheat',
};

const genericCropIconId = 'generic';

String _artId(String? cropId) =>
    guideCropIconIds.contains(cropId) ? cropId! : genericCropIconId;

String cropIconAsset(String? cropId) =>
    'assets/icons/crops/${_artId(cropId)}.svg';

String cropBackgroundAsset(String? cropId) =>
    'assets/icons/backgrounds/${_artId(cropId)}.svg';

String workKindIconAsset(WorkKind kind) => 'assets/icons/work/${kind.name}.svg';

List<String> get gardenArtAssets => [
  for (final id in [...guideCropIconIds, genericCropIconId]) ...[
    cropIconAsset(id),
    cropBackgroundAsset(id),
  ],
  for (final kind in WorkKind.values) workKindIconAsset(kind),
];

Future<void> precacheGardenArt() => Future.wait([
  for (final asset in gardenArtAssets)
    if (SvgAssetLoader(asset) case final loader)
      svg.cache.putIfAbsent(
        loader.cacheKey(null),
        () => loader.loadBytes(null),
      ),
]);

class CropIcon extends StatelessWidget {
  const CropIcon(this.cropId, {super.key, this.size = 24, this.semanticLabel});

  final String? cropId;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    cropIconAsset(cropId),
    width: size,
    height: size,
    semanticsLabel: semanticLabel,
    excludeFromSemantics: semanticLabel == null,
  );
}

class WorkKindIcon extends StatelessWidget {
  const WorkKindIcon(
    this.kind, {
    super.key,
    this.size = 24,
    this.semanticLabel,
  });

  final WorkKind kind;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    workKindIconAsset(kind),
    width: size,
    height: size,
    semanticsLabel: semanticLabel,
    excludeFromSemantics: semanticLabel == null,
  );
}

class CropBackdrop extends StatelessWidget {
  const CropBackdrop(this.cropId, {super.key, required this.scrimColor});

  final String? cropId;
  final Color scrimColor;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          SvgPicture.asset(
            cropBackgroundAsset(cropId),
            fit: BoxFit.cover,
            alignment: Alignment.centerRight,
            excludeFromSemantics: true,
            colorFilter: dark
                ? const ColorFilter.mode(Color(0xff6b6b6b), BlendMode.modulate)
                : null,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                stops: const [0, .6, 1],
                colors: [
                  scrimColor.withValues(alpha: .92),
                  scrimColor.withValues(alpha: dark ? .8 : .74),
                  scrimColor.withValues(alpha: dark ? .45 : .42),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
