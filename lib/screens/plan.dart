import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/garden.dart';
import '../data/providers.dart';
import 'forms.dart';

const colors = [
  Color(0xffc7cfaa),
  Color(0xffdfbf86),
  Color(0xffdba998),
  Color(0xffa9c5b0),
];

class GardenPlan extends ConsumerStatefulWidget {
  const GardenPlan(this.s, this.guide, {super.key});
  final GardenState s;
  final Guide guide;
  @override
  ConsumerState<GardenPlan> createState() => _GardenPlanState();
}

class _GardenPlanState extends ConsumerState<GardenPlan> {
  bool list = false, editing = false;
  @override
  Widget build(BuildContext context) {
    final s = widget.s, g = widget.guide, c = context;
    if (s.plot == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ClipRRect(
            borderRadius: BorderRadius.all(Radius.circular(18)),
            child: AspectRatio(
              aspectRatio: 1.9,
              child: CustomPaint(painter: GardenIllustration()),
            ),
          ),
          const SizedBox(height: 24),
          Text(c.t.welcome, style: Theme.of(c).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(c.t.welcomeText),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () => plotForm(c, ref),
            icon: const Icon(Icons.add),
            label: Text(c.t.newPlot),
          ),
        ],
      );
    }
    final toggle = SegmentedButton<bool>(
      segments: [
        ButtonSegment(
          value: false,
          icon: const Icon(Icons.grid_view_outlined),
          label: Text(c.t.map),
        ),
        ButtonSegment(
          value: true,
          icon: const Icon(Icons.format_list_bulleted),
          label: Text(c.t.list),
        ),
      ],
      showSelectedIcon: false,
      selected: {list},
      onSelectionChanged: (v) => setState(() {
        list = v.first;
        editing = false;
      }),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            toggle,
            if (!list)
              TextButton.icon(
                icon: Icon(editing ? Icons.check : Icons.edit_outlined),
                label: Text(editing ? c.t.done : c.t.edit),
                onPressed: () => setState(() => editing = !editing),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (editing)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(c.t.editHint),
          ),
        if (!list)
          GardenMap(
            key: ValueKey((s.season!['id'], editing)),
            state: s,
            guide: g,
            editing: editing,
            onBed: (b) => _detail(c, b),
            onDraw: (r) => bedForm(
              c,
              ref,
              s,
              x: r.left,
              y: r.top,
              w: r.width,
              h: r.height,
            ),
            onMove: (b, r) async {
              try {
                await ref
                    .read(databaseProvider)
                    .saveBed(
                      b['season'],
                      b['name'],
                      r.left,
                      r.top,
                      r.width,
                      r.height,
                      id: b['id'],
                    );
                ref.invalidate(gardenProvider);
              } catch (_) {
                if (c.mounted) message(c, c.t.occupied);
              }
            },
          ),
        if (list)
          for (final b in s.beds)
            Card(
              child: ListTile(
                leading: Icon(
                  Icons.grass,
                  color: colors[(b['place'] as int) % 4].withValues(alpha: 1),
                ),
                title: Text(b['name']),
                subtitle: Text(
                  s.active(b['id']) == null
                      ? c.t.empty
                      : g.plant(s.active(b['id'])!, c.lang),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _detail(c, b),
              ),
            ),
        if (s.beds.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(c.t.emptyBeds),
          ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => bedForm(c, ref, s),
          icon: const Icon(Icons.add),
          label: Text(c.t.addBed),
        ),
      ],
    );
  }

  Future<void> _detail(BuildContext c, Entry b) async {
    final s = widget.s, g = widget.guide, active = s.active(b['id']);
    final allBeds = s
        .where('beds', 'place', b['place'])
        .map((r) => r['id'])
        .toSet();
    final history =
        s.all('plants').where((p) => allBeds.contains(p['bed'])).toList()
          ..sort((a, b) => (b['start'] as String).compareTo(a['start']));
    final jobs =
        s
            .where('targets', 'bed', b['id'])
            .map((t) => s.byId('jobs', t['job'])!)
            .toList()
          ..sort((a, b) => (b['day'] as String).compareTo(a['day']));
    await sheet(
      c,
      b['name'],
      Builder(
        builder: (ctx) {
          void open(VoidCallback f) {
            Navigator.pop(ctx);
            f();
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                active == null
                    ? c.t.empty
                    : [
                        g.plant(active, c.lang),
                        if (active['variety'] != '') active['variety'],
                      ].join(' · '),
                style: Theme.of(c).textTheme.titleLarge,
              ),
              if (active != null)
                Text('${c.t.sown} · ${c.dateLabel(active['start'])}'),
              const SizedBox(height: 12),
              if (active == null)
                FilledButton.icon(
                  onPressed: () => open(() => sowForm(c, ref, s, g, bed: b)),
                  icon: const Icon(Icons.eco_outlined),
                  label: Text(c.t.addPlant),
                ),
              if (active != null)
                FilledButton.icon(
                  onPressed: () => open(
                    () => harvestForm(c, ref, s, g, plant: active['id']),
                  ),
                  icon: const Icon(Icons.shopping_basket_outlined),
                  label: Text(c.t.addHarvest),
                ),
              OutlinedButton(
                onPressed: () => open(() => jobForm(c, ref, s, bed: b['id'])),
                child: Text(c.t.addJob),
              ),
              if (active != null)
                TextButton(
                  onPressed: () => open(() => finishForm(c, ref, active['id'])),
                  child: Text(c.t.finish),
                ),
              if (jobs.isNotEmpty) ...[
                const Divider(),
                Text(c.t.recent, style: Theme.of(c).textTheme.titleMedium),
                for (final j in jobs.take(3))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(jobName(j['kind'], c.t)),
                    subtitle: Text(
                      [
                        c.dateLabel(j['day']),
                        if (j['note'] != '') j['note'],
                      ].join(' · '),
                    ),
                  ),
              ],
              if (history.isNotEmpty) ...[
                const Divider(),
                Text(c.t.history, style: Theme.of(c).textTheme.titleMedium),
                for (final p in history)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      [
                        g.plant(p, c.lang),
                        if (p['variety'] != '') p['variety'],
                      ].join(' · '),
                    ),
                    subtitle: Text(
                      [
                        c.dateLabel(p['start']),
                        if (p['end'] != null) c.dateLabel(p['end']),
                      ].join(' → '),
                    ),
                  ),
              ],
              TextButton(
                onPressed: () => open(() => bedForm(c, ref, s, bed: b)),
                child: Text(c.t.rename),
              ),
              if (jobs.isEmpty && s.where('plants', 'bed', b['id']).isEmpty)
                TextButton(
                  onPressed: () async {
                    if (!await confirm(ctx, c.t.removeBed, c.t.remove) ||
                        !ctx.mounted) {
                      return;
                    }
                    await ref.read(databaseProvider).removeBed(b['id']);
                    ref.invalidate(gardenProvider);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: Text(c.t.removeBed),
                ),
            ],
          );
        },
      ),
    );
  }
}

