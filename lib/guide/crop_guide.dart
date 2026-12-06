// Typed, immutable model of the bundled crop guide (assets/guide/crops.json, format version 4),
// its validating parser and the Riverpod provider that loads it from the asset bundle.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const cropGuideAsset = 'assets/guide/crops.json';

final cropGuideProvider = FutureProvider<CropGuide>(
  (ref) async => CropGuide.parse(await rootBundle.loadString(cropGuideAsset)),
);

enum CropGroup {
  vegetable,
  field,
  fruitTree,
  fruitShrub,
  flower,
  meadow,
  ornamentalShrub,
}

enum CropStatus { verified, draft }

enum FactTopic {
  sowing,
  coverSowing,
  sowingDepth,
  spacing,
  soil,
  sun,
  height,
  rootDepth,
  water,
  harvest,
  grainMoistureHarvest,
  grainMoistureStorage,
  seedingRate,
  daysToHarvest,
  fertiliserOrganic,
  fertiliserConventional,
  pest,
  tip,
  planting,
  pruning,
  flowering,
  mowing,
  protection;

  bool get allowsMonths => const {
    sowing,
    coverSowing,
    harvest,
    planting,
    pruning,
    flowering,
    mowing,
    protection,
  }.contains(this);

  bool get requiresDuration => this == daysToHarvest;

  bool get requiresPestKind => this == pest;
}

enum PestKind { pest, disease }

const descriptiveUnit = 'descriptive';

const factUnits = {
  descriptiveUnit,
  'date',
  'days',
  'weeks',
  'months',
  'years',
  'hours',
  '°C',
  'm',
  'cm',
  'mm',
  'mm/day',
  'mm/year',
  'g/m²',
  'g N/m²',
  'times/year',
  'times/month',
  'time of day',
  'shoots',
  'buds',
  '%',
  'pH',
  'mg/dm³',
  'seeds/m²',
  'grains/m²',
  'million grains/ha',
  'kg/ha',
  'kg N/ha',
  't/ha',
  't CaO/ha',
  'leaves',
  'BBCH',
  'ratio',
};

enum DurationUnit { days, weeks }

class DurationRange {
  const DurationRange({
    required this.min,
    required this.max,
    required this.unit,
  });

  final int min;
  final int max;
  final DurationUnit unit;

  int get _daysPerUnit => unit == DurationUnit.weeks ? 7 : 1;

  int get minDays => min * _daysPerUnit;

  int get maxDays => max * _daysPerUnit;
}

class LocalizedText {
  const LocalizedText({required this.pl, required this.en});

  final String pl;
  final String en;

  String of(String languageCode) => languageCode == 'pl' ? pl : en;
}

class GuideSource {
  const GuideSource({
    required this.id,
    required this.title,
    required this.publisher,
    required this.year,
    required this.url,
    required this.licence,
  });

  final String id;
  final String title;
  final String publisher;
  final int? year;
  final String url;
  final LocalizedText licence;
}

class CropFact {
  CropFact({
    required this.topic,
    required this.label,
    required this.value,
    required this.unit,
    required this.context,
    required List<int> months,
    required this.sourceId,
    required this.page,
    this.duration,
    this.pestKind,
    this.latin,
  }) : months = List.unmodifiable(months);

  final FactTopic topic;
  final LocalizedText label;
  final LocalizedText value;
  final String unit;
  final LocalizedText context;
  final List<int> months;
  final String sourceId;
  final String page;
  final DurationRange? duration;
  final PestKind? pestKind;
  final String? latin;

  bool get isDescriptive => unit == descriptiveUnit;
}

class CropProfile {
  CropProfile({
    required this.id,
    required this.names,
    required this.latin,
    required this.group,
    required this.tracksGrainMoisture,
    required this.notes,
    required this.status,
    required List<CropFact> facts,
  }) : facts = List.unmodifiable(facts);

  final String id;
  final LocalizedText names;
  final String? latin;
  final CropGroup group;
  final bool tracksGrainMoisture;
  final LocalizedText notes;
  final CropStatus status;
  final List<CropFact> facts;

  bool get isVerified => status == CropStatus.verified;

  String name(String languageCode) => names.of(languageCode);

  List<CropFact> factsOf(FactTopic topic) =>
      facts.where((fact) => fact.topic == topic).toList();
}

class CropGuide {
  CropGuide({
    required List<CropProfile> crops,
    required List<GuideSource> sources,
  }) : crops = List.unmodifiable(crops),
       sources = List.unmodifiable(sources),
       _cropsById = {for (final crop in crops) crop.id: crop},
       _sourcesById = {for (final source in sources) source.id: source};

