// First-run garden entry point shared by the overview and plan.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../forms/garden_forms.dart';
import '../plan/garden_illustration.dart';
import 'garden_palette_sheet.dart';
import 'localized.dart';
import 'season_scene.dart';

class GardenWelcome extends ConsumerWidget {
  const GardenWelcome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = ref.watch(
      snapshotProvider.select(
        (value) => value.valueOrNull?.preferences.palette,
      ),
    );
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(18)),
          child: AspectRatio(
            aspectRatio: 1.9,
            child: palette == null
                ? const CustomPaint(painter: GardenIllustration())
                : SeasonScene(palette: palette, dark: dark),
          ),
        ),
        const SizedBox(height: 24),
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
          onPressed: () => showGardenPaletteSheet(context, ref, palette),
          icon: const Icon(Icons.palette_outlined),
          label: Text(context.t.gardenPalette),
        ),
      ],
    );
  }
}
