// Pictures that identify crops and garden work: bundled SVG icons for every
// guide crop and work kind, a generic plant for custom crops, painted crop
// scenes with their colour tones for guide rows, and precaching of all of them.
// Scenes are parsed once and rasterized once per size, so scrolling only
// draws cached images.
import 'dart:math' as math;
import 'dart:ui' as ui;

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

final _scenePictures = <String, PictureInfo>{};
final _sceneLoads = <String, Future<PictureInfo>>{};
final _sceneImages = <(String, int), ui.Image>{};
const _sceneImageLimit = 16;

Future<PictureInfo> _loadScene(String asset) => _sceneLoads.putIfAbsent(
  asset,
  () => vg
      .loadPicture(SvgAssetLoader(asset), null)
      .then((info) => _scenePictures[asset] = info),
);

ui.Image _sceneImage(String asset, PictureInfo info, double pixelScale) {
  final key = (asset, (pixelScale * 4).ceil());
  final cached = _sceneImages.remove(key);
  if (cached != null) return _sceneImages[key] = cached;
  final scale = key.$2 / 4;
  final recorder = ui.PictureRecorder();
  Canvas(recorder)
    ..scale(scale)
    ..drawPicture(info.picture);
  final picture = recorder.endRecording();
  final image = picture.toImageSync(
    (info.size.width * scale).ceil(),
    (info.size.height * scale).ceil(),
  );
  picture.dispose();
  if (_sceneImages.length >= _sceneImageLimit) {
    _sceneImages.remove(_sceneImages.keys.first);
  }
  return _sceneImages[key] = image;
}

Future<void> precacheGardenArt() => Future.wait([
  for (final asset in gardenArtAssets)
    if (asset.contains('/backgrounds/'))
      _loadScene(asset)
    else if (SvgAssetLoader(asset) case final loader)
      Future.microtask(
        () => svg.cache.putIfAbsent(
          loader.cacheKey(null),
          () => loader.loadBytes(null),
        ),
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

class CropTone {
  const CropTone({required this.deep, required this.tile});

  final Color deep;
  final Color tile;
}

const _cropTones = {
  'carrot': CropTone(deep: Color(0xff3b2a14), tile: Color(0xfffbe3c4)),
  'radish': CropTone(deep: Color(0xff1d3b34), tile: Color(0xfffde0e6)),
  'lettuce': CropTone(deep: Color(0xff173a2a), tile: Color(0xffe2f3cf)),
  'bush_bean': CropTone(deep: Color(0xff2c1a3c), tile: Color(0xffe6f0d0)),
  'pea': CropTone(deep: Color(0xff1d3b34), tile: Color(0xffe0f2d8)),
  'beet': CropTone(deep: Color(0xff3a1626), tile: Color(0xfff6d6e0)),
  'onion': CropTone(deep: Color(0xff2c1a3c), tile: Color(0xfff8e6c6)),
  'cucumber': CropTone(deep: Color(0xff173a22), tile: Color(0xffd8efd0)),
  'tomato': CropTone(deep: Color(0xff3e1c12), tile: Color(0xfffbd9cc)),
  'potato': CropTone(deep: Color(0xff2a3418), tile: Color(0xffefe2c8)),
  'spring_wheat': CropTone(deep: Color(0xff2c3412), tile: Color(0xfff4ecc0)),
  'winter_wheat': CropTone(deep: Color(0xff232046), tile: Color(0xffdfe4f6)),
  'generic': CropTone(deep: Color(0xff213419), tile: Color(0xffe4efd4)),
};

CropTone cropTone(String? cropId) => _cropTones[_artId(cropId)]!;

const sceneText = Color(0xfffff8e8);

class SceneText extends StatelessWidget {
  const SceneText(this.text, {super.key, required this.cropId, this.style});

  final String text;
  final String? cropId;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final outline = cropTone(cropId).deep.withValues(alpha: .8);
    return Text(
      text,
      style: (style ?? const TextStyle()).copyWith(
        color: sceneText,
        shadows: [
          for (var i = 0; i < 8; i++)
            Shadow(
              color: outline,
              offset: Offset.fromDirection(i * math.pi / 4, 1.4),
            ),
        ],
      ),
    );
  }
}

class CropBackdrop extends StatelessWidget {
  const CropBackdrop(this.cropId, {super.key});

  final String? cropId;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final deep = cropTone(cropId).deep;
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          _Scene(cropBackgroundAsset(cropId)),
          if (dark)
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x99141a3c), Color(0x731c1830)],
                ),
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                stops: const [0, .5, 1],
                colors: [
                  deep.withValues(alpha: dark ? .72 : .74),
                  deep.withValues(alpha: dark ? .44 : .52),
                  deep.withValues(alpha: dark ? 0 : .1),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 12,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      deep.withValues(alpha: .45),
                      deep.withValues(alpha: 0),
                    ],
                  ),
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CropIconTile extends StatelessWidget {
  const CropIconTile(this.cropId, {super.key, required this.width});

  final String? cropId;
  final double width;

  @override
  Widget build(BuildContext context) {
    final tone = cropTone(cropId);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? Color.lerp(tone.tile, tone.deep, .72)! : tone.tile;
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-.25, -.35),
            radius: 1.1,
            colors: [
              Color.lerp(base, const Color(0xfffffbf0), dark ? .18 : .7)!,
              base,
              Color.lerp(base, tone.deep, dark ? .3 : .22)!,
            ],
            stops: const [0, .55, 1],
          ),
        ),
        child: SizedBox(
          width: width,
          child: Stack(
            children: [
              Center(child: CropIcon(cropId, size: width - 16)),
              Positioned(
                top: 0,
                bottom: 0,
                right: 0,
                width: 1.5,
                child: ColoredBox(
                  color: Color.lerp(
                    base,
                    const Color(0xfffffbf0),
                    .6,
                  )!.withValues(alpha: .7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Scene extends StatefulWidget {
  const _Scene(this.asset);

  final String asset;

  @override
  State<_Scene> createState() => _SceneState();
}

class _SceneState extends State<_Scene> {
  @override
  Widget build(BuildContext context) {
    final info = _scenePictures[widget.asset];
    if (info == null) {
      final asset = widget.asset;
      _loadScene(asset).then((_) {
        if (mounted && widget.asset == asset) setState(() {});
      }, onError: (_) {});
      return const SizedBox.expand();
    }
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final scale = math.max(
          size.width / info.size.width,
          size.height / info.size.height,
        );
        if (!scale.isFinite || scale <= 0) return const SizedBox.expand();
        return CustomPaint(
          size: size,
          painter: _ScenePainter(
            _sceneImage(widget.asset, info, scale * ratio),
            info.size * scale,
          ),
        );
      },
    );
  }
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter(this.image, this.drawn);

  final ui.Image image;
  final Size drawn;

  @override
  void paint(Canvas canvas, Size size) => canvas
    ..clipRect(Offset.zero & size)
    ..drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      Offset(size.width - drawn.width, (size.height - drawn.height) / 2) &
          drawn,
      Paint()..filterQuality = FilterQuality.medium,
    );

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.image != image || old.drawn != drawn;
}
