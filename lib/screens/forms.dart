import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/garden.dart';
import '../data/providers.dart';

typedef Fields = List<Widget> Function(BuildContext, StateSetter);
Future<void> sheet(BuildContext context, String title, Widget child) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(ctx).textTheme.headlineSmall),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    );
void message(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
Future<bool> confirm(
  BuildContext c,
  String title,
  String action, {
  String? body,
}) async =>
    await showDialog<bool>(
      context: c,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: body == null ? null : Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(c.t.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

Future<void> form(
  BuildContext c,
  WidgetRef ref,
  String title,
  Fields fields,
  Future<void> Function() save,
) {
  final key = GlobalKey<FormState>();
  var busy = false;
  String? error;
  return sheet(
    c,
    title,
    StatefulBuilder(
      builder: (ctx, set) => Form(
        key: key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...fields(ctx, set).map(
              (w) =>
                  Padding(padding: const EdgeInsets.only(bottom: 12), child: w),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  error!,
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                ),
              ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (!key.currentState!.validate()) return;
                      set(() => busy = true);
                      try {
                        await save();
                        ref.invalidate(gardenProvider);
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (e) {
                        if (ctx.mounted) {
                          set(() {
                            busy = false;
                            error =
                                e is FormatException && e.message == 'layout'
                                ? ctx.t.occupied
                                : ctx.t.invalid;
                          });
                        }
                      }
                    },
              child: Text(ctx.t.save),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget field(
  BuildContext c,
  String label,
  ValueChanged<String> change, {
  String value = '',
  bool required = false,
  bool numeric = false,
}) => TextFormField(
  initialValue: value,
  onChanged: change,
  maxLength: numeric ? null : 250,
  decoration: InputDecoration(labelText: label, counterText: ''),
  keyboardType: numeric
      ? const TextInputType.numberWithOptions(decimal: true)
      : TextInputType.text,
  validator: (s) =>
      required && (s ?? '').trim().isEmpty ? c.t.requiredField : null,
);
Widget choice<T extends Object>(
  String label,
  T selected,
  Map<T, String> values,
  ValueChanged<T> change,
) => DropdownButtonFormField<T>(
  key: ValueKey((label, selected)),
  isExpanded: true,
  initialValue: selected,
  decoration: InputDecoration(labelText: label),
  items: values.entries
      .map(
        (e) => DropdownMenuItem(
          value: e.key,
          child: Text(e.value, overflow: TextOverflow.ellipsis),
        ),
      )
      .toList(),
  onChanged: (v) {
    if (v != null) change(v);
  },
);
Widget dateField(BuildContext c, String day, ValueChanged<String> change) =>
    OutlinedButton.icon(
      icon: const Icon(Icons.calendar_today_outlined),
      label: Text('${c.t.date} · ${c.dateLabel(day)}'),
      onPressed: () async {
        final value = await showDatePicker(
          context: c,
          initialDate: DateTime.parse(day),
          firstDate: DateTime(1800),
          lastDate: DateTime(2250, 12, 31),
        );
        if (value != null) change(dayKey(value));
      },
    );

Future<void> plotForm(BuildContext c, WidgetRef ref) {
  var name = '', year = DateTime.now().year.toString();
  return form(
    c,
    ref,
    c.t.newPlot,
    (c, set) => [
      field(c, c.t.plotName, (v) => name = v, required: true),
      field(
        c,
        c.t.season,
        (v) => year = v,
        numeric: true,
        value: year,
        required: true,
      ),
    ],
    () => ref.read(databaseProvider).addPlot(name, int.parse(year)),
  );
}

Future<void> bedForm(
  BuildContext c,
  WidgetRef ref,
  GardenState s, {
  Entry? bed,
  int? x,
  int? y,
  int w = 1,
  int h = 1,
}) {
  var name = bed?['name'] as String? ?? '';
  final season = s.season!['id'] as int;
  if (bed != null) {
    x = bed['x'];
    y = bed['y'];
    w = bed['w'];
    h = bed['h'];
  }
  if (x == null) {
    // Prefer a labelled bed wide enough to read, even at the initial zoom.
    for (final size in [(3, 2), (2, 1), (1, 1)]) {
      for (var j = 0; j < gridSize && x == null; j++) {
        for (var i = 0; i < gridSize; i++) {
          if (s.fits(season, i, j, size.$1, size.$2)) {
            x = i;
            y = j;
            w = size.$1;
            h = size.$2;
            break;
          }
        }
      }
      if (x != null) break;
    }
  }
  if (x == null) {
    message(c, c.t.occupied);
    return Future.value();
  }
  return form(
    c,
    ref,
    bed == null ? c.t.addBed : c.t.rename,
    (c, set) => [
      field(c, c.t.bedName, (v) => name = v, value: name, required: true),
    ],
    () => ref
        .read(databaseProvider)
        .saveBed(season, name, x!, y!, w, h, id: bed?['id']),
  );
}

String placeLabel(GardenState s, Entry b) {
  final season = s.byId('seasons', b['season'])!;
  return "${s.byId('plots', season['plot'])!['name']} · ${season['year']} · ${b['name']}";
}

Future<void> sowForm(
  BuildContext c,
  WidgetRef ref,
  GardenState s,
  Guide guide, {
  Entry? bed,
  String? crop,
}) {
  final free = (bed == null ? s.all('beds') : [bed])
      .where((b) => s.active(b['id']) == null)
      .toList();
  if (free.isEmpty) {
    message(c, c.t.noFree);
    return Future.value();
  }
  var target =
      (free.where((b) => b['season'] == s.season?['id']).firstOrNull ??
              free.first)['id']
          as int;
  var selected = crop ?? guide.crops.first['id'] as String;
  var custom = '', variety = '', day = dayKey(DateTime.now());
  return form(
    c,
    ref,
    c.t.addPlant,
    (c, set) => [
      if (bed == null)
        choice(c.t.choosePlace, target, {
          for (final b in free) b['id'] as int: placeLabel(s, b),
        }, (v) => set(() => target = v)),
      choice(c.t.crop, selected, {
        for (final p in guide.crops) p['id'] as String: p[c.lang] as String,
        'custom': c.t.ownCrop,
      }, (v) => set(() => selected = v)),
      if (selected == 'custom')
        field(c, c.t.ownCrop, (v) => custom = v, required: true),
      field(c, c.t.variety, (v) => variety = v, value: variety),
      dateField(c, day, (v) => set(() => day = v)),
    ],
    () async {
      final db = ref.read(databaseProvider);
      await db.transaction(() async {
        await db.sow(
          target,
          selected == 'custom' ? null : selected,
          selected == 'custom' ? custom.trim() : null,
          variety,
          day,
        );
        await db.selectSeason(s.byId('beds', target)!['season']);
      });
    },
  );
}

Future<void> jobForm(
  BuildContext c,
  WidgetRef ref,
  GardenState s, {
  Entry? existing,
  int? bed,
}) {
  if (s.beds.isEmpty) {
    message(c, c.t.emptyBeds);
    return Future.value();
  }
  var kind = existing?['kind'] as String? ?? 'water',
      day = existing?['day'] as String? ?? dayKey(DateTime.now()),
      note = existing?['note'] as String? ?? '';
  final selected = <int>{
    if (bed != null) bed,
    if (existing != null)
      ...s.where('targets', 'job', existing['id']).map((r) => r['bed'] as int),
  };
  if (existing == null && s.beds.length == 1) selected.add(s.beds.first['id']);
  return form(
    c,
    ref,
    existing == null ? c.t.addJob : c.t.edit,
    (c, set) => [
      choice(c.t.workType, kind, {
        for (final k in workTypes) k: jobName(k, c.t),
      }, (v) => set(() => kind = v)),
      dateField(c, day, (v) => set(() => day = v)),
      field(
        c,
        c.t.note,
        (v) => note = v,
        value: note,
        required: kind == 'custom',
      ),
      for (final b in s.beds)
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(b['name']),
          value: selected.contains(b['id']),
          onChanged: (v) => set(() {
            if (v == true) {
              selected.add(b['id']);
            } else {
              selected.remove(b['id']);
            }
          }),
        ),
    ],
    () => ref
        .read(databaseProvider)
        .saveJob(
          s.season!['id'],
          kind,
          day,
          note,
          selected.toList(),
          id: existing?['id'],
        ),
  );
}

Future<void> harvestForm(
  BuildContext c,
  WidgetRef ref,
  GardenState s,
  Guide g, {
  int? plant,
}) {
  final beds = s.beds.map((b) => b['id']).toSet();
  final plants = s
      .all('plants')
      .where(
        (p) => beds.contains(p['bed']) && (plant == null || plant == p['id']),
      )
      .toList()
      .reversed
      .toList();
  if (plants.isEmpty) {
    message(c, c.t.noPlants);
    return Future.value();
  }
  var id = plant ?? plants.first['id'] as int,
      day = dayKey(DateTime.now()),
      amount = '',
      unit = 'kg',
      moist = '',
      note = '';
  return form(
    c,
    ref,
    c.t.addHarvest,
    (ctx, set) => [
      choice(ctx.t.crop, id, {
        for (final p in plants)
          p['id'] as int:
              "${g.plant(p, ctx.lang)} · ${s.byId('beds', p['bed'])!['name']} · ${ctx.dateLabel(p['start'])}",
      }, (v) => set(() => id = v)),
      dateField(ctx, day, (v) => set(() => day = v)),
      field(
        ctx,
        ctx.t.amount,
        (v) => amount = v,
        numeric: true,
        required: true,
      ),
      choice(ctx.t.unit, unit, {
        'kg': 'kg',
        'g': 'g',
        'pcs': ctx.t.pieces,
      }, (v) => set(() => unit = v)),
      if (grain(s.byId('plants', id)!['crop']))
        field(ctx, ctx.t.moisture, (v) => moist = v, numeric: true),
      field(ctx, ctx.t.note, (v) => note = v),
    ],
    () {
      double number(String value) {
        final separator = NumberFormat.decimalPattern(c.lang)
            .symbols
            .DECIMAL_SEP;
        final normalized = value.trim().replaceAll(separator, '.');
        if (!RegExp(r'^\d+([.]\d+)?$').hasMatch(normalized)) {
          throw const FormatException('number');
        }
        return double.parse(normalized);
      }

      return ref
          .read(databaseProvider)
          .harvest(
            id,
            day,
            number(amount),
            unit,
            grain(s.byId('plants', id)!['crop']) && moist.trim().isNotEmpty
                ? number(moist)
                : null,
            note,
          );
    },
  );
}

Future<void> finishForm(BuildContext c, WidgetRef ref, int plant) {
  var day = dayKey(DateTime.now());
  return form(
    c,
    ref,
    c.t.finish,
    (c, set) => [dateField(c, day, (v) => set(() => day = v))],
    () => ref.read(databaseProvider).finishPlant(plant, day),
  );
}
