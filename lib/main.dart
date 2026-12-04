import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/garden.dart';
import 'data/providers.dart';
import 'l10n/strings.dart';
import 'screens/atlas.dart';
import 'screens/forms.dart';
import 'screens/plan.dart';
import 'screens/records.dart';

const appLocalizationsDelegates = <LocalizationsDelegate<Object?>>[
  Strings.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
];

void main() => runApp(const ProviderScope(child: PipPlot()));

class PipPlot extends ConsumerWidget {
  const PipPlot({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language =
        ref.watch(gardenProvider).valueOrNull?.prefs['language'] as String?;
    final theme = ThemeData(
      useMaterial3: true,
      fontFamily: 'DM Sans',
      scaffoldBackgroundColor: paper,
      colorScheme: ColorScheme.fromSeed(
        seedColor: moss,
        primary: moss,
        surface: paper,
        onSurface: ink,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xfffffdf7),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: line),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: paper,
        foregroundColor: ink,
        scrolledUnderElevation: 0,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: paper,
        indicatorColor: Color(0xffdee7ce),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xfffffdf7),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
    );
    return MaterialApp(
      title: 'Pip & Plot',
      debugShowCheckedModeBanner: false,
      locale: language == null ? null : Locale(language),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: const [Locale('en'), Locale('pl')],
      theme: theme.copyWith(
        textTheme: theme.textTheme.copyWith(
          headlineMedium: const TextStyle(
            fontFamily: serif,
            fontSize: 36,
            height: 1.13,
            color: ink,
          ),
          headlineSmall: const TextStyle(
            fontFamily: serif,
            fontSize: 27,
            color: ink,
          ),
          titleLarge: const TextStyle(
            fontFamily: serif,
            fontSize: 22,
            color: ink,
          ),
        ),
      ),
      home: const Home(),
    );
  }
}

class Home extends ConsumerStatefulWidget {
  const Home({super.key});
  @override
  ConsumerState<Home> createState() => _HomeState();
}

