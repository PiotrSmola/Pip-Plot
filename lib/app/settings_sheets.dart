// Settings, season switching, plot editing and the backup flow: export through the Android
// document picker, preview of an import and confirmed replacement.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/garden_backup.dart';
import '../data/garden_database.dart' show BrightnessMode;
import '../data/garden_snapshot.dart';
import '../data/providers.dart';
import '../ui/common/garden_icons.dart';
import '../ui/common/garden_palette_sheet.dart';
import '../ui/common/localized.dart';
import '../ui/common/measures.dart';
import '../ui/common/sheets.dart';
import '../ui/journal/job_photos.dart';
import '../ui/ornamental/ornamental_tab.dart';
import '../ui/forms/garden_forms.dart';

const backupChannel = MethodChannel('pl.pipplot/backup');
const systemLanguage = 'system';

Future<void> showSeasonSheet(
  BuildContext context,
  WidgetRef ref,
  GardenSnapshot snapshot,
) {
  final repository = ref.read(repositoryProvider);
  final selected = snapshot.selectedSeason;
  final previous = selected == null
      ? null
      : snapshot
            .seasonsOfPlot(selected.plotId)
            .where((season) => season.harvestYear < selected.harvestYear)
            .lastOrNull;
  return showSheet(
    context,
    context.t.seasons,
    Builder(
      builder: (sheetContext) => Column(
        spacing: 10,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final plot in snapshot.plots) ...[
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plot.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        plot.ornamental
                            ? context.t.ornamentalCollection
                            : plotSizeLabel(context, plot),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: context.t.editPlot,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    if (plot.ornamental) {
                      showCollectionForm(context, ref, plot: plot);
                    } else {
                      showPlotEditForm(context, ref, plot);
                    }
                  },
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final season in snapshot.seasonsOfPlot(plot.id))
                  ChoiceChip(
                    label: Text('${season.harvestYear}'),
                    selected: season.id == selected?.id,
                    labelStyle: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(
                          color: season.id == selected?.id
                              ? Theme.of(context).colorScheme.onPrimary
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                    onSelected: (_) async {
                      await repository.selectSeason(season.id);
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                    },
                  ),
              ],
            ),
          ],
          if (previous != null)
            OutlinedButton.icon(
              onPressed: () async {
                await repository.selectSeason(previous.id);
                if (sheetContext.mounted) Navigator.pop(sheetContext);
              },
              icon: const Icon(Icons.history),
              label: Text(context.t.previousSeason(previous.harvestYear)),
            ),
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
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(sheetContext);
              showCollectionForm(context, ref);
            },
            icon: const Icon(Icons.local_florist_outlined),
            label: Text(context.t.newCollection),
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
        const SizedBox(height: 12),
        choiceInput(
          context.t.appearance,
          snapshot.preferences.brightness,
          {
            BrightnessMode.system: context.t.appearanceSystem,
            BrightnessMode.light: context.t.appearanceLight,
            BrightnessMode.dark: context.t.appearanceDark,
          },
          (value) async {
            await ref.read(repositoryProvider).setBrightness(value);
            if (sheetContext.mounted) Navigator.pop(sheetContext);
          },
        ),
        const SizedBox(height: 12),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ListTile(
                leading: const GardenStamp(Icon(Icons.palette_outlined)),
                trailing: const Icon(Icons.chevron_right),
                title: Text(context.t.gardenPalette),
                onTap: () {
                  Navigator.pop(sheetContext);
                  showGardenPaletteSheet(
                    context,
                    ref,
                    snapshot.preferences.palette,
                  );
                },
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const GardenStamp(Icon(Icons.map_outlined)),
                trailing: const Icon(Icons.chevron_right),
                title: Text(context.t.seasons),
                onTap: () {
                  Navigator.pop(sheetContext);
                  showSeasonSheet(context, ref, snapshot);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(context.t.backup, style: Theme.of(context).textTheme.titleLarge),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ListTile(
                leading: const GardenStamp(Icon(Icons.file_upload_outlined)),
                title: Text(context.t.exportData),
                onTap: () {
                  Navigator.pop(sheetContext);
                  exportBackup(context, ref);
                },
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const GardenStamp(Icon(Icons.restore_outlined)),
                title: Text(context.t.importData),
                onTap: () {
                  Navigator.pop(sheetContext);
                  importBackup(context, ref);
                },
              ),
            ],
          ),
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
        '${t.harvests}: ${preview.harvests.length}\n'
        '${t.tasksDock}: ${preview.tasks.length} · ${t.observationsTitle}: ${preview.observations.length}\n'
        '${t.seedInventory}: ${preview.seedLots.length}\n'
        '${t.photos}: ${preview.photoJobs.length + preview.observationPhotos.length}';
    if (!await confirm(
      context,
      t.importData,
      t.replace,
      body: '$counts\n\n${t.restoreWarning}',
    )) {
      return;
    }
    await ref.read(backupProvider).restore(content);
    if (context.mounted) {
      ref.invalidate(jobPhotoProvider);
      ref.invalidate(observationPhotoProvider);
      showMessage(context, t.restored);
    }
  } catch (_) {
    if (context.mounted) showMessage(context, context.t.invalidBackup);
  }
}