  static const formatVersion = 4;

  static final _digit = RegExp(r'\d');

  static const _sourceKeys = {
    'id',
    'title',
    'publisher',
    'year',
    'url',
    'licence',
  };

  static const _cropKeys = {
    'id',
    'names',
    'latin',
    'group',
    'tracksGrainMoisture',
    'notes',
    'status',
    'facts',
  };

  static const _factKeys = {
    'topic',
    'label',
    'value',
    'unit',
    'context',
    'months',
    'sourceId',
    'page',
    'duration',
    'pestKind',
    'latin',
  };

  static const _durationKeys = {'min', 'max', 'unit'};

  final List<CropProfile> crops;
  final List<GuideSource> sources;
  final Map<String, CropProfile> _cropsById;
  final Map<String, GuideSource> _sourcesById;

  CropProfile? byId(String id) => _cropsById[id];

  GuideSource? sourceById(String id) => _sourcesById[id];

  String nameOf(String cropId, String languageCode) =>
      byId(cropId)?.name(languageCode) ?? cropId;

  List<GuideSource> sourcesOf(CropProfile crop) {
    final used = {for (final fact in crop.facts) fact.sourceId};
    return [
      for (final source in sources)
        if (used.contains(source.id)) source,
    ];
  }

  static CropGuide parse(String json) {
    final Object? doc;
    try {
      doc = jsonDecode(json);
    } on FormatException catch (error) {
      throw FormatException('Crop guide is not valid JSON: ${error.message}');
    }
    final root = _map(doc, 'guide');
    final version = root['version'];
    if (version != formatVersion) {
      throw FormatException(
        'Unsupported crop guide version $version, expected $formatVersion',
      );
    }
    final sources = [
      for (final (index, item) in _list(root['sources'], 'sources').indexed)
        _source(_map(item, 'sources[$index]'), 'sources[$index]'),
    ];
    _unique(sources.map((source) => source.id), 'source');
    final sourceIds = {for (final source in sources) source.id};
    final crops = [
      for (final (index, item) in _list(root['crops'], 'crops').indexed)
        _crop(_map(item, 'crops[$index]'), 'crops[$index]', sourceIds),
    ];
    _unique(crops.map((crop) => crop.id), 'crop');
    return CropGuide(crops: crops, sources: sources);
  }

  static GuideSource _source(Map<String, Object?> json, String path) {
    _knownKeys(json, _sourceKeys, path);
    return GuideSource(
      id: _string(json['id'], '$path.id'),
      title: _string(json['title'], '$path.title'),
      publisher: _string(json['publisher'], '$path.publisher'),
      year: json.containsKey('year') ? _int(json['year'], '$path.year') : null,
      url: _string(json['url'], '$path.url'),
      licence: _text(json['licence'], '$path.licence'),
    );
  }

  static CropProfile _crop(
    Map<String, Object?> json,
    String path,
    Set<String> sourceIds,
  ) {
    _knownKeys(json, _cropKeys, path);
    final tracks = json['tracksGrainMoisture'];
    if (tracks is! bool) {
      throw FormatException('$path.tracksGrainMoisture must be a boolean');
    }
    final group = _enum(CropGroup.values, json['group'], '$path.group');
    final hasLatin = json.containsKey('latin');
    if (hasLatin == (group == CropGroup.meadow)) {
      throw FormatException(
        hasLatin
            ? '$path.latin is not allowed for a ${group.name}'
            : '$path.latin is required for a ${group.name}',
      );
    }
    return CropProfile(
      id: _string(json['id'], '$path.id'),
      names: _text(json['names'], '$path.names'),
      latin: hasLatin ? _string(json['latin'], '$path.latin') : null,
      group: group,
      tracksGrainMoisture: tracks,
      notes: _text(json['notes'], '$path.notes'),
      status: _enum(CropStatus.values, json['status'], '$path.status'),
      facts: [
        for (final (index, item) in _list(json['facts'], '$path.facts').indexed)
          _fact(
            _map(item, '$path.facts[$index]'),
            '$path.facts[$index]',
            sourceIds,
          ),
      ],
    );
  }