class _HomeState extends ConsumerState<Home> {
  int index = 0;
  @override
  Widget build(BuildContext context) {
    final c = context,
        s = ref.watch(gardenProvider),
        guide = ref.watch(guideProvider);
    final titles = [c.t.gardenTitle, c.t.journal, c.t.harvests, c.t.atlas];
    final state = s.valueOrNull, g = guide.valueOrNull;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.spa_outlined, color: moss),
            SizedBox(width: 8),
            Text(
              'Pip & Plot',
              style: TextStyle(fontFamily: serif, fontSize: 25, color: ink),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: c.t.settings,
            onPressed: state == null ? null : () => settings(c, state),
            icon: const Icon(Icons.tune),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: state == null || g == null
            ? (s.hasError || guide.hasError
                  ? Center(
                      child: TextButton(
                        onPressed: () {
                          ref.invalidate(gardenProvider);
                          ref.invalidate(guideProvider);
                        },
                        child: Text('${c.t.loadError} ${c.t.retry}'),
                      ),
                    )
                  : const Center(child: CircularProgressIndicator()))
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView(
                    key: PageStorageKey((index, state.season?['id'])),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                    children: [
                      if (state.plot != null && index != 3)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                            ),
                            onPressed: () => seasons(c, state),
                            icon: const Icon(
                              Icons.location_on_outlined,
                              size: 18,
                            ),
                            label: Text(
                              "${state.plot!['name']}  ·  ${state.season!['year']}  ▾",
                            ),
                          ),
                        ),
                      Text(
                        titles[index],
                        style: Theme.of(c).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 18),
                      switch (index) {
                        0 => GardenPlan(
                          state,
                          g,
                          key: ValueKey(state.season?['id']),
                        ),
                        1 => Journal(state, key: ValueKey(state.season?['id'])),
                        2 => Harvests(state, g),
                        _ => Atlas(state, g),
                      },
                    ],
                  ),
                ),
              ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: line)),
        ),
        child: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (v) => setState(() => index = v),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.grid_view_outlined),
              label: c.t.plan,
            ),
            NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              label: c.t.journal,
            ),
            NavigationDestination(
              icon: const Icon(Icons.shopping_basket_outlined),
              label: c.t.harvests,
            ),
            NavigationDestination(
              icon: const Icon(Icons.eco_outlined),
              label: c.t.atlas,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> seasons(BuildContext c, GardenState s) => sheet(
    c,
    c.t.seasons,
    Builder(
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final plot in s.all('plots')) ...[
            Text(plot['name'], style: Theme.of(c).textTheme.titleLarge),
            Wrap(
              spacing: 8,
              children: [
                for (final year in s.where('seasons', 'plot', plot['id']))
                  ChoiceChip(
                    label: Text("${year['year']}"),
                    selected: year['id'] == s.season?['id'],
                    onSelected: (_) async {
                      await ref.read(databaseProvider).selectSeason(year['id']);
                      ref.invalidate(gardenProvider);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
              ],
            ),
          ],
          if (s.season != null && s.season!['year'] < 2200)
            OutlinedButton.icon(
              onPressed: () async {
                await ref.read(databaseProvider).nextSeason(s.season!['id']);
                ref.invalidate(gardenProvider);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              icon: const Icon(Icons.calendar_month),
              label: Text(c.t.newSeason),
            ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              plotForm(c, ref);
            },
            icon: const Icon(Icons.add),
            label: Text(c.t.newPlot),
          ),
        ],
      ),
    ),
  );
  Future<void> settings(BuildContext c, GardenState s) => sheet(
    c,
    c.t.settings,
    Builder(
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          choice(
            c.t.language,
            s.prefs['language'] as String? ?? 'system',
            {'system': c.t.system, 'pl': 'Polski', 'en': 'English'},
            (v) async {
              await ref
                  .read(databaseProvider)
                  .language(v == 'system' ? null : v);
              ref.invalidate(gardenProvider);
              if (ctx.mounted) Navigator.pop(ctx);
            },
          ),
          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: Text(c.t.seasons),
            onTap: () {
              Navigator.pop(ctx);
              seasons(c, s);
            },
          ),
          const Divider(),
          Text(c.t.backup, style: Theme.of(c).textTheme.titleLarge),
          ListTile(
            leading: const Icon(Icons.file_upload_outlined),
            title: Text(c.t.exportData),
            onTap: () {
              Navigator.pop(ctx);
              backup(c, false);
            },
          ),
          ListTile(
            leading: const Icon(Icons.restore_outlined),
            title: Text(c.t.importData),
            onTap: () {
              Navigator.pop(ctx);
              backup(c, true);
            },
          ),
        ],
      ),
    ),
  );
  Future<void> backup(BuildContext c, bool restore) async {
    const channel = MethodChannel('pl.pipplot/backup');
    final db = ref.read(databaseProvider);
    try {
      if (!restore) {
        final saved = await channel.invokeMethod<bool>('save', {
          'content': await db.exportJson(),
        });
        if (saved == true && c.mounted) message(c, c.t.exported);
      } else {
        final content = await channel.invokeMethod<String>('open');
        if (content == null) return;
        final preview = await GardenDb.preview(content);
        if (!c.mounted) return;
        final counts =
            "${c.t.plots}: ${preview.all('plots').length} · ${c.t.beds}: ${preview.all('beds').length}\n${c.t.journal}: ${preview.all('jobs').length} · ${c.t.harvests}: ${preview.all('harvests').length}";
        if (!await confirm(
          c,
          c.t.importData,
          c.t.replace,
          body: '$counts\n\n${c.t.restoreWarning}',
        )) {
          return;
        }
        await db.restore(content);
        ref.invalidate(gardenProvider);
        if (c.mounted) message(c, c.t.restored);
      }
    } catch (_) {
      if (c.mounted) message(c, restore ? c.t.invalidBackup : c.t.backupError);
    }
  }
}
