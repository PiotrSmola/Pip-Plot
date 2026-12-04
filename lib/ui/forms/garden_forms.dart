// Forms for creating a plot from its size in metres with its first
// harvest-year season, renaming and resizing a plot, and adding or renaming a
// bed on the current season's grid.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart';
import '../../data/garden_exception.dart';
import '../../data/garden_snapshot.dart';
import '../../data/grid.dart';
import '../../data/plot_size.dart';
import '../../data/providers.dart';
import '../common/localized.dart';
import '../common/measures.dart';
import '../common/sheets.dart';

class _PlotSize {
  _PlotSize(this.width, this.length, this.cellCm, {required this.cellChosen});

  String width;
  String length;
  int cellCm;
  bool cellChosen;

  static int? centimetres(String text) => switch (parseMetres(text)) {
    final metres? => centimetresOf(metres),
    null => null,
  };

  int? get columns => switch (centimetres(width)) {
    final widthCm? => cellsCovering(widthCm, cellCm),
    null => null,
  };

  int? get rows => switch (centimetres(length)) {
    final lengthCm? => cellsCovering(lengthCm, cellCm),
    null => null,
  };

  int? get suggestion => switch ((centimetres(width), centimetres(length))) {
    (final widthCm?, final lengthCm?) => suggestedCellCm(widthCm, lengthCm),
    _ => null,
  };

  bool get valid => switch ((columns, rows)) {
    (final columns?, final rows?) => validPlotSize(columns, rows, cellCm),
    _ => false,
  };

  void followSuggestion() {
    if (!cellChosen) cellCm = suggestion ?? cellCm;
  }
}

String? _sideError(BuildContext context, String? text, int cellCm) {
  final centimetres = _PlotSize.centimetres(text ?? '');
  if (centimetres == null) return context.t.metresInvalid;
  return cellsCovering(centimetres, cellCm) > maxGridCells
      ? context.t.plotTooLarge(maxGridCells)
      : null;
}

Widget _metresInput(
  BuildContext context,
  String label,
  String value,
  int cellCm,
  ValueChanged<String> onChanged,
) => TextFormField(
  initialValue: value,
  onChanged: onChanged,
  autovalidateMode: AutovalidateMode.onUserInteraction,
  decoration: InputDecoration(labelText: label),
  keyboardType: const TextInputType.numberWithOptions(decimal: true),
  validator: (text) => _sideError(context, text, cellCm),
);

List<Widget> _plotSizeFields(
  BuildContext context,
  StateSetter setState,
  _PlotSize size,
) {
  void update(void Function() change) => setState(() {
    change();
    size.followSuggestion();
  });
  final suggestion = size.suggestion;
  final cells = {...cellPresetsCm, size.cellCm}.toList()..sort();
  return [
    _metresInput(
      context,
      context.t.plotWidth,
      size.width,
      size.cellCm,
      (v) => update(() => size.width = v),
    ),
    _metresInput(
      context,
      context.t.plotLength,
      size.length,
      size.cellCm,
      (v) => update(() => size.length = v),
    ),
    choiceInput(
      context.t.gridCell,
      size.cellCm,
      {
        for (final cellCm in cells)
          cellCm: cellCm == suggestion
              ? context.t.suggestedCell(lengthLabel(context, cellCm))
              : lengthLabel(context, cellCm),
      },
      (v) => update(() {
        size
          ..cellCm = v
          ..cellChosen = true;
      }),
    ),
    Semantics(
      liveRegion: true,
      child: Text(switch ((size.columns, size.rows)) {
        (final columns?, final rows?) when size.valid => plotSummary(
          context,
          columns,
          rows,
          size.cellCm,
        ),
        _ => context.t.plotSizeHint,
      }, style: Theme.of(context).textTheme.titleSmall),
    ),
  ];
}

Future<void> showPlotForm(BuildContext context, WidgetRef ref) {
  var name = '';
  var year = DateTime.now().year.toString();
  final size = _PlotSize(
    editableMetres(context, defaultGridColumns * defaultCellCm),
    editableMetres(context, defaultGridRows * defaultCellCm),
    defaultCellCm,
    cellChosen: false,
  )..followSuggestion();
  return showFormSheet(
    context,
    context.t.newPlot,
    (context, setState) => [
      textInput(context, context.t.plotName, (v) => name = v, required: true),
      textInput(
        context,
        context.t.season,
        (v) => year = v,
        numeric: true,
        value: year,
        required: true,
      ),
      ..._plotSizeFields(context, setState, size),
    ],
    () async {
      final harvestYear = int.tryParse(year.trim());
      if (harvestYear == null) throw const FormatException('year');
      if (!size.valid) {
        throw const GardenException(GardenProblem.invalidPlotSize);
      }
      await ref
          .read(repositoryProvider)
          .addPlot(
            name,
            harvestYear,
            columns: size.columns!,
            rows: size.rows!,
            cellCm: size.cellCm,
          );
    },
  );
}

