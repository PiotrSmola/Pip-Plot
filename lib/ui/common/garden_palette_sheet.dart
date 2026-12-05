// Lets gardeners choose a seasonal illustration and accent in any theme mode.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart';
import '../../data/providers.dart';
import 'localized.dart';
import 'season_scene.dart';
import 'sheets.dart';

Future<void> showGardenPaletteSheet(
  BuildContext context,
  WidgetRef ref,
  GardenPalette? selected,
) {
  final repository = ref.read(repositoryProvider);
  var saving = false;
  return showSheet(
    context,
    context.t.gardenPalette,
    StatefulBuilder(
      builder: (context, setState) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final palette in GardenPalette.values)
              Card(
                clipBehavior: Clip.antiAlias,
                child: Semantics(
                  selected: selected == palette,
                  button: true,
                  child: InkWell(
                    onTap: saving
                        ? null
                        : () async {
                            setState(() => saving = true);
                            try {
                              await repository.setPalette(palette);
                              if (context.mounted) Navigator.pop(context);
                            } catch (error) {
                              if (!context.mounted) return;
                              setState(() => saving = false);
                              showMessage(
                                context,
                                problemMessage(error, context.t),
                              );
                            }
                          },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AspectRatio(
                          aspectRatio: 2.8,
                          child: SeasonScene(palette: palette, dark: dark),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(switch (palette) {
                                  GardenPalette.spring =>
                                    context.t.paletteSpring,
                                  GardenPalette.summer =>
                                    context.t.paletteSummer,
                                  GardenPalette.autumn =>
                                    context.t.paletteAutumn,
                                }),
                              ),
                              if (selected == palette)
                                const ExcludeSemantics(
                                  child: Icon(Icons.check),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}
