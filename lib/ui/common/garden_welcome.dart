// First-run garden entry point shared by the overview and plan.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../forms/garden_forms.dart';
import '../ornamental/ornamental_tab.dart';
import 'botanical_art.dart';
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
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final theme = Theme.of(context);
            final large = MediaQuery.textScalerOf(context).scale(16) > 20;
            final width = constraints.maxWidth;
            final sprig = large || width < 300
                ? 0.0
                : (width * .31).clamp(0.0, 126.0);
            return Stack(
              alignment: AlignmentDirectional.centerStart,
              children: [
                Padding(
                  padding: EdgeInsetsDirectional.only(end: sprig),
                  child: Semantics(
                    header: true,
                    child: Text(
                      context.t.welcome,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontSize: large
                            ? 32
                            : width < 360
                            ? 35
                            : 39,
                        height: 1.07,
                      ),
                    ),
                  ),
                ),
                if (sprig > 0)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: BotanicalSprig(palette, width: sprig),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        Text(
          context.t.welcomeText,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.45),
        ),
        const SizedBox(height: 22),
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
        const SizedBox(height: 6),
        TextButton.icon(
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.onSurface,
          ),
          onPressed: () => showGardenPaletteSheet(context, ref, palette),
          icon: const Icon(Icons.palette_outlined),
          label: Text(context.t.gardenPalette),
        ),
      ],
    );
  }
}
