// Widget tests for the crop guide tab: search, the scrollable group chips (also at 200% text),
// detail sheet facts, month bar semantics, care and calendar sections (planting, pruning,
// mowing, protection), italic Latin names, draft cards, the "Add to a place" callback and
// Polish texts.
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pip_plot/app/theme.dart';
import 'package:pip_plot/guide/crop_guide.dart';
import 'package:pip_plot/guide/guide_tab.dart';
import 'package:pip_plot/l10n/strings.dart';
import 'package:pip_plot/ui/common/garden_icons.dart';

late CropGuide guide;

Future<void> pumpGuide(
  WidgetTester tester, {
  String locale = 'en',
  double textScale = 1,
  Size size = const Size(412, 915),
  void Function(String cropId)? onAdd,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(),
      locale: Locale(locale),
      supportedLocales: const [Locale('en'), Locale('pl')],
      localizationsDelegates: const [
        Strings.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: ListView(
          children: [GuideTab(guide: guide, onAddToPlace: onAdd ?? (_) {})],
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> openCard(WidgetTester tester, String name) async {
  await tester.ensureVisible(find.text(name));
  await tester.tap(find.text(name));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

Finder sheetScrollable() => find
    .descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable))
    .first;

void main() {
  setUpAll(() {
    guide = CropGuide.parse(File('assets/guide/crops.json').readAsStringSync());
  });

  testWidgets('search matches Polish and English names', (tester) async {
    await pumpGuide(tester, locale: 'pl');
    await tester.enterText(find.byType(TextField), 'pszenica');
    await tester.pump();
    expect(find.text('Pszenica ozima'), findsOneWidget);
    expect(find.text('Pszenica jara'), findsOneWidget);
    expect(find.text('Marchew'), findsNothing);

    await tester.enterText(find.byType(TextField), 'wheat');
    await tester.pump();
    expect(find.text('Pszenica ozima'), findsOneWidget);
    expect(find.text('Pszenica jara'), findsOneWidget);
    expect(find.text('Marchew'), findsNothing);

    await tester.enterText(find.byType(TextField), 'daucus');
    await tester.pump();
    expect(find.text('Marchew'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pump();
    expect(find.text('Brak pasujących upraw.'), findsOneWidget);
  });

  testWidgets('The guide icon strip fills the card at 200% text', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final font = FontLoader(serifFamily)
        ..addFont(rootBundle.load('assets/fonts/SourceSerif3.ttf'));
      await font.load();
    });
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpGuide(tester, locale: 'pl', size: const Size(360, 640));
    expect(find.text('Szukaj uprawy'), findsOneWidget);
    expect(
      find.text('Wpisz nazwę polską, angielską lub łacińską.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), 'rzodkiewka');
    await tester.pump();
    final title = find.text('Rzodkiewka');
    await tester.ensureVisible(title);
    await tester.pump();
    expect(tester.getSize(title).height, lessThan(64));
    final card = find.ancestor(of: title, matching: find.byType(Card));
    final icon = find.descendant(of: card, matching: find.byType(CropIcon));
    final strip = find
        .ancestor(of: icon, matching: find.byType(ColoredBox))
        .first;
    final illustration = find.descendant(
      of: card,
      matching: find.byType(CropBackdrop),
    );
    final iconRect = tester.getRect(strip);
    final illustrationRect = tester.getRect(illustration);
    expect(iconRect.width, closeTo(57.6, .001));
    expect(tester.getSize(icon).width, closeTo(43.2, .001));
    expect(tester.getSize(icon).height, closeTo(43.2, .001));
    expect(iconRect.top, illustrationRect.top);
    expect(iconRect.bottom, illustrationRect.bottom);
    expect(iconRect.right, illustrationRect.left);
    expect(tester.takeException(), isNull);
  });

  testWidgets('group chips filter vegetables and field crops', (tester) async {
    await pumpGuide(tester);
    await tester.ensureVisible(find.text('Field crops'));
    await tester.tap(find.text('Field crops'));
    await tester.pump();
    expect(find.text('Winter wheat'), findsOneWidget);
    expect(find.text('Spring wheat'), findsOneWidget);
    expect(find.text('Carrot'), findsNothing);

    await tester.ensureVisible(find.text('Vegetables'));
    await tester.tap(find.text('Vegetables'));
    await tester.pump();
    expect(find.text('Carrot'), findsOneWidget);
    expect(find.text('Winter wheat'), findsNothing);
  });

  testWidgets('carrot sheet shows facts, sources and month bar semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpGuide(tester);
    await openCard(tester, 'Carrot');
    expect(
      find.bySemanticsLabel(
        'Sowing for harvest by end of July: February, March, April',
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('1.5–2.5 cm'),
      300,
      scrollable: sheetScrollable(),
    );
    expect(find.text('Sowing depth'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Storage conditions'),
      300,
      scrollable: sheetScrollable(),
    );
    expect(
      find.bySemanticsLabel('Harvest for storage: September, October'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Sources'),
      300,
      scrollable: sheetScrollable(),
    );
    expect(
      find.text(
        'https://www.gov.pl/attachment/2b811735-41f9-4c04-a61b-7f939594c0f8',
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('a partial card shows field values and their scope', (
    tester,
  ) async {
    await pumpGuide(tester);
    await openCard(tester, 'Radish');
    expect(
      find.textContaining('Polish growing dates are still under review'),
      findsOneWidget,
    );
    expect(find.text('Height in the FAO model'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Effective rooting depth'),
      260,
      scrollable: sheetScrollable(),
      continuous: true,
    );
    expect(find.text('0.3–0.5 m'), findsOneWidget);
    expect(find.text('Sowing'), findsNothing);
  });

  testWidgets('Add to a place closes the sheet and reports the crop id', (
    tester,
  ) async {
    final added = <String>[];
    await pumpGuide(tester, onAdd: added.add);
    await openCard(tester, 'Carrot');
    final button = find.text('Add to a place');
    await tester.scrollUntilVisible(button, 400, scrollable: sheetScrollable());
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(added, ['carrot']);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('Polish locale shows Polish facts and month names', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpGuide(tester, locale: 'pl');
    expect(find.text('Wszystkie'), findsOneWidget);
    await openCard(tester, 'Marchew');
    expect(find.text('Notatki uprawowe'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Siew na zbiór do końca lipca: luty, marzec, kwiecień',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Źródło: Metodyka'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('1,5–2,5 cm'),
      300,
      scrollable: sheetScrollable(),
    );
    expect(find.text('Głębokość siewu'), findsWidgets);
    semantics.dispose();
  });

  testWidgets('winter wheat shows both grain moisture sections', (
    tester,
  ) async {
    await pumpGuide(tester);
    await openCard(tester, 'Winter wheat');
    for (final heading in [
      'Grain moisture at harvest',
      'Grain moisture for storage',
    ]) {
      await tester.scrollUntilVisible(
        find.text(heading),
        300,
        scrollable: sheetScrollable(),
      );
      expect(find.text(heading), findsOneWidget);
    }
  });

  testWidgets('carrot sheet shows fertilising, pests and tips sections', (
    tester,
  ) async {
    await pumpGuide(tester);
    await openCard(tester, 'Carrot');
    for (final text in [
      'Organic fertilising',
      'Green manure instead of fresh manure',
      'Conventional fertilising',
      'Nitrogen by intended use',
      'Pests and diseases',
      'registered for this crop, exactly as its label',
      'Carrot fly',
      'Pest · Chamaepsila rosae',
      'Disease · Botrytis cinerea',
      'Tips',
      'Stale seedbed',
    ]) {
      final finder = find.textContaining(text);
      await tester.scrollUntilVisible(
        finder,
        300,
        scrollable: sheetScrollable(),
        continuous: true,
      );
      expect(finder, findsOneWidget, reason: text);
    }
  });

  testWidgets('Polish care sections and wheat sowing-to-harvest days', (
    tester,
  ) async {
    await pumpGuide(tester, locale: 'pl');
    await openCard(tester, 'Pszenica ozima');
    for (final text in [
      'Od siewu do zbioru',
      '307 dni',
      'Nawożenie ekologiczne',
      'Nawożenie konwencjonalne',
      'Szkodniki i choroby',
      'Choroba · Puccinia striiformis',
      'Porady',
      'Sprawdź kiełkowanie w domu',
    ]) {
      await tester.scrollUntilVisible(
        find.text(text),
        300,
        scrollable: sheetScrollable(),
        continuous: true,
      );
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  Future<void> tapChip(WidgetTester tester, String label) async {
    final chip = find.widgetWithText(ChoiceChip, label);
    await tester.ensureVisible(chip);
    await tester.pump();
    await tester.tap(chip);
    await tester.pump();
  }

  testWidgets(
    'group chips filter fruit trees, soft fruit, flowers and meadows',
    (tester) async {
      await pumpGuide(tester);
      await tapChip(tester, 'Fruit trees');
      for (final name in [
        'Apple',
        'Sour cherry',
        'Plum',
        'Pear',
        'Sweet cherry',
      ]) {
        expect(find.text(name), findsOneWidget, reason: name);
      }
      expect(find.text('Carrot'), findsNothing);
      expect(find.text('Strawberry'), findsNothing);

      await tapChip(tester, 'Soft fruit');
      expect(find.text('Strawberry'), findsOneWidget);
      expect(find.text('Blackcurrant'), findsOneWidget);
      expect(find.text('Apple'), findsNothing);

      await tapChip(tester, 'Flowers');
      expect(find.text('Corn poppy'), findsOneWidget);
      expect(find.text('Rose'), findsOneWidget);
      expect(find.text('Flower meadow'), findsNothing);

      await tapChip(tester, 'Flower meadows');
      expect(find.text('Flower meadow'), findsOneWidget);
      expect(find.text('Corn poppy'), findsNothing);
    },
  );

  testWidgets('chips row scrolls at 200% text without overflow', (
    tester,
  ) async {
    await pumpGuide(tester, locale: 'pl', textScale: 2);
    expect(tester.takeException(), isNull);
    await tapChip(tester, 'Łąki kwietne');
    expect(tester.takeException(), isNull);
    expect(find.text('Łąka kwietna'), findsOneWidget);
    expect(find.text('Marchew'), findsNothing);
    final chip = tester.getSize(
      find.widgetWithText(ChoiceChip, 'Łąki kwietne'),
    );
    expect(chip.height, greaterThanOrEqualTo(48));
  });

  testWidgets(
    'apple sheet shows planting, pruning and the protection calendar',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpGuide(tester);
      await tapChip(tester, 'Fruit trees');
      await openCard(tester, 'Apple');
      expect(find.text('Malus domestica'), findsWidgets);
      for (final finder in [
        find.text('Planting'),
        find.text('Pruning'),
        find.text('Summer pruning'),
        find.bySemanticsLabel('Fruit harvest: August, September, October'),
        find.text('Protection calendar'),
        find.textContaining('use only a product registered for this crop'),
        find.text('Codling moth traps'),
        find.text('Fruitlet thinning'),
      ]) {
        await tester.scrollUntilVisible(
          finder,
          300,
          scrollable: sheetScrollable(),
        );
        expect(finder, findsOneWidget);
      }
      semantics.dispose();
    },
  );

  testWidgets('meadow sheet shows mowing and a source without a year', (
    tester,
  ) async {
    await pumpGuide(tester, locale: 'pl');
    await tapChip(tester, 'Łąki kwietne');
    await openCard(tester, 'Łąka kwietna');
    for (final text in [
      'Koszenie',
      'Łąka wieloletnia',
      'Źródła',
      'Zintegrowana Platforma Edukacyjna (zpe.gov.pl), Ministerstwo Edukacji',
      'Ojcowski Park Narodowy, 2022',
    ]) {
      await tester.scrollUntilVisible(
        find.text(text),
        300,
        scrollable: sheetScrollable(),
      );
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('only the Latin name of a pest is italic, "spp." is not', (
    tester,
  ) async {
    await pumpGuide(tester);
    await openCard(tester, 'Winter wheat');
    final finder = find.text('Disease · Fusarium spp.');
    await tester.scrollUntilVisible(finder, 300, scrollable: sheetScrollable());
    final spans = (tester.widget<Text>(finder).textSpan! as TextSpan).children!
        .cast<TextSpan>();
    expect(
      [for (final span in spans) (span.text, span.style?.fontStyle)],
      [
        ('Disease', null),
        (' · ', null),
        ('Fusarium', FontStyle.italic),
        (' spp.', null),
      ],
    );
  });
}
