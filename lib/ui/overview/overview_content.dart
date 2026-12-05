// Groups sourced crop care facts for the season overview.
import '../../guide/crop_guide.dart';

class CropNotesContent {
  const CropNotesContent({
    required this.tips,
    required this.fertiliserOrganic,
    required this.fertiliserConventional,
    required this.pests,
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

CropNotesContent cropNotesContent(CropProfile crop) => CropNotesContent(
  tips: crop.factsOf(FactTopic.tip),
  fertiliserOrganic: crop.factsOf(FactTopic.fertiliserOrganic),
  fertiliserConventional: crop.factsOf(FactTopic.fertiliserConventional),
  pests: crop.factsOf(FactTopic.pest),
);
