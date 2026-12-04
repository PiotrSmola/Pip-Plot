// Tool suggestions for each kind of work: catalogue completeness in both
// languages and the "Useful tools" section of the job form in PL and EN.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pip_plot/app/theme.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/providers.dart';
import 'package:pip_plot/guide/crop_guide.dart';
import 'package:pip_plot/l10n/strings.dart';
import 'package:pip_plot/main.dart';
import 'package:pip_plot/ui/common/job_tools.dart';
import 'package:pip_plot/ui/common/job_tools_section.dart';

import '../data/garden_test_setup.dart';

Future<void> pumpJournal(WidgetTester tester, String language) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final setup = await tester.runAsync(() async {
    final fixture = await GardenFixture.create();
    await fixture.repository.setLanguage(language);
    final data = await rootBundle.loadString('assets/guide/crops.json');
    return (fixture, CropGuide.parse(data));
  });
  final (fixture, guide) = setup!;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(fixture.db),
        cropGuideProvider.overrideWith((ref) async => guide),
      ],
      child: const PipPlot(),
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await fixture.db.close();
  });
}

Future<void> tapText(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  final languages = {
    'en': lookupStrings(const Locale('en')),
    'pl': lookupStrings(const Locale('pl')),
  };

  test('Every kind of work suggests at least two tools', () {
    for (final kind in WorkKind.values) {
      expect(
        jobToolCatalogue.containsKey(kind.name),
        isTrue,
        reason: kind.name,
      );
      expect(toolsForWork(kind).garden.length, greaterThanOrEqualTo(2));
    }
    for (final kind in futureWorkKinds) {
      expect(jobToolCatalogue[kind]?.all.length, greaterThanOrEqualTo(2));
    }
    expect(jobToolCatalogue.keys.toSet(), {
      for (final kind in WorkKind.values) kind.name,
      ...futureWorkKinds,
    });
  });

  test('Every tool is used and has a name and a description in PL and EN', () {
    final used = {for (final tools in jobToolCatalogue.values) ...tools.all};
    expect(used, GardenTool.values.toSet());
    final en = languages['en']!;
    final pl = languages['pl']!;
    for (final tool in GardenTool.values) {
      for (final t in languages.values) {
        expect(toolName(tool, t).trim(), isNotEmpty, reason: tool.name);
        expect(toolUse(tool, t).trim(), isNotEmpty, reason: tool.name);
        expect(toolUse(tool, t), isNot(matches(RegExp(r'\d'))));
      }
      expect(toolName(tool, pl), isNot(toolName(tool, en)), reason: tool.name);
      expect(toolUse(tool, pl), isNot(toolUse(tool, en)), reason: tool.name);
    }
  });

  testWidgets('Selecting a kind in the job form shows its tools in English', (
    tester,
  ) async {
    await pumpJournal(tester, 'en');
    await tapText(tester, 'Journal');
    await tapText(tester, 'Add work');
    await tapText(tester, 'Useful tools');
    expect(find.text('Watering can with a rose'), findsOneWidget);
    expect(find.text('Small field'), findsOneWidget);
    expect(find.text('Sprinkler'), findsOneWidget);
    await tapText(tester, 'Watering');
    await tapText(tester, 'Weeding');
    expect(find.text('Watering can with a rose'), findsNothing);
    expect(find.text('Draw hoe'), findsNothing);
    await tapText(tester, 'Useful tools');
    expect(find.text('Draw hoe'), findsOneWidget);
    expect(find.text('Stirrup hoe'), findsOneWidget);
    await tapText(tester, 'Weeding');
    await tapText(tester, 'Other task');
    await tapText(tester, 'Useful tools');
    expect(find.text('Gloves'), findsOneWidget);
    expect(find.text('Small field'), findsNothing);
  });

  testWidgets('Selecting a kind in the job form shows its tools in Polish', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      await pumpJournal(tester, 'pl');
      await tapText(tester, 'Dziennik');
      await tapText(tester, 'Dodaj pracę');
      await tapText(tester, 'Przydatne narzędzia');
      expect(find.text('Konewka z sitkiem'), findsOneWidget);
      expect(find.text('Linia kroplująca'), findsNWidgets(2));
      await tapText(tester, 'Podlewanie');
      await tapText(tester, 'Pielenie');
      await tapText(tester, 'Przydatne narzędzia');
      expect(find.text('Motyka'), findsOneWidget);
      expect(find.text('Pazurki'), findsOneWidget);
      expect(find.text('Kultywator z długim trzonkiem'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'^Motyka\nPodcina chwasty')),
        findsOneWidget,
      );
      await tapText(tester, 'Pielenie');
      await tapText(tester, 'Nawożenie');
      await tapText(tester, 'Przydatne narzędzia');
      expect(find.text('Rozsiewacz'), findsOneWidget);
      expect(find.text('Taczka'), findsNWidgets(2));
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('The tools section fits a narrow phone at 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        locale: const Locale('pl'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: supportedLanguages,
        home: MediaQuery.withClampedTextScaling(
          minScaleFactor: 2,
          maxScaleFactor: 2,
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: JobToolsSection(tools: toolsForWork(WorkKind.water)),
            ),
          ),
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(ExpansionTile)).height,
      greaterThanOrEqualTo(48),
    );
    await tester.tap(find.text('Przydatne narzędzia'));
    await tester.pumpAndSettle();
    expect(find.text('Ogród przydomowy'), findsOneWidget);
    expect(find.text('Małe pole'), findsOneWidget);
    expect(find.text('Wąż z pistoletem zraszającym'), findsOneWidget);
    expect(find.text('Zraszacz'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(JobToolsSection),
        matching: find.byWidgetPredicate(
          (widget) => widget is Icon && widget.semanticLabel != null,
        ),
      ),
      findsNothing,
    );
  });
}
