// Checks the bundled crop guide asset against the version 4 format (vegetables, field crops, fruit
// trees, soft fruit, flowers and meadows) and the parser's rejection of bad input.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pip_plot/guide/crop_guide.dart';

const cropIds = [
  'carrot',
  'winter_wheat',
  'radish',
  'lettuce',
  'bush_bean',
  'pea',
  'beet',
  'onion',
  'cucumber',
  'tomato',
  'potato',
  'spring_wheat',
  ...perennialIds,
  ...flowerIds,
  'flower_meadow',
  ...ornamentalShrubIds,
];

const fruitTreeIds = ['apple', 'sour_cherry', 'plum', 'pear', 'sweet_cherry'];

const fruitShrubIds = [
  'blackcurrant',
  'redcurrant',
  'raspberry',
  'highbush_blueberry',
  'gooseberry',
  'strawberry',
];

const perennialIds = [...fruitTreeIds, ...fruitShrubIds];

const meadowFlowerIds = ['corn_poppy', 'cornflower', 'cosmos'];

const flowerIds = [...meadowFlowerIds, 'rose', 'tulip', 'dahlia'];

const ornamentalShrubIds = ['hydrangea', 'forsythia'];

const updatedAnnualCropIds = [
  'radish',
  'lettuce',
  'bush_bean',
  'pea',
  'beet',
  'onion',
  'cucumber',
  'tomato',
  'potato',
  'spring_wheat',
];

Map<String, Object?> minimalGuide() => {
  'version': 4,
  'sources': [
    {
      'id': 'src',
      'title': 'Title',
      'publisher': 'Publisher',
      'year': 2023,
      'url': 'https://example.org/doc.pdf',
      'licence': {'pl': 'Licencja', 'en': 'Licence'},
    },
  ],
  'crops': [
    {
      'id': 'carrot',
      'names': {'pl': 'Marchew', 'en': 'Carrot'},
      'latin': 'Daucus carota',
      'group': 'vegetable',
      'tracksGrainMoisture': false,
      'notes': {'pl': 'Notatka', 'en': 'Note'},
      'status': 'verified',
      'facts': [
        {
          'topic': 'sowing',
          'label': {'pl': 'Siew', 'en': 'Sowing'},
          'value': {'pl': 'kwiecień', 'en': 'April'},
          'unit': 'date',
          'context': {'pl': 'kontekst', 'en': 'context'},
          'months': [4],
          'sourceId': 'src',
          'page': 's. 10',
        },
      ],
    },
  ],
};

Map<String, Object?> firstCrop(Map<String, Object?> doc) =>
    (doc['crops'] as List).first as Map<String, Object?>;

Map<String, Object?> firstFact(Map<String, Object?> doc) =>
    (firstCrop(doc)['facts'] as List).first as Map<String, Object?>;

Map<String, Object?> careFact(String topic, Map<String, Object?> extra) => {
  'topic': topic,
  'label': {'pl': 'Etykieta', 'en': 'Label'},
  'value': {'pl': 'opis', 'en': 'description'},
  'unit': 'descriptive',
  'context': {'pl': 'kontekst', 'en': 'context'},
  'sourceId': 'src',
  'page': 's. 1',
  ...extra,
};

Map<String, Object?> withFact(Map<String, Object?> fact) {
  final doc = minimalGuide();
  final crop = firstCrop(doc);
  crop['facts'] = <Object?>[...crop['facts'] as List, fact];
  return doc;
}

Map<String, Object?> pestFact() =>
    careFact('pest', {'pestKind': 'pest', 'latin': 'Chamaepsila rosae'});

Map<String, Object?> daysFact() => careFact('daysToHarvest', {
  'value': {'pl': '307 dni', 'en': '307 days'},
  'unit': 'days',
  'duration': {'min': 280, 'max': 307, 'unit': 'days'},
});

const annualCropGroups = {CropGroup.vegetable, CropGroup.field};

