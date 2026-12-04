// Palette and brightness choice: the welcoming first-launch picker with large
// seasonal previews, and the compact options reused by the settings sheet.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/garden_database.dart';
import '../data/providers.dart';
import '../l10n/strings.dart';
import '../ui/common/localized.dart';
import '../ui/common/season_scene.dart';
import 'theme.dart';

String paletteName(GardenPalette palette, Strings t) => switch (palette) {
  GardenPalette.spring => t.paletteSpring,
  GardenPalette.summer => t.paletteSummer,
  GardenPalette.autumn => t.paletteAutumn,
};

String paletteDescription(GardenPalette palette, Strings t) =>
    switch (palette) {
      GardenPalette.spring => t.paletteSpringText,
      GardenPalette.summer => t.paletteSummerText,
      GardenPalette.autumn => t.paletteAutumnText,
    };

String brightnessLabel(BrightnessMode mode, Strings t) => switch (mode) {
  BrightnessMode.system => t.brightnessSystem,
  BrightnessMode.light => t.brightnessLight,
  BrightnessMode.dark => t.brightnessDark,
};

IconData brightnessIcon(BrightnessMode mode) => switch (mode) {
  BrightnessMode.system => Icons.brightness_auto_outlined,
  BrightnessMode.light => Icons.light_mode_outlined,
  BrightnessMode.dark => Icons.dark_mode_outlined,
};

Brightness effectiveBrightness(BuildContext context, BrightnessMode mode) =>
    switch (mode) {
      BrightnessMode.system => MediaQuery.platformBrightnessOf(context),
      BrightnessMode.light => Brightness.light,
      BrightnessMode.dark => Brightness.dark,
    };

class PaletteOption extends StatelessWidget {
  const PaletteOption({
    required this.palette,
    required this.selected,
    required this.onSelected,
    this.large = false,
    super.key,
  });

  final GardenPalette palette;
  final bool selected;
  final VoidCallback onSelected;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final t = context.t;
    final scene = ClipRRect(
      borderRadius: BorderRadius.circular(large ? 14 : 10),
      child: SeasonScene(
        palette: palette,
        dark: theme.brightness == Brightness.dark,
      ),
    );
    final mark = Icon(
      selected ? Icons.check_circle : Icons.radio_button_unchecked,
      color: selected ? colors.primary : colors.outline,
    );
    final name = Text(
      paletteName(palette, t),
      style: large ? theme.textTheme.titleLarge : theme.textTheme.titleMedium,
    );
    final description = Text(
      paletteDescription(palette, t),
      style: theme.textTheme.bodyMedium?.copyWith(
        color: colors.onSurfaceVariant,
      ),
    );
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: '${paletteName(palette, t)}. ${paletteDescription(palette, t)}',
      onTap: onSelected,
      child: ExcludeSemantics(
        child: Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          color: selected
              ? colors.primaryContainer.withValues(alpha: .55)
              : colors.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(large ? 20 : 16),
            side: BorderSide(
              color: selected ? colors.primary : colors.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: InkWell(
            onTap: onSelected,
            child: Padding(
              padding: EdgeInsets.all(large ? 10 : 8),
              child: large
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AspectRatio(aspectRatio: 2.1, child: scene),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(6, 12, 6, 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    name,
                                    const SizedBox(height: 2),
                                    description,
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              mark,
                            ],
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        SizedBox(width: 96, height: 60, child: scene),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [name, description],
                          ),
                        ),
                        const SizedBox(width: 8),
                        mark,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class BrightnessChoice extends StatelessWidget {
  const BrightnessChoice({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final BrightnessMode selected;
  final ValueChanged<BrightnessMode> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.brightness, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final mode in BrightnessMode.values)
              ChoiceChip(
                avatar: Icon(brightnessIcon(mode)),
                showCheckmark: false,
                label: Text(brightnessLabel(mode, t)),
                selected: mode == selected,
                onSelected: (_) => onSelected(mode),
              ),
          ],
        ),
      ],
    );
  }
}

class PalettePickerScreen extends ConsumerStatefulWidget {
  const PalettePickerScreen({super.key});

  @override
  ConsumerState<PalettePickerScreen> createState() =>
      _PalettePickerScreenState();
}

class _PalettePickerScreenState extends ConsumerState<PalettePickerScreen> {
  GardenPalette palette = defaultPalette;
  BrightnessMode? brightness;
  bool saving = false;

  @override
  Widget build(BuildContext context) {
    final BrightnessMode mode =
        brightness ??
        ref.watch(
          snapshotProvider.select(
            (value) =>
                value.valueOrNull?.preferences.brightness ??
                BrightnessMode.system,
          ),
        );
    final theme = buildTheme(
      palette: palette,
      brightness: effectiveBrightness(context, mode),
    );
    return AnimatedTheme(
      data: theme,
      duration: const Duration(milliseconds: 250),
      child: Builder(
        builder: (context) {
          final t = context.t;
          final textTheme = Theme.of(context).textTheme;
          final padding = MediaQuery.paddingOf(context);
          return Scaffold(
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    20 + padding.left,
                    24 + padding.top,
                    20 + padding.right,
                    28 + padding.bottom,
                  ),
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        t.pickerTitle,
                        style: textTheme.headlineMedium,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(t.pickerText, style: textTheme.bodyLarge),
                    const SizedBox(height: 20),
                    for (final option in GardenPalette.values) ...[
                      PaletteOption(
                        palette: option,
                        large: true,
                        selected: option == palette,
                        onSelected: () => setState(() => palette = option),
                      ),
                      const SizedBox(height: 14),
                    ],
                    const SizedBox(height: 6),
                    BrightnessChoice(
                      selected: mode,
                      onSelected: (value) => setState(() => brightness = value),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: saving ? null : () => _save(mode),
                      icon: const Icon(Icons.arrow_forward),
                      label: Text(t.pickerStart),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _save(BrightnessMode mode) async {
    setState(() => saving = true);
    final repository = ref.read(repositoryProvider);
    try {
      await repository.setBrightness(mode);
      await repository.setPalette(palette);
    } catch (_) {
      if (mounted) setState(() => saving = false);
    }
  }
}
