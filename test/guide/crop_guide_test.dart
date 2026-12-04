// Checks the bundled crop guide asset against the version 2 format and the parser's rejection of bad input.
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
  'version': 2,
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

  test('only carrot and winter wheat are verified, drafts carry no facts', () {
    for (final crop in guide.crops) {
      final verified = crop.id == 'carrot' || crop.id == 'winter_wheat';
      expect(crop.isVerified, verified, reason: crop.id);
      if (!verified) expect(crop.facts, isEmpty, reason: crop.id);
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
    rejects('a duplicate crop id', (doc) {
      (doc['crops'] as List).add(firstCrop(minimalGuide()));
    });
    rejects('a duplicate source id', (doc) {
      final sources = doc['sources'] as List;
      sources.add(sources.first);
    });
  });
}
