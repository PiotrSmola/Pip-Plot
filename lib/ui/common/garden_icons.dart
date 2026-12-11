// Bundled illustrations for identifying guide crops and garden work.
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart';
import 'botanical_art.dart';
import 'crop_detail_painter.dart';

const _cropBackdrops = {
  'carrot': 'carrot',
  'radish': 'radish',
  'lettuce': 'lettuce',
  'bush_bean': 'bush_bean',
  'pea': 'pea',
  'beet': 'beet',
  'onion': 'onion',
  'cucumber': 'cucumber',
  'tomato': 'tomato',
  'potato': 'potato',
  'spring_wheat': 'spring_wheat',
  'winter_wheat': 'winter_wheat',
  'apple': 'orchard',
  'sour_cherry': 'orchard',
  'plum': 'orchard',
  'pear': 'orchard',
  'sweet_cherry': 'orchard',
  'blackcurrant': 'berry_rows',
  'redcurrant': 'berry_rows',
  'raspberry': 'berry_rows',
  'highbush_blueberry': 'berry_rows',
  'gooseberry': 'berry_rows',
  'strawberry': 'berry_rows',
  'corn_poppy': 'flower_bed',
  'cornflower': 'flower_bed',
  'cosmos': 'flower_bed',
  'rose': 'flower_bed',
  'tulip': 'flower_bed',
  'dahlia': 'flower_bed',
  'flower_meadow': 'wildflower_meadow',
  'hydrangea': 'flower_bed',
  'forsythia': 'flower_bed',
};

String cropIconAsset(String? id) =>
    'assets/icons/crops/${_cropBackdrops.containsKey(id) ? id : 'generic'}.svg';

String cropBackdropAsset(String? id) =>
    'assets/icons/backgrounds/${_cropBackdrops[id] ?? 'generic'}.svg';

String workIconAsset(WorkKind kind) => 'assets/icons/work/${kind.name}.svg';

class GardenStamp extends StatelessWidget {
  const GardenStamp(this.child, {super.key, this.color});
  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color ?? Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: child,
    ),
  );
}

class CropIcon extends StatelessWidget {
  const CropIcon(this.cropId, {super.key, this.size = 28});

  final String? cropId;
  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    cropIconAsset(cropId),
    width: size,
    height: size,
    excludeFromSemantics: true,
  );
}

class CropBackdrop extends StatelessWidget {
  const CropBackdrop(this.cropId, {super.key});

  final String? cropId;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: RepaintBoundary(
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) => LinearGradient(
            begin: AlignmentDirectional.centerStart,
            end: AlignmentDirectional.centerEnd,
            colors: [
              Colors.transparent,
              Colors.white.withValues(alpha: .10),
              Colors.white.withValues(alpha: dark ? .29 : .4),
              Colors.white.withValues(alpha: dark ? .69 : .84),
              Colors.white.withValues(alpha: dark ? .80 : .97),
            ],
            stops: const [0, .41, .67, .85, 1],
          ).createShader(bounds, textDirection: Directionality.of(context)),
          child: CustomPaint(
            foregroundPainter: const PaperGrain(),
            child: CustomPaint(
              foregroundPainter: CropDetailPainter(cropId),
              child: SvgPicture.asset(
                cropBackdropAsset(cropId),
                fit: BoxFit.cover,
                alignment: AlignmentDirectional.centerEnd,
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class WorkIcon extends StatelessWidget {
  const WorkIcon(this.kind, {super.key, this.size = 28});

  final WorkKind kind;
  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    workIconAsset(kind),
    width: size,
    height: size,
    excludeFromSemantics: true,
  );
}