typedef Cells = math.Rectangle<int>;

class GardenMap extends StatefulWidget {
  const GardenMap({
    required this.state,
    required this.guide,
    required this.editing,
    required this.onBed,
    required this.onDraw,
    required this.onMove,
    super.key,
  });
  final GardenState state;
  final Guide guide;
  final bool editing;
  final ValueChanged<Entry> onBed;
  final ValueChanged<Cells> onDraw;
  final void Function(Entry, Cells) onMove;
  @override
  State<GardenMap> createState() => _GardenMapState();
}

class _GardenMapState extends State<GardenMap> {
  math.Point<int>? start;
  Entry? moving;
  bool resize = false;
  Cells? preview;
  @override
  Widget build(BuildContext c) => AspectRatio(
    aspectRatio: 1,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: LayoutBuilder(
        builder: (c, box) {
          final cell = box.maxWidth / gridSize, s = widget.state;
          math.Point<int> point(Offset p) => math.Point(
            (p.dx / cell).floor().clamp(0, gridSize - 1),
            (p.dy / cell).floor().clamp(0, gridSize - 1),
          );
          Entry? hit(math.Point<int> p) => s.beds
              .where(
                (b) =>
                    p.x >= b['x'] &&
                    p.y >= b['y'] &&
                    p.x < b['x'] + b['w'] &&
                    p.y < b['y'] + b['h'],
              )
              .firstOrNull;
          void update(Offset pos) {
            final a = start!, b = point(pos), m = moving;
            setState(() {
              if (m == null) {
                preview = Cells(
                  math.min(a.x, b.x),
                  math.min(a.y, b.y),
                  (a.x - b.x).abs() + 1,
                  (a.y - b.y).abs() + 1,
                );
              } else if (resize) {
                preview = Cells(
                  m['x'],
                  m['y'],
                  math.max(1, b.x - m['x'] + 1).toInt(),
                  math.max(1, b.y - m['y'] + 1).toInt(),
                );
              } else {
                preview = Cells(
                  m['x'] + b.x - a.x,
                  m['y'] + b.y - a.y,
                  m['w'],
                  m['h'],
                );
              }
            });
          }

          final children = <Widget>[
            const Positioned.fill(child: CustomPaint(painter: GridPainter())),
          ];
          for (final bed in s.beds) {
            final p = s.active(bed['id']);
            final label = [
              bed['name'],
              if (p != null) widget.guide.plant(p, c.lang),
            ].join(' · ');
            children.add(
              Positioned(
                left: bed['x'] * cell + 1.5,
                top: bed['y'] * cell + 1.5,
                width: bed['w'] * cell - 3,
                height: bed['h'] * cell - 3,
                child: Semantics(
                  button: true,
                  label: label,
                  onTap: () => widget.onBed(bed),
                  child: ExcludeSemantics(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: colors[(bed['place'] as int) % 4],
                        border: Border.all(color: moss.withValues(alpha: .55)),
                      ),
                      child: Stack(
                        children: [
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(2),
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
              ),
            );
          }
          if (preview case final r?) {
            final ok = s.fits(
              s.season!['id'],
              r.left,
              r.top,
              r.width,
              r.height,
              except: moving?['id'],
            );
            children.add(
              Positioned(
                left: r.left * cell,
                top: r.top * cell,
                width: r.width * cell,
                height: r.height * cell,
                child: Container(
                  decoration: BoxDecoration(
                    color: (ok ? moss : Colors.red).withValues(alpha: .2),
                    border: Border.all(color: ok ? moss : Colors.red, width: 2),
                  ),
                ),
              ),
            );
          }
          final surface = GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              final b = hit(point(d.localPosition));
              if (b != null) widget.onBed(b);
            },
            onPanDown: widget.editing
                ? (d) {
                    start = point(d.localPosition);
                    moving = hit(start!);
                    resize =
                        moving != null &&
                        d.localPosition.dx >
                            (moving!['x'] + moving!['w']) * cell - 12 &&
                        d.localPosition.dy >
                            (moving!['y'] + moving!['h']) * cell - 12;
                  }
                : null,
            onPanStart: widget.editing ? (d) => update(d.localPosition) : null,
            onPanUpdate: widget.editing ? (d) => update(d.localPosition) : null,
            onPanCancel: widget.editing
                ? () => setState(() => preview = null)
                : null,
            onPanEnd: widget.editing
                ? (_) {
                    final r = preview, b = moving;
                    setState(() => preview = null);
                    if (r == null) return;
                    if (!s.fits(
                      s.season!['id'],
                      r.left,
                      r.top,
                      r.width,
                      r.height,
                      except: b?['id'],
                    )) {
                      message(c, c.t.occupied);
                      return;
                    }
                    if (b == null) {
                      widget.onDraw(r);
                    } else {
                      widget.onMove(b, r);
                    }
                  }
                : null,
            child: Stack(children: children),
          );
          return widget.editing
              ? surface
              : InteractiveViewer(maxScale: 4, child: surface);
        },
      ),
    ),
  );
}

