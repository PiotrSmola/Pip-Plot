// Domain errors raised by garden operations; the UI maps each reason to a
// localized message.
enum GardenProblem {
  invalidName,
  invalidDate,
  layoutOccupied,
  placeOccupied,
  hasHistory,
  invalidJob,
  taskUsesBed,
  reminderPast,
  invalidSeries,
  repeatDayTaken,
  invalidObservation,
  invalidPurchaseYear,
  photoLimit,
  invalidPhoto,
  invalidHarvest,
  invalidBackup,
  invalidPlotSize,
  plotTooSmall,
  cellSizeMismatch,
  unknownPlot,
}

class GardenException implements Exception {
  const GardenException(this.problem, [this.detail]);

  final GardenProblem problem;
  final String? detail;

  @override
  String toString() =>
      'GardenException(${problem.name}${detail == null ? '' : ': $detail'})';
}
