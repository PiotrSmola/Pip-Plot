// Verifies seasonal appearance choices, persistence and readable accents.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pip_plot/app/theme.dart';
import 'package:pip_plot/data/garden_database.dart';
import 'package:pip_plot/data/garden_repository.dart';
import 'package:pip_plot/ui/common/season_scene.dart';

import 'app_flow_test.dart' show loadGuide, openOverflow, pumpApp;

void main() {
  test('All seasonal accents preserve the base palette and text contrast', () {
    for (final brightness in Brightness.values) {
      final original = buildTheme(brightness: brightness);
      for (final palette in GardenPalette.values) {
        final theme = buildTheme(brightness: brightness, palette: palette);
        expect(theme.scaffoldBackgroundColor, original.scaffoldBackgroundColor);
        expect(theme.colorScheme.primary, original.colorScheme.primary);
        final fill = theme.colorScheme.secondaryContainer.computeLuminance();
        final text = theme.colorScheme.onSecondaryContainer.computeLuminance();
        final ratio =
            (math.max(fill, text) + .05) / (math.min(fill, text) + .05);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: '$palette $brightness',
        );
      }
    }
  });

  testWidgets(
    'A saved seasonal style paints behind the whole page across tabs',
    (tester) async {
      final db = await pumpApp(tester, await loadGuide(tester));
      expect(
        tester.widget<SeasonScene>(find.byType(SeasonScene)).palette,
        GardenPalette.spring,
      );
      final appearance = find.text('Garden style');
      await tester.ensureVisible(appearance);
      await tester.tap(appearance);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(SeasonScene),
        ),
        findsNWidgets(3),
      );
      final autumn = find.text('Autumn');
      await tester.ensureVisible(autumn);
      await tester.tap(autumn);
      await tester.pumpAndSettle();
      expect(
        (await GardenRepository(db).loadSnapshot()).preferences.palette,
        GardenPalette.autumn,
      );
      expect(
        tester.widget<SeasonScene>(find.byType(SeasonScene)).palette,
        GardenPalette.autumn,
      );
      final background = find.byType(SeasonPageBackground);
      final screen = Offset.zero & const Size(412, 915);
      expect(tester.getRect(background), screen);
      await openOverflow(tester, 'Crop guide');
      expect(tester.getRect(background), screen);
      expect(find.byType(SeasonScene), findsOneWidget);
      expect(
        find.ancestor(of: background, matching: find.byType(ListView)),
        findsNothing,
      );
    },
  );
}