class GridPainter extends CustomPainter {
  const GridPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xfff0f0df), BlendMode.src);
    final pen = Paint()
      ..color = const Color(0xffd5dac5)
      ..strokeWidth = .8;
    for (var i = 0; i <= gridSize; i++) {
      final x = i * size.width / gridSize, y = i * size.height / gridSize;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), pen);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), pen);
    }
  }

  @override
  bool shouldRepaint(GridPainter oldDelegate) => false;
}

// A schematic kitchen garden drawn in the same grid language as the editor.
class GardenIllustration extends CustomPainter {
  const GardenIllustration();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 360, size.height / 190);
    canvas.drawColor(const Color(0xffe6ead7), BlendMode.src);
    final pen = Paint()
      ..color = const Color(0xffcdd4bc)
      ..strokeWidth = .8;
    for (var i = 0; i < 360; i += 15) {
      canvas.drawLine(Offset(i.toDouble(), 0), Offset(i.toDouble(), 190), pen);
    }
    for (var i = 0; i < 190; i += 15) {
      canvas.drawLine(Offset(0, i.toDouble()), Offset(360, i.toDouble()), pen);
    }
    canvas.translate(175, 96);
    canvas.rotate(-.16);
    final beds = [
      const Rect.fromLTWH(-130, -68, 96, 55),
      const Rect.fromLTWH(-130, 0, 96, 64),
      const Rect.fromLTWH(-19, -68, 67, 132),
      const Rect.fromLTWH(63, -68, 67, 55),
      const Rect.fromLTWH(63, 0, 67, 64),
    ];
    for (var n = 0; n < beds.length; n++) {
      final b = beds[n],
          shape = RRect.fromRectAndRadius(b, const Radius.circular(5));
      canvas.drawRRect(shape, Paint()..color = colors[n % 4]);
      canvas.drawRRect(
        shape,
        Paint()
          ..color = moss
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
      for (double x = b.left + 12; x < b.right - 5; x += 18) {
        for (double y = b.top + 12; y < b.bottom - 4; y += 17) {
          final p = Paint()
            ..color = moss.withValues(alpha: .8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.15;
          canvas.drawPath(
            Path()
              ..moveTo(x, y + 3)
              ..quadraticBezierTo(x - 7, y + 1, x - 5, y - 5)
              ..quadraticBezierTo(x, y - 5, x, y + 3)
              ..quadraticBezierTo(x + 7, y + 1, x + 6, y - 6)
              ..quadraticBezierTo(x + 1, y - 5, x, y + 5),
            p,
          );
        }
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(GardenIllustration oldDelegate) => false;
}
