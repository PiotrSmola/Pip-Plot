// Bundled illustrations for identifying guide crops and garden work.
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart';

const illustratedCropIds = {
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

String _artId(String? id) => illustratedCropIds.contains(id) ? id! : 'generic';

String cropIconAsset(String? id) => 'assets/icons/crops/${_artId(id)}.svg';

String cropBackdropAsset(String? id) =>
    'assets/icons/backgrounds/${_artId(id)}.svg';

String workIconAsset(WorkKind kind) => 'assets/icons/work/${kind.name}.svg';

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
  Widget build(BuildContext context) => IgnorePointer(
    child: Opacity(
      opacity: Theme.of(context).brightness == Brightness.dark ? .24 : .28,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => const LinearGradient(
          colors: [Colors.transparent, Colors.white],
          stops: [.28, .9],
        ).createShader(bounds),
        child: SvgPicture.asset(
          cropBackdropAsset(cropId),
          fit: BoxFit.cover,
          alignment: Alignment.centerRight,
          excludeFromSemantics: true,
        ),
      ),
    ),
  );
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
