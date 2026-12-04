// Header band of the home screen: the palette's seasonal scene behind the
// floating top bar, faded into the page surface under the screen title so
// the title always reads on a plain background.
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'season_scene.dart';

class SeasonHeader extends StatelessWidget {
  const SeasonHeader({required this.title, required this.topInset, super.key});

  final String title;
  final double topInset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final garden = GardenColors.of(context);
    final surface = theme.colorScheme.surface;
    final media = MediaQuery.of(context);
    final scene = (media.size.height * (media.size.height < 500 ? .16 : .19))
        .clamp(64.0, 190.0);
    final inset =
        ((media.size.width - media.padding.horizontal - 720) / 2).clamp(
          0.0,
          double.infinity,
        ) +
        20;
    return Stack(
      children: [
        Positioned.fill(
          child: SeasonScene(
            palette: garden.palette,
            dark: garden.dark,
            alignment: const Alignment(0, .55),
          ),
        ),
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final height = constraints.maxHeight;
              final titleTop = ((topInset + scene) / height).clamp(.3, .95);
              return DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      surface.withValues(alpha: 0),
                      surface.withValues(alpha: 0),
                      surface.withValues(alpha: .9),
                      surface,
                    ],
                    stops: [0, titleTop - .25, titleTop, 1],
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            inset + media.padding.left,
            topInset + scene,
            inset + media.padding.right,
            10,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.headlineMedium),
            ),
          ),
        ),
      ],
    );
  }
}
