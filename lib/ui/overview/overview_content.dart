// Adapter that picks, for one guide crop, the sourced facts shown in the
// overview's crop notes: tips, organic and integrated fertilising, and pests.
import '../../guide/crop_guide.dart';

class CropNotesContent {
  const CropNotesContent({
    this.tips = const [],
    this.fertiliserOrganic = const [],
    this.fertiliserIntegrated = const [],
    this.pests = const [],
  });

  final List<CropFact> tips;
  final List<CropFact> fertiliserOrganic;
  final List<CropFact> fertiliserIntegrated;
  final List<CropFact> pests;

  bool get isEmpty =>
      tips.isEmpty &&
      fertiliserOrganic.isEmpty &&
      fertiliserIntegrated.isEmpty &&
      pests.isEmpty;
}

CropNotesContent cropNotesContent(CropProfile crop) => CropNotesContent(
  tips: crop.factsOf(FactTopic.coverSowing),
  fertiliserOrganic: const [],
  fertiliserIntegrated: const [],
  pests: const [],
);