  static CropFact _fact(
    Map<String, Object?> json,
    String path,
    Set<String> sourceIds,
  ) {
    _knownKeys(json, _factKeys, path);
    final topic = _enum(FactTopic.values, json['topic'], '$path.topic');
    final months = [
      for (final (index, month) in _list(
        json['months'] ?? const <Object?>[],
        '$path.months',
      ).indexed)
        _int(month, '$path.months[$index]'),
    ];
    for (final month in months) {
      if (month < 1 || month > 12) {
        throw FormatException('$path.months contains $month, outside 1–12');
      }
    }
    if (months.isNotEmpty && !topic.allowsMonths) {
      throw FormatException('$path.months is not allowed for ${topic.name}');
    }
    final sourceId = _string(json['sourceId'], '$path.sourceId');
    if (!sourceIds.contains(sourceId)) {
      throw FormatException('$path.sourceId "$sourceId" is not a known source');
    }
    final hasDuration = json.containsKey('duration');
    if (hasDuration != topic.requiresDuration) {
      throw FormatException(
        hasDuration
            ? '$path.duration is not allowed for ${topic.name}'
            : '$path.duration is required for ${topic.name}',
      );
    }
    final hasPestKind = json.containsKey('pestKind');
    if (hasPestKind != topic.requiresPestKind) {
      throw FormatException(
        hasPestKind
            ? '$path.pestKind is not allowed for ${topic.name}'
            : '$path.pestKind is required for ${topic.name}',
      );
    }
    if (json.containsKey('latin') && topic != FactTopic.pest) {
      throw FormatException('$path.latin is not allowed for ${topic.name}');
    }
    final value = _text(json['value'], '$path.value');
    final unit = _string(json['unit'], '$path.unit');
    if (!factUnits.contains(unit)) {
      throw FormatException('$path.unit has unknown value "$unit"');
    }
    if (unit == descriptiveUnit && _digit.hasMatch(value.pl + value.en)) {
      throw FormatException(
        '$path.value contains a number, so its unit cannot be $unit',
      );
    }
    final duration = hasDuration
        ? _duration(json['duration'], '$path.duration')
        : null;
    if (duration != null && duration.unit.name != unit) {
      throw FormatException('$path.unit must match $path.duration.unit');
    }
    return CropFact(
      topic: topic,
      label: _text(json['label'], '$path.label'),
      value: value,
      unit: unit,
      context: _text(json['context'], '$path.context'),
      months: months,
      sourceId: sourceId,
      page: _string(json['page'], '$path.page'),
      duration: duration,
      pestKind: hasPestKind
          ? _enum(PestKind.values, json['pestKind'], '$path.pestKind')
          : null,
      latin: json.containsKey('latin')
          ? _string(json['latin'], '$path.latin')
          : null,
    );
  }

  static DurationRange _duration(Object? value, String path) {
    final json = _map(value, path);
    _knownKeys(json, _durationKeys, path);
    final min = _int(json['min'], '$path.min');
    final max = _int(json['max'], '$path.max');
    if (min < 1) throw FormatException('$path.min must be at least 1');
    if (max < min) throw FormatException('$path.max must not be below min');
    return DurationRange(
      min: min,
      max: max,
      unit: _enum(DurationUnit.values, json['unit'], '$path.unit'),
    );
  }

  static Map<String, Object?> _map(Object? value, String path) {
    if (value is! Map<String, Object?>) {
      throw FormatException('$path must be an object');
    }
    return value;
  }

  static void _knownKeys(
    Map<String, Object?> json,
    Set<String> allowed,
    String path,
  ) {
    for (final key in json.keys) {
      if (!allowed.contains(key)) {
        throw FormatException('$path has unknown key "$key"');
      }
    }
  }

  static List<Object?> _list(Object? value, String path) {
    if (value is! List<Object?>) {
      throw FormatException('$path must be a list');
    }
    return value;
  }

  static String _string(Object? value, String path) {
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('$path must be a non-empty string');
    }
    return value;
  }

  static int _int(Object? value, String path) {
    if (value is! int) {
      throw FormatException('$path must be an integer');
    }
    return value;
  }

  static LocalizedText _text(Object? value, String path) {
    final json = _map(value, path);
    return LocalizedText(
      pl: _string(json['pl'], '$path.pl'),
      en: _string(json['en'], '$path.en'),
    );
  }

  static T _enum<T extends Enum>(List<T> values, Object? value, String path) {
    final name = _string(value, path);
    for (final item in values) {
      if (item.name == name) return item;
    }
    throw FormatException('$path has unknown value "$name"');
  }

  static void _unique(Iterable<String> ids, String kind) {
    final seen = <String>{};
    for (final id in ids) {
      if (!seen.add(id)) throw FormatException('Duplicate $kind id "$id"');
    }
  }
}
