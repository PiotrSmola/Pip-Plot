// App entry point: Riverpod scope, theme, Polish and English localization and
// the language override stored in the garden preferences.
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/home_screen.dart';
import 'app/theme.dart';
import 'data/garden_database.dart' show BrightnessMode;
import 'data/providers.dart';
import 'l10n/strings.dart';

const appLocalizationsDelegates = <LocalizationsDelegate<Object?>>[
  Strings.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
];

const supportedLanguages = [Locale('en'), Locale('pl')];

void main() => runApp(const ProviderScope(child: PipPlot()));

class PipPlot extends ConsumerWidget {
  const PipPlot({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(
      snapshotProvider.select((value) => value.valueOrNull?.preferences),
    );
    final language = preferences?.language;
    return MaterialApp(
      title: 'Pip & Plot',
      debugShowCheckedModeBanner: false,
      locale: language == null ? null : Locale(language),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: supportedLanguages,
      theme: buildTheme(palette: preferences?.palette),
      darkTheme: buildTheme(
        brightness: Brightness.dark,
        palette: preferences?.palette,
      ),
      themeMode: switch (preferences?.brightness) {
        BrightnessMode.light => ThemeMode.light,
        BrightnessMode.dark => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      home: const HomeScreen(),
    );
  }
}
