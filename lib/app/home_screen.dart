// Main scaffold with the five tabs (overview, plan, journal, harvests, crop
// guide), the selected plot and season, and the settings entry in the top bar.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/garden_snapshot.dart';
import '../data/providers.dart';
import '../ui/common/localized.dart';
import '../ui/forms/planting_forms.dart';
import '../guide/crop_guide.dart';
import '../guide/guide_tab.dart';
import '../ui/harvests/harvests_tab.dart';
import '../ui/journal/journal_tab.dart';
import '../ui/overview/overview_tab.dart';
import '../ui/plan/plan_tab.dart';
import 'settings_sheets.dart';
import 'theme.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const guideTab = 4;
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final snapshotValue = ref.watch(snapshotProvider);
    final guideValue = ref.watch(cropGuideProvider);
    final snapshot = snapshotValue.valueOrNull;
    final guide = guideValue.valueOrNull;
    final colors = Theme.of(context).colorScheme;
    final titles = [
      context.t.overview,
      context.t.gardenTitle,
      context.t.journal,
      context.t.harvests,
      context.t.atlas,
    ];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.spa_outlined, color: colors.primary),
              const SizedBox(width: 8),
              Text(
                'Pip & Plot',
                style: TextStyle(
                  fontFamily: serifFamily,
                  fontSize: 25,
                  color: colors.onSurface,
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: context.t.settings,
            onPressed: snapshot == null
                ? null
                : () => showSettingsSheet(context, ref, snapshot),
            icon: const Icon(Icons.tune),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: snapshot == null || guide == null
            ? _Loading(
                failed: snapshotValue.hasError || guideValue.hasError,
                onRetry: () {
                  ref.invalidate(snapshotProvider);
                  ref.invalidate(cropGuideProvider);
                },
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView(
                    key: PageStorageKey((tab, snapshot.selectedSeason?.id)),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                    children: [
                      if (snapshot.selectedPlot case final plot?
                          when tab != guideTab)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                            ),
                            onPressed: () =>
                                showSeasonSheet(context, ref, snapshot),
                            icon: const Icon(
                              Icons.location_on_outlined,
                              size: 18,
                            ),
                            label: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    '${plot.name}  ·  '
                                    '${snapshot.selectedSeason!.harvestYear}',
                                  ),
                                ),
                                const Icon(Icons.arrow_drop_down),
                              ],
                            ),
                          ),
                        ),
                      Text(
                        titles[tab],
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 18),
                      _tabBody(snapshot, guide),
                    ],
                  ),
                ),
              ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        child: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (value) => setState(() => tab = value),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              label: context.t.overview,
            ),
            NavigationDestination(
              icon: const Icon(Icons.grid_view_outlined),
              label: context.t.plan,
            ),
            NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              label: context.t.journal,
            ),
            NavigationDestination(
              icon: const Icon(Icons.shopping_basket_outlined),
              label: context.t.harvests,
            ),
            NavigationDestination(
              icon: const Icon(Icons.eco_outlined),
              label: context.t.atlas,
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabBody(GardenSnapshot snapshot, CropGuide guide) {
    final season = ValueKey(snapshot.selectedSeason?.id);
    return switch (tab) {
      0 => OverviewTab(snapshot: snapshot, guide: guide),
      1 => PlanTab(snapshot: snapshot, guide: guide, key: season),
      2 => JournalTab(snapshot: snapshot, key: season),
      3 => HarvestsTab(snapshot: snapshot, guide: guide),
      _ => GuideTab(
        guide: guide,
        onAddToPlace: (cropId) =>
            showSowForm(context, ref, snapshot, guide, cropId: cropId),
      ),
    };
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.failed, required this.onRetry});

  final bool failed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: failed
        ? TextButton(
            onPressed: onRetry,
            child: Text('${context.t.loadError} ${context.t.retry}'),
          )
        : const CircularProgressIndicator(),
  );
}
