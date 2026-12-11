// Interactive grid plan of one season that pans and zooms for fields of any
// size: tap a bed to open it; in edit mode drag on empty cells to draw a bed,
// drag a bed by its label area or after a long press to move it, drag its
// corner handle to resize it, move the view with two fingers and keep cells
// large enough to touch. Off-screen beds stay reachable for TalkBack. View
// mode only pans and zooms.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/garden_database.dart';
import '../../data/garden_snapshot.dart';
import '../../data/grid.dart';
import '../common/garden_icons.dart';
import '../common/localized.dart';
import '../common/sheets.dart';

const minEditCellSize = 28.0;
const _maxZoom = 4.0;
const _minLargestCell = 64.0;
const _minLineGap = 6.0;
const _edgeZone = 32.0;
const _edgeSpeed = 6.0;
const _zoomStep = 1.5;
const _handleSize = 48.0;
const _tapTolerance = 24.0;
const _gripSize = Size(160, 72);
const _semanticPanShare = .8;

class GardenMapController {
  _GardenMapState? _state;

  void zoomIn() => _state?._zoomBy(_zoomStep);
  void zoomOut() => _state?._zoomBy(1 / _zoomStep);
  void fit() => _state?._fit();
}

class GardenMap extends StatefulWidget {
  const GardenMap({
    required this.snapshot,
    required this.labelOf,
    required this.editing,
    required this.onBedTap,
    required this.onDraw,
    required this.onMove,
    this.controller,
    super.key,
  });

  final GardenSnapshot snapshot;
  final String Function(Bed bed) labelOf;
  final bool editing;
  final ValueChanged<Bed> onBedTap;
  final ValueChanged<GridRect> onDraw;
  final void Function(Bed bed, GridRect rect) onMove;
  final GardenMapController? controller;

  @override
  State<GardenMap> createState() => _GardenMapState();
}

enum _Gesture { none, edit, navigate }

class _MapScaleRecognizer extends ScaleGestureRecognizer {
  _MapScaleRecognizer(this.claims);

  final bool Function() claims;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    if (claims()) resolvePointer(event.pointer, GestureDisposition.accepted);
  }
}

