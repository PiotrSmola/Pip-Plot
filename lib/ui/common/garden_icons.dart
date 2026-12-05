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

String cropIconAsset(String? id) =>
    'assets/icons/crops/${illustratedCropIds.contains(id) ? id : 'generic'}.svg';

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
