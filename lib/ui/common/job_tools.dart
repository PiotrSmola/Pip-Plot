// Catalogue of common tools for each kind of garden work, for a home garden
// and a small field, keyed by work kind ids so future kinds can join it.
import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart';
import '../../l10n/strings.dart';

enum ToolCategory {
  sowing(Icons.grain),
  planting(Icons.spa_outlined),
  soil(Icons.landscape_outlined),
  weeding(Icons.grass),
  watering(Icons.water_drop_outlined),
  cutting(Icons.content_cut),
  carrying(Icons.trolley),
  spreading(Icons.scatter_plot_outlined),
  protection(Icons.shield_outlined),
  machine(Icons.agriculture);

  const ToolCategory(this.icon);

  final IconData icon;
}

enum GardenTool {
  dibber(ToolCategory.planting),
  rowMarker(ToolCategory.sowing),
  rake(ToolCategory.soil),
  seedDrill(ToolCategory.sowing),
  spreader(ToolCategory.spreading),
  trowel(ToolCategory.planting),
  spade(ToolCategory.soil),
  wateringCan(ToolCategory.watering),
  hose(ToolCategory.watering),
  dripLine(ToolCategory.watering),
  sprinkler(ToolCategory.watering),
  drawHoe(ToolCategory.weeding),
  stirrupHoe(ToolCategory.weeding),
  handClaw(ToolCategory.weeding),
  longCultivator(ToolCategory.weeding),
  weedingKnife(ToolCategory.weeding),
  gloves(ToolCategory.protection),
  gardenFork(ToolCategory.soil),
  wheelbarrow(ToolCategory.carrying),
  bucket(ToolCategory.carrying),
  broadfork(ToolCategory.soil),
  plough(ToolCategory.machine),
  tiller(ToolCategory.machine),
  dustMask(ToolCategory.protection),
  scythe(ToolCategory.cutting),
  sickleBarMower(ToolCategory.machine),
  hayRake(ToolCategory.carrying),
  secateurs(ToolCategory.cutting),
  pruningSaw(ToolCategory.cutting),
  hedgeShears(ToolCategory.cutting),
  fleece(ToolCategory.protection),
  insectMesh(ToolCategory.protection),
  handSprayer(ToolCategory.protection);

  const GardenTool(this.category);

  final ToolCategory category;
}

class JobTools {
  const JobTools({required this.garden, this.field = const []});

  final List<GardenTool> garden;
  final List<GardenTool> field;

  Set<GardenTool> get all => {...garden, ...field};
}

const futureWorkKinds = ['plough', 'lime', 'mow', 'prune', 'protect'];

const jobToolCatalogue = <String, JobTools>{
  'sow': JobTools(
    garden: [GardenTool.dibber, GardenTool.rowMarker, GardenTool.rake],
    field: [GardenTool.seedDrill, GardenTool.spreader, GardenTool.rake],
  ),
  'plant': JobTools(
    garden: [GardenTool.trowel, GardenTool.dibber, GardenTool.spade],
    field: [GardenTool.spade, GardenTool.drawHoe, GardenTool.wheelbarrow],
  ),
  'water': JobTools(
    garden: [GardenTool.wateringCan, GardenTool.hose, GardenTool.dripLine],
    field: [GardenTool.dripLine, GardenTool.sprinkler],
  ),
  'weed': JobTools(
    garden: [GardenTool.drawHoe, GardenTool.handClaw, GardenTool.weedingKnife],
    field: [GardenTool.stirrupHoe, GardenTool.longCultivator],
  ),
  'feed': JobTools(
    garden: [GardenTool.gloves, GardenTool.gardenFork, GardenTool.wheelbarrow],
    field: [GardenTool.spreader, GardenTool.wheelbarrow],
  ),
  'custom': JobTools(
    garden: [GardenTool.gloves, GardenTool.wheelbarrow, GardenTool.bucket],
  ),
  'plough': JobTools(
    garden: [GardenTool.spade, GardenTool.broadfork],
    field: [GardenTool.plough, GardenTool.tiller],
  ),
  'lime': JobTools(
    garden: [GardenTool.spreader, GardenTool.gloves, GardenTool.dustMask],
  ),
  'mow': JobTools(
    garden: [GardenTool.scythe, GardenTool.hayRake],
    field: [GardenTool.sickleBarMower, GardenTool.hayRake],
  ),
  'prune': JobTools(
    garden: [
      GardenTool.secateurs,
      GardenTool.pruningSaw,
      GardenTool.hedgeShears,
    ],
  ),
  'protect': JobTools(
    garden: [GardenTool.fleece, GardenTool.insectMesh, GardenTool.handSprayer],
  ),
};

