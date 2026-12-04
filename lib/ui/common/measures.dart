// Real-world sizes for plots and beds: grid cells converted to metres and
// square metres or hectares, formatted with the active language's decimal
// separator, plus parsing of metre values typed with a comma or a dot.
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart';
import '../../data/grid.dart';
import 'localized.dart';

const _squareMetresPerHectare = 10000;

String _number(BuildContext context, double value) =>
    (NumberFormat.decimalPattern(
      context.lang,
    )..maximumFractionDigits = 2).format(value);

String editableMetres(BuildContext context, int centimetres) =>
    NumberFormat('0.##', context.lang).format(centimetres / 100);

double? parseMetres(String text) {
  final normalized = text.trim().replaceAll(',', '.');
  return RegExp(r'^\d+([.]\d+)?$').hasMatch(normalized)
      ? double.parse(normalized)
      : null;
}

String lengthLabel(BuildContext context, int centimetres) => centimetres < 100
    ? context.t.lengthCentimetres(_number(context, centimetres.toDouble()))
    : context.t.lengthMetres(_number(context, centimetres / 100));

String sizeLabel(BuildContext context, int widthCm, int lengthCm) =>
    context.t.sizeMetres(
      _number(context, widthCm / 100),
      _number(context, lengthCm / 100),
    );

String areaLabel(BuildContext context, int widthCm, int lengthCm) {
  final squareMetres = widthCm * lengthCm / 10000;
  return squareMetres < _squareMetresPerHectare
      ? context.t.areaSquareMetres(_number(context, squareMetres))
      : context.t.areaHectares(
          _number(context, squareMetres / _squareMetresPerHectare),
        );
}

String sizeAndAreaLabel(BuildContext context, int widthCm, int lengthCm) =>
    context.t.sizeAndArea(
      sizeLabel(context, widthCm, lengthCm),
      areaLabel(context, widthCm, lengthCm),
    );

String bedSizeLabel(BuildContext context, Plot plot, GridRect rect) =>
    sizeAndAreaLabel(
      context,
      rect.width * plot.cellCm,
      rect.height * plot.cellCm,
    );

String plotSizeLabel(BuildContext context, Plot plot) => sizeAndAreaLabel(
  context,
  plot.gridColumns * plot.cellCm,
  plot.gridRows * plot.cellCm,
);

String plotSummary(BuildContext context, int columns, int rows, int cellCm) =>
    context.t.plotSummary(
      columns,
      rows,
      lengthLabel(context, cellCm),
      sizeLabel(context, columns * cellCm, rows * cellCm),
      areaLabel(context, columns * cellCm, rows * cellCm),
    );