Future<void> showPlotEditForm(BuildContext context, WidgetRef ref, Plot plot) {
  var name = plot.name;
  final size = _PlotSize(
    editableMetres(context, plot.gridColumns * plot.cellCm),
    editableMetres(context, plot.gridRows * plot.cellCm),
    plot.cellCm,
    cellChosen: true,
  );
  return showFormSheet(
    context,
    context.t.editPlot,
    (context, setState) => [
      textInput(
        context,
        context.t.plotName,
        (v) => name = v,
        value: name,
        required: true,
      ),
      ..._plotSizeFields(context, setState, size),
      Text(context.t.plotResizeHint),
    ],
    () async {
      if (!size.valid) {
        throw const GardenException(GardenProblem.invalidPlotSize);
      }
      await ref
          .read(repositoryProvider)
          .updatePlot(
            plot.id,
            name: name,
            columns: size.columns!,
            rows: size.rows!,
            cellCm: size.cellCm,
          );
    },
  );
}

GridRect? firstFreeRect(
  GardenSnapshot snapshot,
  int seasonId, {
  (int, int)? size,
}) {
  final plot = snapshot.plot(snapshot.season(seasonId)?.plotId);
  if (plot == null) return null;
  final beds = snapshot.bedsOfSeason(seasonId);
  final sizes = size == null ? [(3, 2), (2, 1), (1, 1)] : [size];
  for (final (width, height) in sizes) {
    for (var y = 0; y + height <= plot.gridRows; y++) {
      for (var x = 0; x + width <= plot.gridColumns; x++) {
        final rect = GridRect(x, y, width, height);
        if (!beds.any((bed) => cellsOverlap(rect, bed.rect))) return rect;
      }
    }
  }
  return null;
}

Future<void> showBedForm(
  BuildContext context,
  WidgetRef ref,
  GardenSnapshot snapshot, {
  Bed? bed,
  GridRect? rect,
}) {
  final seasonId = bed?.seasonId ?? snapshot.selectedSeason!.id;
  final plot = snapshot.plot(snapshot.season(seasonId)?.plotId)!;
  final anchor = bed?.rect ?? rect;
  final initial = anchor ?? firstFreeRect(snapshot, seasonId);
  if (initial == null) {
    showMessage(context, context.t.occupied);
    return Future.value();
  }
  var name = bed?.name ?? '';
  var width = editableMetres(context, initial.width * plot.cellCm);
  var length = editableMetres(context, initial.height * plot.cellCm);

  GridRect? placement(int columns, int rows) {
    if (anchor == null) {
      return firstFreeRect(snapshot, seasonId, size: (columns, rows));
    }
    final resized = GridRect(anchor.left, anchor.top, columns, rows);
    return snapshot.fits(seasonId, resized, exceptBedId: bed?.id)
        ? resized
        : null;
  }

  GridRect? target() {
    final widthCm = _PlotSize.centimetres(width);
    final lengthCm = _PlotSize.centimetres(length);
    if (widthCm == null || lengthCm == null) return null;
    return placement(
      cellsCovering(widthCm, plot.cellCm),
      cellsCovering(lengthCm, plot.cellCm),
    );
  }

  return showFormSheet(
    context,
    bed == null ? context.t.addBed : context.t.editBed,
    (context, setState) => [
      textInput(
        context,
        context.t.bedName,
        (v) => name = v,
        value: name,
        required: true,
      ),
      _metresInput(
        context,
        context.t.plotWidth,
        width,
        plot.cellCm,
        (value) => setState(() => width = value),
      ),
      _metresInput(
        context,
        context.t.plotLength,
        length,
        plot.cellCm,
        (value) => setState(() => length = value),
      ),
      Text(context.t.bedGridHint(lengthLabel(context, plot.cellCm))),
      if (target() case final planned?)
        Semantics(
          liveRegion: true,
          child: Text(bedSizeLabel(context, plot, planned)),
        ),
    ],
    () async {
      final planned = target();
      if (planned == null) {
        throw const GardenException(GardenProblem.layoutOccupied);
      }
      await ref
          .read(repositoryProvider)
          .saveBed(
            seasonId: seasonId,
            name: name,
            rect: planned,
            bedId: bed?.id,
          );
    },
  );
}
