// Plot size arithmetic: valid grid ranges, the grid cell presets offered when
// a plot is created, cells needed to cover a field measured in centimetres,
// the suggested cell for a field and rescaling beds when the cell changes.
import 'dart:math' as math;

import 'garden_database.dart';
import 'grid.dart';

const cellPresetsCm = [10, 25, 50, 100, 200, 500, 1000];
const comfortableGridCells = 30;

bool validPlotSize(int columns, int rows, int cellCm) =>
    columns >= 1 &&
    rows >= 1 &&
    columns <= maxGridCells &&
    rows <= maxGridCells &&
    cellCm >= 1 &&
    cellCm <= maxCellCm;

int? centimetresOf(double metres) {
  if (!metres.isFinite || metres <= 0) return null;
  final centimetres = (metres * 100).round();
  return centimetres < 1 || centimetres > maxGridCells * maxCellCm
      ? null
      : centimetres;
}

int cellsCovering(int centimetres, int cellCm) =>
    (centimetres + cellCm - 1) ~/ cellCm;

int? suggestedCellCm(int widthCm, int lengthCm) {
  int longest(int cellCm) =>
      math.max(cellsCovering(widthCm, cellCm), cellsCovering(lengthCm, cellCm));
  for (final limit in [comfortableGridCells, maxGridCells]) {
    for (final cellCm in cellPresetsCm) {
      if (longest(cellCm) <= limit) return cellCm;
    }
  }
  return null;
}

GridRect? rescaledRect(GridRect rect, int fromCellCm, int toCellCm) {
  if (fromCellCm == toCellCm) return rect;
  if (fromCellCm % toCellCm == 0) {
    final factor = fromCellCm ~/ toCellCm;
    return GridRect(
      rect.left * factor,
      rect.top * factor,
      rect.width * factor,
      rect.height * factor,
    );
  }
  if (toCellCm % fromCellCm != 0) return null;
  final factor = toCellCm ~/ fromCellCm;
  final sides = [rect.left, rect.top, rect.width, rect.height];
  if (sides.any((side) => side % factor != 0)) return null;
  return GridRect(
    rect.left ~/ factor,
    rect.top ~/ factor,
    rect.width ~/ factor,
    rect.height ~/ factor,
  );
}
