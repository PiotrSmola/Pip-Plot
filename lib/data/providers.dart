import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'garden.dart';
import '../l10n/strings.dart';

final databaseProvider = Provider<GardenDb>((ref) {
  final db = GardenDb.device();
  ref.onDispose(db.close);
  return db;
});
final gardenProvider = FutureProvider<GardenState>(
  (ref) => ref.watch(databaseProvider).snapshot(),
);
final guideProvider = FutureProvider<Guide>((ref) async {
  final doc = jsonDecode(
    await rootBundle.loadString('assets/guide/crops.json'),
  );
  return Guide(List<Entry>.from(doc['crops']), doc['source']);
});

class Guide {
  const Guide(this.crops, this.source);
  final List<Entry> crops;
  final Entry source;
  String name(String? id, String lang) =>
      crops.where((c) => c['id'] == id).firstOrNull?[lang] ?? id ?? '';
  String plant(Entry p, String lang) => p['custom'] ?? name(p['crop'], lang);
}

extension LocalUi on BuildContext {
  Strings get t => Strings.of(this)!;
  String get lang => Localizations.localeOf(this).languageCode;
  String dateLabel(String key) =>
      MaterialLocalizations.of(this).formatMediumDate(DateTime.parse(key));
}

String jobName(String kind, Strings t) => switch (kind) {
  'sow' => t.sow,
  'plant' => t.plant,
  'water' => t.water,
  'weed' => t.weed,
  'feed' => t.feed,
  _ => t.custom,
};
const ink = Color(0xff20382d),
    moss = Color(0xff315c40),
    paper = Color(0xfffaf8ef),
    line = Color(0xffd5d9c9);
const serif = 'Source Serif 3';
