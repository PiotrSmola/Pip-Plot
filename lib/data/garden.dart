import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';

typedef Entry = Map<String, dynamic>;
const gridSize = 12;
const workTypes = ['sow', 'plant', 'water', 'weed', 'feed', 'custom'];
String dayKey(DateTime day) => day.toIso8601String().substring(0, 10);
bool validDay(Object? text) {
  if (text is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) {
    return false;
  }
  final parsed = DateTime.tryParse(text);
  return parsed != null &&
      parsed.year >= 1800 &&
      parsed.year <= 2250 &&
      dayKey(parsed) == text;
}

const columns = <String, List<String>>{
  'plots': ['id', 'name'],
  'seasons': ['id', 'plot', 'year'],
  'places': ['id', 'plot'],
  'beds': ['id', 'season', 'place', 'name', 'x', 'y', 'w', 'h'],
  'plants': ['id', 'bed', 'crop', 'custom', 'variety', 'start', 'end'],
  'jobs': ['id', 'season', 'kind', 'day', 'note'],
  'targets': ['job', 'bed'],
  'harvests': ['id', 'plant', 'day', 'amount', 'unit', 'moisture', 'note'],
  'preferences': ['id', 'season', 'language'],
};

const schema = [
  "CREATE TABLE plots(id INTEGER PRIMARY KEY, name TEXT NOT NULL CHECK(length(trim(name))>0))",
  'CREATE TABLE seasons(id INTEGER PRIMARY KEY, plot INTEGER NOT NULL REFERENCES plots, year INTEGER NOT NULL CHECK(year BETWEEN 1900 AND 2200), UNIQUE(plot,year))',
  'CREATE TABLE places(id INTEGER PRIMARY KEY, plot INTEGER NOT NULL REFERENCES plots)',
  'CREATE TABLE beds(id INTEGER PRIMARY KEY, season INTEGER NOT NULL REFERENCES seasons, place INTEGER NOT NULL REFERENCES places, name TEXT NOT NULL CHECK(length(trim(name))>0), x INTEGER NOT NULL, y INTEGER NOT NULL, w INTEGER NOT NULL, h INTEGER NOT NULL, CHECK(x>=0 AND y>=0 AND w>=1 AND h>=1 AND x+w<=12 AND y+h<=12), UNIQUE(season,place))',
  """CREATE TABLE plants(id INTEGER PRIMARY KEY, bed INTEGER NOT NULL REFERENCES beds, crop TEXT, custom TEXT, variety TEXT NOT NULL, start TEXT NOT NULL, end TEXT, CHECK((crop IS NULL AND custom IS NOT NULL AND length(trim(custom))>0) OR (crop IS NOT NULL AND length(trim(crop))>0 AND custom IS NULL)), CHECK(end IS NULL OR end>=start))""",
  "CREATE TABLE jobs(id INTEGER PRIMARY KEY, season INTEGER NOT NULL REFERENCES seasons, kind TEXT NOT NULL CHECK(kind IN ('sow','plant','water','weed','feed','custom')), day TEXT NOT NULL, note TEXT NOT NULL)",
  'CREATE TABLE targets(job INTEGER NOT NULL REFERENCES jobs ON DELETE CASCADE, bed INTEGER NOT NULL REFERENCES beds, PRIMARY KEY(job,bed))',
  "CREATE TABLE harvests(id INTEGER PRIMARY KEY, plant INTEGER NOT NULL REFERENCES plants, day TEXT NOT NULL, amount REAL NOT NULL CHECK(amount>0), unit TEXT NOT NULL CHECK(unit IN ('g','kg','pcs')), moisture REAL CHECK(moisture BETWEEN 0 AND 100), note TEXT NOT NULL)",
  "CREATE TABLE preferences(id INTEGER PRIMARY KEY CHECK(id=1), season INTEGER REFERENCES seasons, language TEXT CHECK(language IN ('en','pl')))",
];