JobTools toolsForWork(WorkKind kind) => jobToolCatalogue[kind.name]!;

String toolName(GardenTool tool, Strings t) => switch (tool) {
  GardenTool.dibber => t.toolDibber,
  GardenTool.rowMarker => t.toolRowMarker,
  GardenTool.rake => t.toolRake,
  GardenTool.seedDrill => t.toolSeedDrill,
  GardenTool.spreader => t.toolSpreader,
  GardenTool.trowel => t.toolTrowel,
  GardenTool.spade => t.toolSpade,
  GardenTool.wateringCan => t.toolWateringCan,
  GardenTool.hose => t.toolHose,
  GardenTool.dripLine => t.toolDripLine,
  GardenTool.sprinkler => t.toolSprinkler,
  GardenTool.drawHoe => t.toolDrawHoe,
  GardenTool.stirrupHoe => t.toolStirrupHoe,
  GardenTool.handClaw => t.toolHandClaw,
  GardenTool.longCultivator => t.toolLongCultivator,
  GardenTool.weedingKnife => t.toolWeedingKnife,
  GardenTool.gloves => t.toolGloves,
  GardenTool.gardenFork => t.toolGardenFork,
  GardenTool.wheelbarrow => t.toolWheelbarrow,
  GardenTool.bucket => t.toolBucket,
  GardenTool.broadfork => t.toolBroadfork,
  GardenTool.plough => t.toolPlough,
  GardenTool.tiller => t.toolTiller,
  GardenTool.dustMask => t.toolDustMask,
  GardenTool.scythe => t.toolScythe,
  GardenTool.sickleBarMower => t.toolSickleBarMower,
  GardenTool.hayRake => t.toolHayRake,
  GardenTool.secateurs => t.toolSecateurs,
  GardenTool.pruningSaw => t.toolPruningSaw,
  GardenTool.hedgeShears => t.toolHedgeShears,
  GardenTool.fleece => t.toolFleece,
  GardenTool.insectMesh => t.toolInsectMesh,
  GardenTool.handSprayer => t.toolHandSprayer,
};

String toolUse(GardenTool tool, Strings t) => switch (tool) {
  GardenTool.dibber => t.toolDibberUse,
  GardenTool.rowMarker => t.toolRowMarkerUse,
  GardenTool.rake => t.toolRakeUse,
  GardenTool.seedDrill => t.toolSeedDrillUse,
  GardenTool.spreader => t.toolSpreaderUse,
  GardenTool.trowel => t.toolTrowelUse,
  GardenTool.spade => t.toolSpadeUse,
  GardenTool.wateringCan => t.toolWateringCanUse,
  GardenTool.hose => t.toolHoseUse,
  GardenTool.dripLine => t.toolDripLineUse,
  GardenTool.sprinkler => t.toolSprinklerUse,
  GardenTool.drawHoe => t.toolDrawHoeUse,
  GardenTool.stirrupHoe => t.toolStirrupHoeUse,
  GardenTool.handClaw => t.toolHandClawUse,
  GardenTool.longCultivator => t.toolLongCultivatorUse,
  GardenTool.weedingKnife => t.toolWeedingKnifeUse,
  GardenTool.gloves => t.toolGlovesUse,
  GardenTool.gardenFork => t.toolGardenForkUse,
  GardenTool.wheelbarrow => t.toolWheelbarrowUse,
  GardenTool.bucket => t.toolBucketUse,
  GardenTool.broadfork => t.toolBroadforkUse,
  GardenTool.plough => t.toolPloughUse,
  GardenTool.tiller => t.toolTillerUse,
  GardenTool.dustMask => t.toolDustMaskUse,
  GardenTool.scythe => t.toolScytheUse,
  GardenTool.sickleBarMower => t.toolSickleBarMowerUse,
  GardenTool.hayRake => t.toolHayRakeUse,
  GardenTool.secateurs => t.toolSecateursUse,
  GardenTool.pruningSaw => t.toolPruningSawUse,
  GardenTool.hedgeShears => t.toolHedgeShearsUse,
  GardenTool.fleece => t.toolFleeceUse,
  GardenTool.insectMesh => t.toolInsectMeshUse,
  GardenTool.handSprayer => t.toolHandSprayerUse,
};
