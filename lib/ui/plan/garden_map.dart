// Interactive grid plan of one season: tap a bed to open it; in edit mode
// drag on empty cells to draw a bed, drag a bed to move it or its corner to
// resize it. View mode only pans and zooms.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/garden_database.dart';
import '../../data/garden_snapshot.dart';
import '../../data/grid.dart';
import '../common/crop_icons.dart';
import '../common/localized.dart';
import '../common/sheets.dart';

class GardenMap extends StatefulWidget {
  const GardenMap({
    required this.snapshot,
    required this.labelOf,
    required this.editing,
    required this.onBedTap,
    required this.onDraw,
    required this.onMove,
    super.key,
  });

  final GardenSnapshot snapshot;
  final String Function(Bed bed) labelOf;
  final bool editing;
  final ValueChanged<Bed> onBedTap;
  final ValueChanged<GridRect> onDraw;
  final void Function(Bed bed, GridRect rect) onMove;

  @override
  State<GardenMap> createState() => _GardenMapState();
}

class _GardenMapState extends State<GardenMap> {
  math.Point<int>? _start;
  Bed? _moving;
  bool _resizing = false;
  GridRect? _preview;

  List<Bed> get _beds => widget.snapshot.currentBeds;
  int get _seasonId => widget.snapshot.selectedSeason!.id;
  Plot get _plot => widget.snapshot.selectedPlot!;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: _plot.gridColumns / _plot.gridRows,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: LayoutBuilder(
        builder: (context, box) {
          final cell = box.maxWidth / _plot.gridColumns;
          final surface = GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) {
              final bed = _bedAt(_cellAt(details.localPosition, cell));
              if (bed != null) widget.onBedTap(bed);
            },
            onPanDown: widget.editing
                ? (details) => _beginDrag(details.localPosition, cell)
                : null,
            onPanStart: widget.editing
                ? (details) => _updateDrag(details.localPosition, cell)
                : null,
            onPanUpdate: widget.editing
                ? (details) => _updateDrag(details.localPosition, cell)
                : null,
            onPanCancel: widget.editing
                ? () => setState(() => _preview = null)
                : null,
            onPanEnd: widget.editing ? (_) => _endDrag(context) : null,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: GridPainter(_plot.gridColumns, _plot.gridRows),
                  ),
                ),
                for (final bed in _beds) _bedTile(context, bed, cell),
                if (_preview case final preview?) _previewTile(preview, cell),
              ],
            ),
          );
          return widget.editing
              ? surface
              : InteractiveViewer(maxScale: 4, child: surface);
        },
      ),
    ),
  );

  math.Point<int> _cellAt(Offset position, double cell) => math.Point(
    (position.dx / cell).floor().clamp(0, _plot.gridColumns - 1),
    (position.dy / cell).floor().clamp(0, _plot.gridRows - 1),
  );

  Bed? _bedAt(math.Point<int> point) => _beds
      .where(
        (bed) =>
            point.x >= bed.x &&
            point.y >= bed.y &&
            point.x < bed.x + bed.width &&
            point.y < bed.y + bed.height,
      )
      .firstOrNull;

  void _beginDrag(Offset position, double cell) {
    final start = _cellAt(position, cell);
    final bed = _bedAt(start);
    _start = start;
    _moving = bed;
    _resizing =
        bed != null &&
        position.dx > (bed.x + bed.width) * cell - 12 &&
        position.dy > (bed.y + bed.height) * cell - 12;
  }

  void _updateDrag(Offset position, double cell) {
    final start = _start!;
    final current = _cellAt(position, cell);
    final bed = _moving;
    setState(() {
      if (bed == null) {
        _preview = GridRect(
          math.min(start.x, current.x),
          math.min(start.y, current.y),
          (start.x - current.x).abs() + 1,
          (start.y - current.y).abs() + 1,
        );
      } else if (_resizing) {
        _preview = GridRect(
          bed.x,
          bed.y,
          math.max(1, current.x - bed.x + 1),
          math.max(1, current.y - bed.y + 1),
        );
      } else {
        _preview = GridRect(
          bed.x + current.x - start.x,
          bed.y + current.y - start.y,
          bed.width,
          bed.height,
        );
      }
    });
  }

  void _endDrag(BuildContext context) {
    final preview = _preview;
    final bed = _moving;
    setState(() => _preview = null);
    if (preview == null) return;
    if (!widget.snapshot.fits(_seasonId, preview, exceptBedId: bed?.id)) {
      showMessage(context, context.t.occupied);
      return;
    }
    if (bed == null) {
      widget.onDraw(preview);
    } else {
      widget.onMove(bed, preview);
    }
  }

  Widget _bedTile(BuildContext context, Bed bed, double cell) {
    final label = widget.labelOf(bed);
    final width = bed.width * cell - 3;
    final height = bed.height * cell - 3;
    final planting = widget.snapshot.activePlanting(bed.id);
    final wide = width >= height * 1.8;
    final iconSize = math.min(36.0, wide ? height * .55 : width * .42);
    final showIcon =
        planting != null &&
        iconSize >= 20 &&
        (wide ? width >= 96 : height >= 64);
    return Positioned(
      left: bed.x * cell + 1.5,
      top: bed.y * cell + 1.5,
      width: width,
      height: height,
      child: Semantics(
        button: true,
        label: label,
        onTap: () => widget.onBedTap(bed),
        child: ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: bedColors[bed.placeId % bedColors.length],
              border: Border.all(color: moss.withValues(alpha: .55)),
            ),
            child: Stack(
              children: [
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Flex(
                      direction: wide ? Axis.horizontal : Axis.vertical,
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        if (showIcon) CropIcon(planting.cropId, size: iconSize),
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (widget.editing)
                  const Positioned(
                    right: 0,
                    bottom: 0,
                    child: Icon(Icons.south_east, size: 12),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _previewTile(GridRect preview, double cell) {
    final fits = widget.snapshot.fits(
      _seasonId,
      preview,
      exceptBedId: _moving?.id,
    );
    final color = fits ? moss : Colors.red;
    return Positioned(
      left: preview.left * cell,
      top: preview.top * cell,
      width: preview.width * cell,
      height: preview.height * cell,
      child: Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: .2),
          border: Border.all(color: color, width: 2),
        ),
      ),
    );
  }
}

class GridPainter extends CustomPainter {
  const GridPainter(this.columns, this.rows);

  final int columns;
  final int rows;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xfff0f0df), BlendMode.src);
    final pen = Paint()
      ..color = const Color(0xffd5dac5)
      ..strokeWidth = .8;
    for (var i = 0; i <= columns; i++) {
      final x = i * size.width / columns;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), pen);
    }
    for (var i = 0; i <= rows; i++) {
      final y = i * size.height / rows;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), pen);
    }
  }

  @override
  bool shouldRepaint(GridPainter oldDelegate) =>
      oldDelegate.columns != columns || oldDelegate.rows != rows;
}