class _GardenMapState extends State<GardenMap>
    with SingleTickerProviderStateMixin {
  late final Ticker _edgePan = createTicker((_) => _panAtEdge());

  Size _viewport = Size.zero;
  double _cell = 0;
  Offset _offset = Offset.zero;
  bool _untouched = true;

  int _pointers = 0;
  bool _multiTouch = false;
  bool _claimed = false;
  _Gesture _gesture = _Gesture.none;
  Offset _downAt = Offset.zero;
  Offset _lastFocal = Offset.zero;
  bool _moved = false;
  double _gestureCell = 0;
  Offset _gestureOffset = Offset.zero;
  Offset _gestureFocal = Offset.zero;

  math.Point<int>? _start;
  Bed? _moving;
  bool _resizing = false;
  bool _pendingMove = false;
  Timer? _hold;
  GridRect? _preview;

  List<Bed> get _beds => widget.snapshot.currentBeds;
  int get _seasonId => widget.snapshot.selectedSeason!.id;
  Plot get _plot => widget.snapshot.selectedPlot!;
  int get _columns => _plot.gridColumns;
  int get _rows => _plot.gridRows;

  double get _fitCell =>
      math.min(_viewport.width / _columns, _viewport.height / _rows);
  double get _minCell =>
      widget.editing ? math.max(_fitCell, minEditCellSize) : _fitCell;
  double get _maxCell =>
      math.max(_minCell, math.max(_fitCell * _maxZoom, _minLargestCell));
  bool get _claimsGestures => widget.editing || _cell > _fitCell + .01;

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
  }

  @override
  void didUpdateWidget(GardenMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller?._state == this) {
        oldWidget.controller!._state = null;
      }
      widget.controller?._state = this;
    }
    if (oldWidget.editing != widget.editing) {
      _cancelEdit();
      _gesture = _Gesture.none;
      if (!widget.editing) _untouched = true;
    }
    final oldPlot = oldWidget.snapshot.selectedPlot;
    if (oldPlot?.gridColumns != _columns || oldPlot?.gridRows != _rows) {
      _untouched = true;
    }
  }

  @override
  void dispose() {
    if (widget.controller?._state == this) widget.controller!._state = null;
    _hold?.cancel();
    _edgePan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = box.maxWidth;
      final maxHeight = box.hasBoundedHeight
          ? box.maxHeight
          : MediaQuery.sizeOf(context).height * .62;
      final natural = width * _rows / _columns;
      final wanted = widget.editing
          ? math.max(natural, _rows * minEditCellSize)
          : natural;
      final height = box.constrainHeight(
        wanted.clamp(math.min(width * .6, maxHeight), maxHeight),
      );
      _layout(Size(width, height));
      return SizedBox(
        width: width,
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Listener(
            onPointerDown: _pointerDown,
            onPointerUp: _pointerUp,
            onPointerCancel: _pointerUp,
            child: RawGestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              gestures: {
                TapGestureRecognizer:
                    GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                      TapGestureRecognizer.new,
                      (recognizer) =>
                          recognizer.onTapUp = (details) =>
                              _tapAt(details.localPosition),
                    ),
                _MapScaleRecognizer:
                    GestureRecognizerFactoryWithHandlers<_MapScaleRecognizer>(
                      () => _MapScaleRecognizer(() => _claimsGestures),
                      (recognizer) => recognizer
                        ..onStart = _scaleStart
                        ..onUpdate = _scaleUpdate
                        ..onEnd = (_) => _scaleEnd(context),
                    ),
              },
              child: Semantics(
                container: true,
                onScrollLeft: _offset.dx + _columns * _cell > _viewport.width
                    ? () => _panBy(
                        Offset(-_viewport.width * _semanticPanShare, 0),
                      )
                    : null,
                onScrollRight: _offset.dx < 0
                    ? () =>
                          _panBy(Offset(_viewport.width * _semanticPanShare, 0))
                    : null,
                onScrollUp: _offset.dy + _rows * _cell > _viewport.height
                    ? () => _panBy(
                        Offset(0, -_viewport.height * _semanticPanShare),
                      )
                    : null,
                onScrollDown: _offset.dy < 0
                    ? () => _panBy(
                        Offset(0, _viewport.height * _semanticPanShare),
                      )
                    : null,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: GridPainter(
                          dark: Theme.of(context).brightness == Brightness.dark,
                          columns: _columns,
                          rows: _rows,
                          cell: _cell,
                          origin: _offset,
                        ),
                      ),
                    ),
                    for (final bed in _beds)
                      if (_visible(bed.rect))
                        _bedTile(bed)
                      else
                        _bedSemantics(bed),
                    if (_preview case final preview?) _previewTile(preview),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  void _layout(Size size) {
    if (_cell == 0 || _untouched) {
      _viewport = size;
      _reset();
      if (widget.editing) _untouched = false;
      return;
    }
    final center = _toScene(_viewport.center(Offset.zero));
    _viewport = size;
    _cell = _cell.clamp(_minCell, _maxCell);
    _offset = size.center(Offset.zero) - center * _cell;
    _clampOffset();
  }

  void _reset() {
    _cell = _minCell;
    final beds = _beds;
    final focus = beds.isEmpty
        ? Offset.zero
        : Offset(
            beds.map((bed) => bed.x).reduce(math.min).toDouble(),
            beds.map((bed) => bed.y).reduce(math.min).toDouble(),
          );
    _offset = Offset(_cell, _cell) - focus * _cell;
    _clampOffset();
  }

  void _clampOffset() {
    double axis(double offset, double content, double view) => content <= view
        ? (view - content) / 2
        : offset.clamp(view - content, 0);
    _offset = Offset(
      axis(_offset.dx, _columns * _cell, _viewport.width),
      axis(_offset.dy, _rows * _cell, _viewport.height),
    );
  }

  Offset _toScene(Offset position) => (position - _offset) / _cell;

  void _zoomBy(double factor) => setState(() {
    final center = _viewport.center(Offset.zero);
    final scene = _toScene(center);
    _cell = (_cell * factor).clamp(_minCell, _maxCell);
    _offset = center - scene * _cell;
    _clampOffset();
    _untouched = false;
  });

  void _fit() => setState(() => _untouched = true);

  void _panBy(Offset delta) => setState(() {
    _offset += delta;
    _clampOffset();
    _untouched = false;
  });

  bool _visible(GridRect rect) =>
      _offset.dx + (rect.left + rect.width) * _cell > 0 &&
      _offset.dy + (rect.top + rect.height) * _cell > 0 &&
      _offset.dx + rect.left * _cell < _viewport.width &&
      _offset.dy + rect.top * _cell < _viewport.height;

  math.Point<int> _cellAt(Offset position) {
    final scene = _toScene(position);
    return math.Point(
      scene.dx.floor().clamp(0, _columns - 1),
      scene.dy.floor().clamp(0, _rows - 1),
    );
  }

  Bed? _bedAt(Offset position) {
    final scene = _toScene(position);
    if (scene.dx < 0 ||
        scene.dy < 0 ||
        scene.dx >= _columns ||
        scene.dy >= _rows) {
      return null;
    }
    final point = _cellAt(position);
    return _beds
        .where(
          (bed) =>
              point.x >= bed.x &&
              point.y >= bed.y &&
              point.x < bed.x + bed.width &&
              point.y < bed.y + bed.height,
        )
        .firstOrNull;
  }

  Bed? _bedNear(Offset position) {
    if (_bedAt(position) case final bed?) return bed;
    double distance(Bed bed) {
      final box = _screenRect(bed.rect, 0);
      return Offset(
        math.max(0, math.max(box.left - position.dx, position.dx - box.right)),
        math.max(0, math.max(box.top - position.dy, position.dy - box.bottom)),
      ).distance;
    }

    final near = _beds.where((bed) => distance(bed) <= _tapTolerance).toList()
      ..sort((a, b) => distance(a).compareTo(distance(b)));
    return near.firstOrNull;
  }

  Offset _cornerOf(Bed bed) =>
      _offset +
      Offset((bed.x + bed.width).toDouble(), (bed.y + bed.height).toDouble()) *
          _cell;

  Rect _handleOf(Bed bed) {
    final inside = (math.min(bed.width, bed.height) * _cell * .35).clamp(
      12.0,
      _handleSize / 2,
    );
    final corner = _cornerOf(bed);
    return Rect.fromLTWH(
      corner.dx - inside,
      corner.dy - inside,
      _handleSize,
      _handleSize,
    );
  }

  Bed? _handleAt(Offset position) {
    double distance(Bed bed) => (_cornerOf(bed) - position).distanceSquared;
    final hits =
        _beds.where((bed) => _handleOf(bed).contains(position)).toList()
          ..sort((a, b) => distance(a).compareTo(distance(b)));
    return hits.firstOrNull;
  }

  Rect _gripOf(Bed bed) {
    final shown = _screenRect(bed.rect, 0).intersect(Offset.zero & _viewport);
    return Rect.fromCenter(
      center: shown.center,
      width: math.min(shown.width, _gripSize.width),
      height: math.min(shown.height, _gripSize.height),
    );
  }

  void _tapAt(Offset position) {
    if (_bedNear(position) case final bed?) widget.onBedTap(bed);
  }

  void _pointerDown(PointerDownEvent event) {
    if (_pointers == 0) {
      _multiTouch = false;
      _claimed = _claimsGestures;
    }
    _pointers++;
    if (_pointers > 1) {
      _multiTouch = true;
      setState(_cancelEdit);
    }
  }

  void _pointerUp(PointerEvent event) => _pointers = math.max(0, _pointers - 1);

  void _scaleStart(ScaleStartDetails details) {
    _lastFocal = details.localFocalPoint;
    if (widget.editing && details.pointerCount == 1 && !_multiTouch) {
      _gesture = _Gesture.edit;
      _beginEdit(details.localFocalPoint);
      return;
    }
    _gesture = _Gesture.navigate;
    _downAt = details.localFocalPoint;
    _moved = details.pointerCount > 1;
    _gestureCell = _cell;
    _gestureOffset = _offset;
    _gestureFocal = details.localFocalPoint;
  }

  void _scaleUpdate(ScaleUpdateDetails details) {
    _lastFocal = details.localFocalPoint;
    final travelled = (details.localFocalPoint - _downAt).distance;
    if (_gesture == _Gesture.edit) {
      if (!_moved && travelled < kTouchSlop) return;
      if (!_pendingMove) {
        _moved = true;
        _updateEdit(details.localFocalPoint);
        if (!_edgePan.isActive) _edgePan.start();
        return;
      }
      _cancelEdit();
      _gesture = _Gesture.navigate;
      _gestureCell = _cell;
      _gestureOffset = _offset;
      _gestureFocal = _downAt;
    }
    if (_gesture != _Gesture.navigate) return;
    if (travelled >= kTouchSlop || details.pointerCount > 1) _moved = true;
    final scene = (_gestureFocal - _gestureOffset) / _gestureCell;
    final cell = (_gestureCell * details.scale).clamp(_minCell, _maxCell);
    final before = (_cell, _offset);
    setState(() {
      _cell = cell;
      _offset = details.localFocalPoint - scene * cell;
      _clampOffset();
      if ((_cell, _offset) != before) _untouched = false;
    });
  }

  void _scaleEnd(BuildContext context) {
    final gesture = _gesture;
    _gesture = _Gesture.none;
    _edgePan.stop();
    if (gesture == _Gesture.edit) {
      if (_multiTouch) {
        setState(_cancelEdit);
      } else if (_moved) {
        _endEdit(context);
      } else if (_preview != null) {
        setState(_cancelEdit);
      } else {
        setState(_cancelEdit);
        _tapAt(_downAt);
      }
    } else if (gesture == _Gesture.navigate &&
        _claimed &&
        !_moved &&
        !_multiTouch) {
      _tapAt(_downAt);
    }
  }

  void _beginEdit(Offset position) {
    _cancelEdit();
    _downAt = position;
    _moved = false;
    _start = _cellAt(position);
    if (_handleAt(position) case final bed?) {
      _moving = bed;
      _resizing = true;
      return;
    }
    final bed = _bedAt(position);
    _moving = bed;
    if (bed == null || _gripOf(bed).contains(position)) return;
    _pendingMove = true;
    _hold = Timer(kLongPressTimeout, () {
      if (!_pendingMove || _moved || _gesture != _Gesture.edit) return;
      HapticFeedback.selectionClick();
      setState(() {
        _pendingMove = false;
        _preview = bed.rect;
      });
    });
  }

  void _updateEdit(Offset position) {
    final start = _start;
    if (start == null) return;
    final current = _cellAt(position);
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

  void _panAtEdge() {
    if (_gesture != _Gesture.edit || !_moved) {
      _edgePan.stop();
      return;
    }
    double speed(double position, double extent) => position < _edgeZone
        ? -_edgeSpeed
        : position > extent - _edgeZone
        ? _edgeSpeed
        : 0;
    final velocity = Offset(
      speed(_lastFocal.dx, _viewport.width),
      speed(_lastFocal.dy, _viewport.height),
    );
    if (velocity == Offset.zero) return;
    final before = _offset;
    _offset -= velocity;
    _clampOffset();
    if (_offset == before) return;
    _untouched = false;
    _updateEdit(_lastFocal);
  }

  void _cancelEdit() {
    _preview = null;
    _start = null;
    _moving = null;
    _resizing = false;
    _pendingMove = false;
    _hold?.cancel();
    _edgePan.stop();
  }

  void _endEdit(BuildContext context) {
    final preview = _preview;
    final bed = _moving;
    setState(_cancelEdit);
    if (preview == null || preview == bed?.rect) return;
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

  Rect _screenRect(GridRect rect, double inset) => Rect.fromLTWH(
    _offset.dx + rect.left * _cell + inset,
    _offset.dy + rect.top * _cell + inset,
    math.max(0, rect.width * _cell - 2 * inset),
    math.max(0, rect.height * _cell - 2 * inset),
  );

  Widget _bedTile(Bed bed) {
    final label = widget.labelOf(bed);
    final box = _screenRect(bed.rect, math.min(1.5, _cell * .15));
    final shown = box.intersect(Offset.zero & _viewport);
    final planting = widget.snapshot.activePlanting(bed.id);
    final labelHeight = MediaQuery.textScalerOf(context).scale(12) * 1.25;
    final labelFits = shown.width >= 28 && shown.height >= labelHeight + 4;
    final tall = shown.height >= labelHeight * 2 + 46 && shown.width >= 58;
    final labelLines =
        ((shown.height - (tall && planting != null ? 44 : 4)) / labelHeight)
            .floor()
            .clamp(1, 3);
    final showCrop =
        planting != null &&
        shown.height >= 26 &&
        (tall || (labelFits ? shown.width >= 96 : shown.width >= 28));
    final radius = math.min(10.0, _cell / 2.5);
    final swatch = bedColors[bed.placeId % bedColors.length];
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final color = dark ? Color.lerp(scheme.surface, swatch, .29)! : swatch;
    final labelInk = scheme.onSurface;
    return Positioned.fromRect(
      rect: box,
      child: Semantics(
        button: true,
        label: label,
        onTap: () => widget.onBedTap(bed),
        child: ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  dark
                      ? Color.lerp(color, swatch, .065)!
                      : Color.lerp(color, paper, .24)!,
                  color,
                ],
              ),
              border: Border.all(
                color: dark
                    ? swatch.withValues(alpha: .62)
                    : ink.withValues(alpha: .39),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x28273117),
                  blurRadius: 2,
                  offset: Offset(0, 1.8),
                ),
              ],
            ),
            child: Stack(
              children: [
                if (planting != null && shown.shortestSide > 18)
                  Positioned.fill(
                    child: CustomPaint(painter: _Furrows(radius)),
                  ),
                if (labelFits || showCrop)
                  Positioned.fromRect(
                    rect: shown.shift(-box.topLeft),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Flex(
                          direction: tall ? Axis.vertical : Axis.horizontal,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (showCrop) ...[
                              CropIcon(planting.cropId, size: tall ? 36 : 24),
                              if (labelFits)
                                const SizedBox.square(dimension: 4),
                            ],
                            if (labelFits)
                              Flexible(
                                child: Text(
                                  label,
                                  maxLines: labelLines,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    height: 1.19,
                                    fontSize: 12,
                                    color: labelInk,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (widget.editing && shown.width >= 28 && shown.height >= 16)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Icon(Icons.south_east, size: 12, color: labelInk),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bedSemantics(Bed bed) {
    final box = _screenRect(bed.rect, 0);
    final left = box.left.clamp(0.0, _viewport.width - 1);
    final top = box.top.clamp(0.0, _viewport.height - 1);
    return Positioned.fromRect(
      rect: Rect.fromLTRB(
        left,
        top,
        box.right.clamp(left + 1, _viewport.width),
        box.bottom.clamp(top + 1, _viewport.height),
      ),
      child: Semantics(
        container: true,
        button: true,
        label: widget.labelOf(bed),
        onTap: () => widget.onBedTap(bed),
        child: const SizedBox.expand(),
      ),
    );
  }

  Widget _previewTile(GridRect preview) {
    final fits = widget.snapshot.fits(
      _seasonId,
      preview,
      exceptBedId: _moving?.id,
    );
    final colors = Theme.of(context).colorScheme;
    final color = fits ? colors.primary : colors.error;
    return Positioned.fromRect(
      rect: _screenRect(preview, 0),
      child: Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: .2),
          border: Border.all(color: color, width: 2),
        ),
      ),
    );
  }
}

class _Furrows extends CustomPainter {
  const _Furrows(this.radius);
  final double radius;
  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    final visible = canvas.getLocalClipBounds().intersect(area);
    if (visible.isEmpty) return;
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(area.deflate(1), Radius.circular(radius)),
    );
    final rows = Path();
    final offset = (visible.left + visible.top * .56);
    final end = visible.right + visible.bottom * .56;
    for (var x = offset - offset % 16; x < end + 16; x += 16) {
      rows
        ..moveTo(x - visible.top * .56, visible.top)
        ..lineTo(x - visible.bottom * .56, visible.bottom);
    }
    canvas.drawPath(
      rows,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = const Color(0x103e4a18),
    );
    canvas.translate(3, 0);
    canvas.drawPath(
      rows,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x55fffad9),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Furrows oldDelegate) => oldDelegate.radius != radius;
}

class GridPainter extends CustomPainter {
  const GridPainter({
    required this.dark,
    required this.columns,
    required this.rows,
    required this.cell,
    required this.origin,
  });

  final int columns;
  final int rows;
  final double cell;
  final Offset origin;

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final minor = Paint()
      ..color = dark ? const Color(0xff304840) : const Color(0xffdfe2d1)
      ..strokeWidth = .8;
    final fifth = Paint()
      ..color = dark ? const Color(0xff435e52) : const Color(0xffc7cfb6)
      ..strokeWidth = 1;
    final tenth = Paint()
      ..color = dark ? const Color(0xff597962) : const Color(0xffa5ae8e)
      ..strokeWidth = 1.2;
    Paint? penFor(int index) {
      if (index % 10 == 0 && cell * 10 >= _minLineGap) return tenth;
      if (index % 5 == 0 && cell * 5 >= _minLineGap) return fifth;
      return cell >= _minLineGap ? minor : null;
    }

    canvas.drawColor(
      dark ? const Color(0xff0f1e1b) : const Color(0xffe6e5d3),
      BlendMode.src,
    );
    if (cell <= 0) return;
    final plot = Rect.fromLTWH(
      origin.dx,
      origin.dy,
      columns * cell,
      rows * cell,
    );
    canvas.drawRect(
      plot,
      Paint()..color = dark ? const Color(0xff1d312a) : const Color(0xfff8f6e8),
    );
    final visible = plot.intersect(Offset.zero & size);
    if (visible.isEmpty) return;
    final left = ((visible.left - origin.dx) / cell).floor();
    final right = ((visible.right - origin.dx) / cell).ceil();
    for (var i = math.max(0, left); i <= math.min(columns, right); i++) {
      final pen = penFor(i);
      if (pen == null) continue;
      final x = origin.dx + i * cell;
      canvas.drawLine(Offset(x, visible.top), Offset(x, visible.bottom), pen);
    }
    final top = ((visible.top - origin.dy) / cell).floor();
    final bottom = ((visible.bottom - origin.dy) / cell).ceil();
    for (var i = math.max(0, top); i <= math.min(rows, bottom); i++) {
      final pen = penFor(i);
      if (pen == null) continue;
      final y = origin.dy + i * cell;
      canvas.drawLine(Offset(visible.left, y), Offset(visible.right, y), pen);
    }
    canvas.drawRect(
      plot,
      Paint()
        ..color = tenth.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(GridPainter oldDelegate) =>
      oldDelegate.dark != dark ||
      oldDelegate.columns != columns ||
      oldDelegate.rows != rows ||
      oldDelegate.cell != cell ||
      oldDelegate.origin != origin;
}
