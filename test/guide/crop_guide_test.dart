// Checks the bundled crop guide asset against the version 3 format and the parser's rejection of bad input.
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
];

Map<String, Object?> minimalGuide() => {
  'version': 3,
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

  test('the asset holds exactly the twelve stable crop ids', () {
    expect(guide.crops.map((crop) => crop.id), unorderedEquals(cropIds));
    for (final id in cropIds) {
      expect(guide.byId(id), isNotNull, reason: id);
    }
  });

  test('the ten partial cards contain sourced field reference facts', () {
    for (final crop in guide.crops) {
      final verified = crop.id == 'carrot' || crop.id == 'winter_wheat';
      expect(crop.isVerified, verified, reason: crop.id);
      if (verified) continue;
      expect(crop.facts.map((fact) => fact.topic), [
        FactTopic.height,
        FactTopic.rootDepth,
        FactTopic.water,
      ], reason: crop.id);
      for (final fact in crop.facts) {
        expect(guide.sourceById(fact.sourceId)?.id, 'fao56-1998');
        expect(fact.months, isEmpty, reason: crop.id);
      }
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

  test('verified cards cover sowing and harvest with resolvable sources', () {
    for (final crop in guide.crops.where((crop) => crop.isVerified)) {
      expect(crop.factsOf(FactTopic.sowing), isNotEmpty, reason: crop.id);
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

  test('verified cards carry fertilising, pests and tips with sources', () {
    for (final crop in guide.crops.where((crop) => crop.isVerified)) {
      for (final topic in careTopics) {
        final facts = crop.factsOf(topic);
        expect(facts, isNotEmpty, reason: '${crop.id} ${topic.name}');
        for (final fact in facts) {
          final where = '${crop.id} ${topic.name} ${fact.label.en}';
          expect(guide.sourceById(fact.sourceId), isNotNull, reason: where);
          expect(fact.page, matches(RegExp(r'\d')), reason: where);
          for (final text in [fact.label, fact.value, fact.context]) {
            expect(text.pl.trim(), isNotEmpty, reason: where);
            expect(text.en.trim(), isNotEmpty, reason: where);
          }
          expect(fact.months, isEmpty, reason: where);
          expect(fact.duration, isNull, reason: where);
          expect(fact.pestKind != null, topic == FactTopic.pest, reason: where);
        }
      }
      final kinds = crop.factsOf(FactTopic.pest).map((fact) => fact.pestKind);
      expect(kinds, containsAll(PestKind.values), reason: crop.id);
    }
  });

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
    rejects('an unknown topic', (doc) => firstFact(doc)['topic'] = 'pruning');
    rejects('an unknown group', (doc) => firstCrop(doc)['group'] = 'tree');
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
