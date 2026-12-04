// App entry point: Riverpod scope, the palette and brightness chosen in the
// garden preferences, Polish and English localization with the language
// override, and the first-launch palette picker before the home screen.
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/home_screen.dart';
import 'app/palette_picker.dart';
import 'app/theme.dart';
import 'data/garden_database.dart';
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
    final (language, palette, brightness) = ref.watch(
      snapshotProvider.select((value) {
        final preferences = value.valueOrNull?.preferences;
        return (
          preferences?.language,
          preferences?.palette ?? defaultPalette,
          preferences?.brightness ?? BrightnessMode.system,
        );
      }),
    );
    return MaterialApp(
      title: 'Pip & Plot',
      debugShowCheckedModeBanner: false,
      locale: language == null ? null : Locale(language),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: supportedLanguages,
      theme: buildTheme(palette: palette),
      darkTheme: buildTheme(palette: palette, brightness: Brightness.dark),
      themeMode: themeModeOf(brightness),
      home: const AppGate(),
    );
  }
}

class AppGate extends ConsumerWidget {
  const AppGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final needsPalette = ref.watch(
      snapshotProvider.select(
        (value) =>
            value.valueOrNull?.preferences.palette == null &&
            value.valueOrNull != null,
      ),
    );
    return needsPalette ? const PalettePickerScreen() : const HomeScreen();
  }
}
