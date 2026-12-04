// Adapter that picks, for one guide crop, the sourced facts shown in the
// overview's crop notes: tips, organic and conventional fertilising, and
// pests. The guide has no such topics yet, so every list is empty.
import '../../guide/crop_guide.dart';

class CropNotesContent {
  const CropNotesContent({
    this.tips = const [],
    this.fertiliserOrganic = const [],
    this.fertiliserConventional = const [],
    this.pests = const [],
  });

  final List<CropFact> tips;
  final List<CropFact> fertiliserOrganic;
  final List<CropFact> fertiliserConventional;
  final List<CropFact> pests;

  bool get isEmpty =>
      tips.isEmpty &&
      fertiliserOrganic.isEmpty &&
      fertiliserConventional.isEmpty &&
      pests.isEmpty;
}

CropNotesContent cropNotesContent(CropProfile crop) => const CropNotesContent();