const careTopics = [
  FactTopic.fertiliserOrganic,
  FactTopic.fertiliserConventional,
  FactTopic.pest,
  FactTopic.tip,
];

void main() {
  late CropGuide guide;

  setUpAll(() {
    guide = CropGuide.parse(File('assets/guide/crops.json').readAsStringSync());
  });

  test('the asset holds exactly the stable crop ids', () {
    expect(guide.crops.map((crop) => crop.id), unorderedEquals(cropIds));
    for (final id in cropIds) {
      expect(guide.byId(id), isNotNull, reason: id);
    }
  });

  test('All profiles publish growing guidance and retain scoped FAO facts', () {
    expect(guide.crops.every((crop) => crop.isVerified), isTrue);
    for (final id in updatedAnnualCropIds) {
      final crop = guide.byId(id)!;
      final fieldFacts = crop.facts
          .where((fact) => fact.sourceId == 'fao56-1998')
          .toList();
      expect(fieldFacts.map((fact) => fact.topic), [
        FactTopic.height,
        FactTopic.rootDepth,
        FactTopic.water,
      ], reason: id);
      for (final fact in fieldFacts) {
        expect(fact.months, isEmpty, reason: id);
      }
      expect(crop.factsOf(FactTopic.pest), isNotEmpty, reason: id);
      expect(
        crop.facts.where(
          (fact) =>
              fact.sourceId != 'fao56-1998' &&
              (fact.topic == FactTopic.water ||
                  fact.topic == FactTopic.soil ||
                  fact.topic == FactTopic.tip),
        ),
        isNotEmpty,
        reason: id,
      );
    }
  });

  test('only the wheats track grain moisture', () {
    for (final crop in guide.crops) {
      expect(
        crop.tracksGrainMoisture,
        crop.id == 'winter_wheat' || crop.id == 'spring_wheat',
        reason: crop.id,
      );
    }
    expect(guide.byId('winter_wheat')!.group, CropGroup.field);
    expect(guide.byId('carrot')!.group, CropGroup.vegetable);
  });

  test('verified crops cover sowing and harvest with resolvable sources', () {
    for (final crop in guide.crops.where(
      (crop) => crop.isVerified && annualCropGroups.contains(crop.group),
    )) {
      expect(
        crop.facts.where(
          (fact) => const {
            FactTopic.sowing,
            FactTopic.coverSowing,
            FactTopic.planting,
          }.contains(fact.topic),
        ),
        isNotEmpty,
        reason: crop.id,
      );
      expect(crop.factsOf(FactTopic.harvest), isNotEmpty, reason: crop.id);
      for (final fact in crop.facts) {
        expect(guide.sourceById(fact.sourceId), isNotNull);
        expect(fact.page.trim(), isNotEmpty);
        expect(fact.value.pl.trim(), isNotEmpty);
        expect(fact.value.en.trim(), isNotEmpty);
        expect(fact.context.pl.trim(), isNotEmpty);
        expect(fact.context.en.trim(), isNotEmpty);
        for (final month in fact.months) {
          expect(month, inInclusiveRange(1, 12));
        }
        if (fact.months.isNotEmpty) expect(fact.topic.allowsMonths, isTrue);
      }
      expect(guide.sourcesOf(crop), isNotEmpty);
    }
  });

  test('winter wheat keeps harvest and storage grain moisture apart', () {
    final wheat = guide.byId('winter_wheat')!;
    expect(wheat.factsOf(FactTopic.grainMoistureHarvest), isNotEmpty);
    expect(wheat.factsOf(FactTopic.grainMoistureStorage), isNotEmpty);
  });

  test('nameOf uses the language, then English, then the id', () {
    expect(guide.nameOf('carrot', 'pl'), 'Marchew');
    expect(guide.nameOf('carrot', 'en'), 'Carrot');
    expect(guide.nameOf('carrot', 'de'), 'Carrot');
    expect(guide.nameOf('quinoa', 'pl'), 'quinoa');
  });

  test(
    'Carrot and winter wheat keep their fertilising, pest and tip sections',
    () {
      for (final crop in guide.crops.where(
        (crop) => const {'carrot', 'winter_wheat'}.contains(crop.id),
      )) {
        for (final topic in careTopics) {
          final facts = crop.factsOf(topic);
          expect(facts, isNotEmpty, reason: '${crop.id} ${topic.name}');
          for (final fact in facts) {
            final where = '${crop.id} ${topic.name} ${fact.label.en}';
            expect(guide.sourceById(fact.sourceId), isNotNull, reason: where);
            final reference = fact.sourceId.startsWith('rhs-')
                ? RegExp(r'\b[a-zA-Z]{2,}\b')
                : RegExp(r'\d');
            expect(fact.page, matches(reference), reason: where);
            for (final text in [fact.label, fact.value, fact.context]) {
              expect(text.pl.trim(), isNotEmpty, reason: where);
              expect(text.en.trim(), isNotEmpty, reason: where);
            }
            expect(fact.months, isEmpty, reason: where);
            expect(fact.duration, isNull, reason: where);
            expect(
              fact.pestKind != null,
              topic == FactTopic.pest,
              reason: where,
            );
          }
        }
        final kinds = crop.factsOf(FactTopic.pest).map((fact) => fact.pestKind);
        expect(kinds, containsAll(PestKind.values), reason: crop.id);
      }
    },
  );

  test('every fact has a known unit and numbers are never descriptive', () {
    for (final crop in guide.crops) {
      for (final fact in crop.facts) {
        expect(factUnits, contains(fact.unit), reason: fact.label.en);
        if (fact.isDescriptive) {
          expect(
            fact.value.pl + fact.value.en,
            isNot(matches(RegExp(r'\d'))),
            reason: fact.label.en,
          );
        }
      }
    }
  });

  test('winter wheat gives sowing-to-harvest days by sowing date', () {
    final facts = guide.byId('winter_wheat')!.factsOf(FactTopic.daysToHarvest);
    expect(facts.map((fact) => fact.duration!.minDays), [307, 299, 287]);
    for (final fact in facts) {
      expect(fact.unit, 'days');
      expect(fact.duration!.maxDays, fact.duration!.minDays);
      expect(fact.value.en, contains('${fact.duration!.min}'));
    }
    expect(guide.byId('carrot')!.factsOf(FactTopic.daysToHarvest), isEmpty);
  });

  test('care facts parse with their extra fields', () {
    final pest = CropGuide.parse(jsonEncode(withFact(pestFact())))
        .byId('carrot')!
        .factsOf(FactTopic.pest)
        .single;
    expect(pest.pestKind, PestKind.pest);
    expect(pest.latin, 'Chamaepsila rosae');
    expect(pest.isDescriptive, isTrue);

    final days = CropGuide.parse(jsonEncode(withFact(daysFact())))
        .byId('carrot')!
        .factsOf(FactTopic.daysToHarvest)
        .single;
    expect(days.duration!.unit, DurationUnit.days);
    expect((days.duration!.minDays, days.duration!.maxDays), (280, 307));

    final weeks = CropGuide.parse(
      jsonEncode(
        withFact({
          ...daysFact(),
          'value': {'pl': '10 tygodni', 'en': '10 weeks'},
          'unit': 'weeks',
          'duration': {'min': 10, 'max': 12, 'unit': 'weeks'},
        }),
      ),
    ).byId('carrot')!.factsOf(FactTopic.daysToHarvest).single;
    expect((weeks.duration!.minDays, weeks.duration!.maxDays), (70, 84));

    for (final topic in [
      'fertiliserOrganic',
      'fertiliserConventional',
      'tip',
    ]) {
      final fact = CropGuide.parse(jsonEncode(withFact(careFact(topic, {}))))
          .byId('carrot')!
          .facts
          .last;
      expect(fact.topic.name, topic);
      expect((fact.pestKind, fact.latin, fact.duration), (null, null, null));
    }
  });

  test('the minimal fixture parses', () {
    final parsed = CropGuide.parse(jsonEncode(minimalGuide()));
    expect(parsed.byId('carrot')!.facts.single.months, [4]);
  });

  test('new groups hold their crops', () {
    final groups = {
      CropGroup.fruitTree: fruitTreeIds,
      CropGroup.fruitShrub: fruitShrubIds,
      CropGroup.flower: flowerIds,
      CropGroup.meadow: ['flower_meadow'],
      CropGroup.ornamentalShrub: ornamentalShrubIds,
    };
    for (final MapEntry(key: group, value: ids) in groups.entries) {
      expect(
        guide.crops.where((crop) => crop.group == group).map((crop) => crop.id),
        unorderedEquals(ids),
        reason: group.name,
      );
    }
    for (final crop in guide.crops) {
      expect(
        crop.latin == null,
        crop.group == CropGroup.meadow,
        reason: crop.id,
      );
    }
  });

  test('every verified fact has a unit, a source and a reference', () {
    for (final crop in guide.crops.where((crop) => crop.isVerified)) {
      expect(crop.facts, isNotEmpty, reason: crop.id);
      for (final fact in crop.facts) {
        final where = '${crop.id} ${fact.topic.name} ${fact.label.en}';
        expect(factUnits, contains(fact.unit), reason: where);
        expect(guide.sourceById(fact.sourceId), isNotNull, reason: where);
        final reference = fact.sourceId.startsWith('rhs-')
            ? RegExp(r'\b[a-zA-Z]{2,}\b')
            : RegExp(r'\d');
        expect(fact.page, matches(reference), reason: where);
        if (fact.months.isNotEmpty) {
          expect(fact.topic.allowsMonths, isTrue, reason: where);
        }
        if (fact.unit.endsWith('/ha')) {
          expect(fact.context.en, contains('field scale'), reason: where);
          expect(fact.context.pl, contains('skala polowa'), reason: where);
        }
      }
    }
  });

  test('every crop and fact is written in Polish and English', () {
    for (final crop in guide.crops) {
      final texts = [
        crop.names,
        crop.notes,
        for (final fact in crop.facts) ...[
          fact.label,
          fact.value,
          fact.context,
        ],
      ];
      for (final text in texts) {
        expect(text.pl.trim(), isNotEmpty, reason: crop.id);
        expect(text.en.trim(), isNotEmpty, reason: crop.id);
      }
    }
    for (final source in guide.sources) {
      expect(source.licence.pl.trim(), isNotEmpty, reason: source.id);
      expect(source.licence.en.trim(), isNotEmpty, reason: source.id);
    }
  });

  test('perennial cards give a planting or pruning calendar and care', () {
    for (final id in perennialIds) {
      final crop = guide.byId(id)!;
      expect(crop.factsOf(FactTopic.planting), isNotEmpty, reason: id);
      expect(
        crop.factsOf(FactTopic.pruning).length +
            crop.factsOf(FactTopic.mowing).length,
        greaterThan(0),
        reason: id,
      );
      expect(crop.factsOf(FactTopic.soil), isNotEmpty, reason: id);
      expect(crop.factsOf(FactTopic.pest), isNotEmpty, reason: id);
      expect(crop.factsOf(FactTopic.protection), isNotEmpty, reason: id);
      expect(
        crop.facts.where((fact) => fact.months.isNotEmpty),
        isNotEmpty,
        reason: id,
      );
    }
    for (final id in meadowFlowerIds) {
      final crop = guide.byId(id)!;
      expect(crop.factsOf(FactTopic.flowering).single.months, isNotEmpty);
      expect(crop.factsOf(FactTopic.height).single.unit, 'cm');
    }
    for (final id in ['rose', 'tulip', 'dahlia']) {
      final crop = guide.byId(id)!;
      expect(crop.factsOf(FactTopic.planting), isNotEmpty, reason: id);
      expect(crop.factsOf(FactTopic.tip), isNotEmpty, reason: id);
      expect(guide.sourcesOf(crop).single.id, 'rhs-$id-2026');
    }
    final meadow = guide.byId('flower_meadow')!;
    expect(meadow.factsOf(FactTopic.mowing), isNotEmpty);
    expect(meadow.factsOf(FactTopic.seedingRate).single.unit, 'g/m²');
  });

  test('protection facts give timing only and name no product', () {
    final product = RegExp(
      r'\b(fungicyd|insektycyd|herbicyd|fungicide|insecticide|herbicide)',
      caseSensitive: false,
    );
    for (final crop in guide.crops) {
      for (final fact in crop.factsOf(FactTopic.protection)) {
        for (final text in [fact.label, fact.value, fact.context]) {
          expect(text.pl, isNot(matches(product)), reason: crop.id);
          expect(text.en, isNot(matches(product)), reason: crop.id);
        }
        expect(['l/ha', 'kg/ha', 'ml'], isNot(contains(fact.unit)));
      }
    }
  });

  test('new groups and calendar topics parse', () {
    final doc = minimalGuide();
    firstCrop(doc)
      ..['group'] = 'fruitTree'
      ..['facts'] = [
        for (final topic in [
          'planting',
          'pruning',
          'flowering',
          'mowing',
          'protection',
        ])
          careFact(topic, {
            'unit': 'date',
            'months': [3, 4],
          }),
        careFact('height', {
          'value': {'pl': '20–90 cm', 'en': '20–90 cm'},
          'unit': 'cm',
        }),
      ];
    final crop = CropGuide.parse(jsonEncode(doc)).byId('carrot')!;
    expect(crop.group, CropGroup.fruitTree);
    for (final topic in [
      FactTopic.planting,
      FactTopic.pruning,
      FactTopic.flowering,
      FactTopic.mowing,
      FactTopic.protection,
    ]) {
      expect(topic.allowsMonths, isTrue);
      expect(crop.factsOf(topic).single.months, [3, 4]);
    }
    expect(FactTopic.height.allowsMonths, isFalse);
    expect(crop.factsOf(FactTopic.height).single.unit, 'cm');
  });

  test('format 3 crop objects parse unchanged once the version is 4', () {
    final doc = minimalGuide();
    firstCrop(doc)['facts'] = <Object?>[
      ...firstCrop(doc)['facts'] as List,
      pestFact(),
      daysFact(),
      careFact('tip', {}),
    ];
    final crop = CropGuide.parse(jsonEncode(doc)).byId('carrot')!;
    expect(crop.latin, 'Daucus carota');
    expect(crop.facts, hasLength(4));
    doc['version'] = 3;
    expect(
      () => CropGuide.parse(jsonEncode(doc)),
      throwsA(isA<FormatException>()),
    );
  });

  test('a meadow has no Latin name and a source may have no year', () {
    final doc = minimalGuide();
    firstCrop(doc)
      ..['group'] = 'meadow'
      ..remove('latin');
    ((doc['sources'] as List).first as Map).remove('year');
    final parsed = CropGuide.parse(jsonEncode(doc));
    expect(parsed.byId('carrot')!.latin, isNull);
    expect(parsed.byId('carrot')!.group, CropGroup.meadow);
    expect(parsed.sources.single.year, isNull);
  });

  group('parse rejects', () {
    void rejects(String reason, void Function(Map<String, Object?> doc) edit) {
      test(reason, () {
        final doc = minimalGuide();
        edit(doc);
        expect(
          () => CropGuide.parse(jsonEncode(doc)),
          throwsA(isA<FormatException>()),
        );
      });
    }

    test('invalid JSON', () {
      expect(() => CropGuide.parse('{'), throwsA(isA<FormatException>()));
    });
    rejects('a wrong version', (doc) => doc['version'] = 1);
    rejects('a missing version', (doc) => doc.remove('version'));
    rejects('an unknown source id', (doc) => firstFact(doc)['sourceId'] = 'x');
    rejects(
      'a missing Polish name',
      (doc) => firstCrop(doc)['names'] = {'en': 'Carrot'},
    );
    rejects(
      'an empty English value',
      (doc) => firstFact(doc)['value'] = {'pl': 'kwiecień', 'en': ' '},
    );
    rejects('month 0', (doc) => firstFact(doc)['months'] = [0]);
    rejects('month 13', (doc) => firstFact(doc)['months'] = [13]);
    rejects('months on a non-calendar topic', (doc) {
      firstFact(doc)['topic'] = 'soil';
    });
    rejects('an unknown topic', (doc) => firstFact(doc)['topic'] = 'grafting');
    rejects('an unknown group', (doc) => firstCrop(doc)['group'] = 'orchard');
    rejects('a crop without a Latin name', (doc) {
      firstCrop(doc).remove('latin');
    });
    rejects('a meadow with a Latin name', (doc) {
      firstCrop(doc)['group'] = 'meadow';
    });
    rejects('a source year that is not a number', (doc) {
      ((doc['sources'] as List).first as Map)['year'] = '2023';
    });
    rejects('months on plant height', (doc) {
      firstFact(doc)
        ..['topic'] = 'height'
        ..['unit'] = 'cm';
    });
    rejects('an unknown status', (doc) => firstCrop(doc)['status'] = 'done');
    void rejectsFact(String reason, Map<String, Object?> fact) {
      test(reason, () {
        expect(
          () => CropGuide.parse(jsonEncode(withFact(fact))),
          throwsA(isA<FormatException>()),
        );
      });
    }

    rejects('a missing unit', (doc) => firstFact(doc).remove('unit'));
    rejects('an unknown unit', (doc) => firstFact(doc)['unit'] = 'furlong');
    rejects('a number in a descriptive value', (doc) {
      firstFact(doc)['unit'] = 'descriptive';
      firstFact(doc)['value'] = {'pl': '5 cm', 'en': '5 cm'};
    });
    rejectsFact('a pest without a kind', {...pestFact()}..remove('pestKind'));
    rejectsFact('an unknown pest kind', {...pestFact(), 'pestKind': 'weed'});
    rejectsFact(
      'a pest kind outside pests',
      careFact('tip', {'pestKind': 'pest'}),
    );
    rejectsFact(
      'a Latin name outside pests',
      careFact('tip', {'latin': 'X y'}),
    );
    rejectsFact('an empty Latin name', {...pestFact(), 'latin': ' '});
    rejectsFact(
      'days to harvest without a duration',
      {...daysFact()}..remove('duration'),
    );
    rejectsFact('a duration on another topic', {
      ...careFact('tip', {}),
      'duration': {'min': 1, 'max': 2, 'unit': 'days'},
    });
    rejectsFact('a duration ending before it starts', {
      ...daysFact(),
      'duration': {'min': 300, 'max': 200, 'unit': 'days'},
    });
    rejectsFact('a zero duration', {
      ...daysFact(),
      'duration': {'min': 0, 'max': 10, 'unit': 'days'},
    });
    rejectsFact('a duration without a unit', {
      ...daysFact(),
      'duration': {'min': 1, 'max': 2},
    });
    rejectsFact('a fact unit that differs from the duration unit', {
      ...daysFact(),
      'unit': 'weeks',
    });
    rejectsFact('an unknown key', careFact('tip', {'note': 'x'}));
    rejectsFact('a misspelt key', {...pestFact(), 'latinName': 'X y'});
    rejectsFact('an unknown duration key', {
      ...daysFact(),
      'duration': {'min': 1, 'max': 2, 'unit': 'days', 'step': 1},
    });
    rejects('an unknown crop key', (doc) => firstCrop(doc)['colour'] = 'x');
    rejects('an unknown source key', (doc) {
      ((doc['sources'] as List).first as Map<String, Object?>)['isbn'] = 'x';
    });
    rejects('a duplicate crop id', (doc) {
      (doc['crops'] as List).add(firstCrop(minimalGuide()));
    });
    rejects('a duplicate source id', (doc) {
      final sources = doc['sources'] as List;
      sources.add(sources.first);
    });
  });
}
