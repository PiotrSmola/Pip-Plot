// Localization shortcuts for widgets: generated strings, the active language,
// formatted calendar days, planting names and labels for work kinds and
// garden errors.
import 'package:material_ui/material_ui.dart';

import '../../data/calendar_day.dart';
import '../../data/garden_database.dart';
import '../../data/garden_exception.dart';
import '../../guide/crop_guide.dart';
import '../../l10n/strings.dart';

extension LocalizedContext on BuildContext {
  Strings get t => Strings.of(this)!;
  String get lang => Localizations.localeOf(this).languageCode;
  String dayLabel(String day) =>
      MaterialLocalizations.of(this).formatMediumDate(parseDay(day));
}

String workKindLabel(WorkKind kind, Strings t) => switch (kind) {
  WorkKind.sow => t.sow,
  WorkKind.plant => t.plant,
  WorkKind.water => t.water,
  WorkKind.weed => t.weed,
  WorkKind.feed => t.feed,
  WorkKind.prune => t.pruneWork,
  WorkKind.custom => t.custom,
};

String unitLabel(HarvestUnit unit, Strings t) => switch (unit) {
  HarvestUnit.pcs => t.pieces,
  HarvestUnit.g => 'g',
  HarvestUnit.kg => 'kg',
};

String seedStockLabel(SeedStock stock, Strings t) => switch (stock) {
  SeedStock.inStock => t.seedInStock,
  SeedStock.low => t.seedLowStock,
  SeedStock.out => t.seedOutOfStock,
};

String problemMessage(Object error, Strings t) => switch (error) {
  GardenException(problem: GardenProblem.layoutOccupied) => t.occupied,
  GardenException(problem: GardenProblem.hasHistory) => t.bedHasHistory,
  GardenException(problem: GardenProblem.placeOccupied) => t.placeOccupied,
  GardenException(problem: GardenProblem.invalidPlotSize) => t.invalidPlotSize,
  GardenException(problem: GardenProblem.plotTooSmall) => t.plotTooSmall,
  GardenException(problem: GardenProblem.cellSizeMismatch) =>
    t.cellSizeMismatch,
  GardenException(problem: GardenProblem.unknownPlot) => t.unknownPlot,
  GardenException(problem: GardenProblem.taskUsesBed) => t.taskUsesBed,
  GardenException(problem: GardenProblem.reminderPast) => t.reminderPast,
  GardenException(problem: GardenProblem.photoLimit) => t.photoLimit,
  GardenException(problem: GardenProblem.invalidPhoto) => t.photoError,
  GardenException(problem: GardenProblem.invalidSeries) => t.invalidSeries,
  GardenException(problem: GardenProblem.repeatDayTaken) => t.repeatDayTaken,
  GardenException(problem: GardenProblem.invalidObservation) =>
    t.observationInvalid,
  GardenException(problem: GardenProblem.invalidPurchaseYear) =>
    t.seedInvalidYear,
  _ => t.invalid,
};

String plantingName(Planting planting, CropGuide guide, String languageCode) =>
    planting.customName ?? guide.nameOf(planting.cropId ?? '', languageCode);
