// First-run garden entry point shared by the overview and plan.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../forms/garden_forms.dart';
import '../ornamental/ornamental_tab.dart';
import 'garden_palette_sheet.dart';
import 'localized.dart';

class GardenWelcome extends ConsumerWidget {
  const GardenWelcome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = ref.watch(
      snapshotProvider.select(
        (value) => value.valueOrNull?.preferences.palette,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.t.welcome,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(context.t.welcomeText),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: () => showPlotForm(context, ref),
          icon: const Icon(Icons.add),
          label: Text(context.t.newPlot),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => showCollectionForm(context, ref),
          icon: const Icon(Icons.local_florist_outlined),
          label: Text(context.t.newCollection),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => showGardenPaletteSheet(context, ref, palette),
          icon: const Icon(Icons.palette_outlined),
          label: Text(context.t.gardenPalette),
        ),
      ],
    );
  }
}