class GardenState {
  GardenState(this.tables);
  final Map<String, List<Entry>> tables;
  List<Entry> all(String table) => tables[table]!;
  List<Entry> where(String table, String key, Object? value) =>
      all(table).where((r) => r[key] == value).toList();
  Entry? byId(String table, Object? id) => where(table, 'id', id).firstOrNull;
  Entry get prefs => all('preferences').single;
  Entry? get season => byId('seasons', prefs['season']);
  Entry? get plot => byId('plots', season?['plot']);
  List<Entry> get beds => where('beds', 'season', season?['id']);
  Entry? active(int bed) =>
      where('plants', 'bed', bed).where((p) => p['end'] == null).firstOrNull;
  bool fits(int season, int x, int y, int w, int h, {int? except}) =>
      x >= 0 &&
      y >= 0 &&
      w > 0 &&
      h > 0 &&
      x + w <= gridSize &&
      y + h <= gridSize &&
      !where('beds', 'season', season).any(
        (b) =>
            b['id'] != except &&
            x < b['x'] + b['w'] &&
            x + w > b['x'] &&
            y < b['y'] + b['h'] &&
            y + h > b['y'],
      );
}

class GardenDb extends GeneratedDatabase {
  GardenDb(super.executor);
  factory GardenDb.device() => GardenDb(
    LazyDatabase(() async {
      final dir = await getApplicationSupportDirectory();
      return NativeDatabase.createInBackground(
        File('${dir.path}/garden.sqlite'),
      );
    }),
  );
  @override
  int get schemaVersion => 1;
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => [];
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) async {
      for (final sql in schema) {
        await customStatement(sql);
      }
      await customStatement('INSERT INTO preferences(id) VALUES(1)');
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys=ON'),
  );

  Future<GardenState> snapshot() => transaction(
    () async => GardenState({
      for (final table in columns.keys)
        table: [
          for (final row in await customSelect(
            'SELECT * FROM $table ORDER BY rowid',
          ).get())
            row.data,
        ],
    }),
  );

  Future<int> _insert(String table, Entry values) async {
    final keys = values.keys.join(',');
    final marks = List.filled(values.length, '?').join(',');
    await customStatement(
      'INSERT INTO $table ($keys) VALUES ($marks)',
      values.values.toList(),
    );
    return (await customSelect(
      'SELECT last_insert_rowid() AS id',
    ).getSingle()).read<int>('id');
  }

  Future<void> selectSeason(int id) =>
      customStatement('UPDATE preferences SET season=?', [id]);
  Future<void> language(String? code) =>
      customStatement('UPDATE preferences SET language=?', [code]);

  Future<void> addPlot(String name, int year) => transaction(() async {
    final plot = await _insert('plots', {'name': name.trim()});
    await selectSeason(await _insert('seasons', {'plot': plot, 'year': year}));
  });
  Future<void> nextSeason(int previous) => transaction(() async {
    final state = await snapshot();
    final old = state.byId('seasons', previous)!;
    final year = (old['year'] as int) + 1;
    final existing = state
        .where('seasons', 'plot', old['plot'])
        .where((r) => r['year'] == year)
        .firstOrNull;
    if (existing != null) {
      await selectSeason(existing['id']);
      return;
    }
    final id = await _insert('seasons', {'plot': old['plot'], 'year': year});
    for (final b in state.where('beds', 'season', previous)) {
      await _insert(
        'beds',
        {...b}
          ..remove('id')
          ..['season'] = id,
      );
    }
    await selectSeason(id);
  });
  Future<void> saveBed(
    int season,
    String name,
    int x,
    int y,
    int w,
    int h, {
    int? id,
  }) => transaction(() async {
    final s = await snapshot();
    if (!s.fits(season, x, y, w, h, except: id)) {
      throw const FormatException('layout');
    }
    if (id == null) {
      final place = await _insert('places', {
        'plot': s.byId('seasons', season)!['plot'],
      });
      await _insert('beds', {
        'season': season,
        'place': place,
        'name': name.trim(),
        'x': x,
        'y': y,
        'w': w,
        'h': h,
      });
    } else {
      await customStatement(
        'UPDATE beds SET name=?,x=?,y=?,w=?,h=? WHERE season=? AND id=?',
        [name.trim(), x, y, w, h, season, id],
      );
    }
  });
  Future<void> removeBed(int id) =>
      customStatement('DELETE FROM beds WHERE id=?', [id]);

  Future<void> sow(
    int bed,
    String? crop,
    String? custom,
    String variety,
    String day,
  ) => transaction(() async {
    if (!validDay(day)) throw const FormatException('date');
    final s = await snapshot();
    if (s
        .where('plants', 'bed', bed)
        .any(
          (p) => p['end'] == null || (p['end'] as String).compareTo(day) > 0,
        )) {
      throw const FormatException('overlap');
    }
    await _insert('plants', {
      'bed': bed,
      'crop': crop,
      'custom': custom,
      'variety': variety.trim(),
      'start': day,
    });
    await saveJob(s.byId('beds', bed)!['season'], 'sow', day, '', [bed]);
  });
  Future<void> finishPlant(int id, String day) => transaction(() async {
    final s = await snapshot(), p = s.byId('plants', id)!;
    if (!validDay(day) ||
        day.compareTo(p['start']) < 0 ||
        s
            .where('harvests', 'plant', id)
            .any((h) => day.compareTo(h['day']) < 0)) {
      throw const FormatException('date');
    }
    await customStatement(
      'UPDATE plants SET end=? WHERE id=? AND end IS NULL',
      [day, id],
    );
  });

  Future<void> saveJob(
    int season,
    String kind,
    String day,
    String note,
    List<int> beds, {
    int? id,
  }) => transaction(() async {
    final s = await snapshot();
    if (!validDay(day) ||
        (id != null && s.byId('jobs', id)?['season'] != season) ||
        (kind == 'custom' && note.trim().isEmpty) ||
        beds.isEmpty ||
        beds.any((b) => s.byId('beds', b)?['season'] != season)) {
      throw const FormatException('job');
    }
    final values = {
      'season': season,
      'kind': kind,
      'day': day,
      'note': note.trim(),
    };
    if (id == null) {
      id = await _insert('jobs', values);
    } else {
      await customStatement(
        'UPDATE jobs SET kind=?,day=?,note=? WHERE id=? AND season=?',
        [kind, day, note.trim(), id, season],
      );
      await customStatement('DELETE FROM targets WHERE job=?', [id]);
    }
    for (final b in beds.toSet()) {
      await _insert('targets', {'job': id, 'bed': b});
    }
  });
  Future<void> deleteJob(int id) =>
      customStatement('DELETE FROM jobs WHERE id=?', [id]);
  Future<void> harvest(
    int plant,
    String day,
    double amount,
    String unit,
    double? moisture,
    String note,
  ) => transaction(() async {
    final s = await snapshot(), p = s.byId('plants', plant)!;
    if (!validDay(day) ||
        day.compareTo(p['start']) < 0 ||
        (p['end'] != null && day.compareTo(p['end']) > 0) ||
        !amount.isFinite ||
        (unit == 'pcs' && amount != amount.truncateToDouble()) ||
        (moisture != null && (!moisture.isFinite || !grain(p['crop'])))) {
      throw const FormatException('harvest');
    }
    await _insert('harvests', {
      'plant': plant,
      'day': day,
      'amount': amount,
      'unit': unit,
      'moisture': moisture,
      'note': note.trim(),
    });
  });
  Future<String> exportJson() async =>
      const JsonEncoder.withIndent('  ')
          .convert({'version': 1, 'tables': (await snapshot()).tables});
  static Future<GardenState> preview(String content) async {
    final staging = GardenDb(NativeDatabase.memory());
    try {
      await staging.restore(content);
      return await staging.snapshot();
    } finally {
      await staging.close();
    }
  }

  Future<void> restore(String content) => transaction(() async {
    final doc = jsonDecode(content);
    if (doc is! Map || doc['version'] != 1 || doc['tables'] is! Map) {
      throw const FormatException('version');
    }
    final tables = doc['tables'] as Map;
    if (tables.length != columns.length) throw const FormatException('tables');
    for (final table in columns.keys.toList().reversed) {
      await customStatement('DELETE FROM $table');
    }
    for (final table in columns.keys) {
      final rows = tables[table], keys = columns[table]!;
      if (rows is! List) throw const FormatException('table');
      for (final row in rows) {
        if (row is! Map<String, dynamic> ||
            row.length != keys.length ||
            !keys.every(row.containsKey)) {
          throw const FormatException('row');
        }
        for (final key in keys) {
          final v = row[key];
          if (v == null) {
            if (!{
                  'crop',
                  'custom',
                  'end',
                  'moisture',
                  'language',
                }.contains(key) &&
                !(table == 'preferences' && key == 'season')) {
              throw const FormatException('null');
            }
          } else if ({
            'id',
            'plot',
            'year',
            'place',
            'season',
            'bed',
            'x',
            'y',
            'w',
            'h',
            'plant',
            'job',
          }.contains(key)) {
            if (v is! int || (key == 'id' && v <= 0)) {
              throw const FormatException('integer');
            }
          } else if ({'amount', 'moisture'}.contains(key)) {
            if (v is! num || !v.isFinite) throw const FormatException('number');
          } else if (v is! String ||
              ({'day', 'start', 'end'}.contains(key) && !validDay(v))) {
            throw const FormatException('text');
          }
        }
        await _insert(table, row);
      }
    }
    final s = await snapshot();
    if (s.all('preferences').length != 1 ||
        (s.all('plots').isNotEmpty && s.season == null)) {
      throw const FormatException('preferences');
    }
    for (final b in s.all('beds')) {
      if (s.byId('seasons', b['season'])!['plot'] !=
              s.byId('places', b['place'])!['plot'] ||
          !s.fits(
            b['season'],
            b['x'],
            b['y'],
            b['w'],
            b['h'],
            except: b['id'],
          )) {
        throw const FormatException('layout');
      }
      final plants = s.where('plants', 'bed', b['id'])
        ..sort(
          (a, b) => a['start'] != b['start']
              ? (a['start'] as String).compareTo(b['start'])
              : (a['id'] as int).compareTo(b['id']),
        );
      for (var i = 1; i < plants.length; i++) {
        final end = plants[i - 1]['end'] as String?;
        if (end == null || end.compareTo(plants[i]['start']) > 0) {
          throw const FormatException('overlap');
        }
      }
    }
    for (final j in s.all('jobs')) {
      final beds = s.where('targets', 'job', j['id']);
      if (beds.isEmpty ||
          beds.any((t) => s.byId('beds', t['bed'])!['season'] != j['season'])) {
        throw const FormatException('job');
      }
    }
    for (final h in s.all('harvests')) {
      final p = s.byId('plants', h['plant'])!, date = h['day'] as String;
      if (date.compareTo(p['start']) < 0 ||
          (p['end'] != null && date.compareTo(p['end']) > 0) ||
          (h['moisture'] != null && !grain(p['crop'])) ||
          (h['unit'] == 'pcs' && h['amount'] != h['amount'].truncate())) {
        throw const FormatException('harvest');
      }
    }
  });
}

bool grain(Object? crop) => crop == 'winter_wheat' || crop == 'spring_wheat';
typedef TotalKey = ({String crop, String variety, String unit});
Map<TotalKey, double> harvestTotals(
  Iterable<Entry> harvests,
  GardenState state,
) {
  final result = <TotalKey, double>{};
  for (final h in harvests) {
    final p = state.byId('plants', h['plant'])!;
    final key = (
      crop: p['crop'] as String? ?? 'custom:${p['custom']}',
      variety: p['variety'] as String,
      unit: h['unit'] == 'pcs' ? 'pcs' : 'kg',
    );
    final amount =
        (h['amount'] as num).toDouble() / (h['unit'] == 'g' ? 1000 : 1);
    result.update(key, (n) => n + amount, ifAbsent: () => amount);
  }
  return result;
}
