// Settings, season switching and the backup flow: palette and brightness,
// export through the Android document picker, preview of an import and
// confirmed replacement.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/garden_backup.dart';
import '../data/garden_database.dart';
import '../data/garden_snapshot.dart';
import '../data/providers.dart';
import '../ui/common/localized.dart';
import '../ui/common/sheets.dart';
import '../ui/forms/garden_forms.dart';
import 'palette_picker.dart';
import 'theme.dart';

const backupChannel = MethodChannel('pl.pipplot/backup');
const systemLanguage = 'system';

Future<void> showSeasonSheet(
  BuildContext context,
  WidgetRef ref,
  GardenSnapshot snapshot,
) {
  final repository = ref.read(repositoryProvider);
  final selected = snapshot.selectedSeason;
  return showSheet(
    context,
    context.t.seasons,
    Builder(
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final plot in snapshot.plots) ...[
            Text(plot.name, style: Theme.of(context).textTheme.titleLarge),
            Wrap(
              spacing: 8,
              children: [
                for (final season in snapshot.seasonsOfPlot(plot.id))
                  ChoiceChip(
                    label: Text('${season.harvestYear}'),
                    selected: season.id == selected?.id,
                    onSelected: (_) async {
                      await repository.selectSeason(season.id);
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                    },
                  ),
              ],
            ),
          ],
          if (selected != null && selected.harvestYear < 2200)
            OutlinedButton.icon(
              onPressed: () async {
                await repository.startNextSeason(selected.id);
                if (sheetContext.mounted) Navigator.pop(sheetContext);
              },
              icon: const Icon(Icons.calendar_month),
              label: Text(context.t.newSeason),
            ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(sheetContext);
              showPlotForm(context, ref);
            },
            icon: const Icon(Icons.add),
            label: Text(context.t.newPlot),
          ),
        ],
      ),
    ),
  );
}

Future<void> showSettingsSheet(
  BuildContext context,
  WidgetRef ref,
  GardenSnapshot snapshot,
) => showSheet(
  context,
  context.t.settings,
  Builder(
    builder: (sheetContext) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppearanceSettings(),
        const Divider(height: 32),
        choiceInput(
          context.t.language,
          snapshot.preferences.language ?? systemLanguage,
          {systemLanguage: context.t.system, 'pl': 'Polski', 'en': 'English'},
          (value) async {
            await ref
                .read(repositoryProvider)
                .setLanguage(value == systemLanguage ? null : value);
            if (sheetContext.mounted) Navigator.pop(sheetContext);
          },
        ),
        ListTile(
          leading: const Icon(Icons.map_outlined),
          title: Text(context.t.seasons),
          onTap: () {
            Navigator.pop(sheetContext);
            showSeasonSheet(context, ref, snapshot);
          },
        ),
        const Divider(),
        Text(context.t.backup, style: Theme.of(context).textTheme.titleLarge),
        ListTile(
          leading: const Icon(Icons.file_upload_outlined),
          title: Text(context.t.exportData),
          onTap: () {
            Navigator.pop(sheetContext);
            exportBackup(context, ref);
          },
        ),
        ListTile(
          leading: const Icon(Icons.restore_outlined),
          title: Text(context.t.importData),
          onTap: () {
            Navigator.pop(sheetContext);
            importBackup(context, ref);
          },
        ),
      ],
    ),
  ),
);

Future<void> exportBackup(BuildContext context, WidgetRef ref) async {
  try {
    final saved = await backupChannel.invokeMethod<bool>('save', {
      'content': await ref.read(backupProvider).exportJson(),
    });
    if (saved == true && context.mounted) {
      showMessage(context, context.t.exported);
    }
  } catch (_) {
    if (context.mounted) showMessage(context, context.t.backupError);
  }
}

Future<void> importBackup(BuildContext context, WidgetRef ref) async {
  try {
    final content = await backupChannel.invokeMethod<String>('open');
    if (content == null) return;
    final preview = await GardenBackup.preview(content);
    if (!context.mounted) return;
    final t = context.t;
    final counts =
        '${t.plots}: ${preview.plots.length} · ${t.beds}: ${preview.beds.length}\n'
        '${t.journal}: ${preview.jobs.length} · '
        '${t.harvests}: ${preview.harvests.length}';
    if (!await confirm(
      context,
      t.importData,
      t.replace,
      body: '$counts\n\n${t.restoreWarning}',
    )) {
      return;
    }
    await ref.read(backupProvider).restore(content);
    if (context.mounted) showMessage(context, t.restored);
  } catch (_) {
    if (context.mounted) showMessage(context, context.t.invalidBackup);
  }
}

class AppearanceSettings extends ConsumerWidget {
  const AppearanceSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (palette, brightness) = ref.watch(
      snapshotProvider.select((value) {
        final preferences = value.valueOrNull?.preferences;
        return (
          preferences?.palette ?? defaultPalette,
          preferences?.brightness ?? BrightnessMode.system,
        );
      }),
    );
    final repository = ref.read(repositoryProvider);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.t.appearance, style: textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(context.t.palette, style: textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final option in GardenPalette.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: PaletteOption(
              palette: option,
              selected: option == palette,
              onSelected: () => repository.setPalette(option),
            ),
          ),
        const SizedBox(height: 8),
        BrightnessChoice(
          selected: brightness,
          onSelected: repository.setBrightness,
        ),
      ],
    );
  }
}
