// Main scaffold with the four tabs (plan, journal, harvests, crop guide), the
// floating top bar with the selected plot and season and the settings entry,
// the seasonal header band and the floating dock with its "More" drawer.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/garden_snapshot.dart';
import '../data/providers.dart';
import '../ui/common/garden_bars.dart';
import '../ui/common/localized.dart';
import '../ui/common/season_header.dart';
import '../ui/forms/planting_forms.dart';
import '../guide/crop_guide.dart';
import '../guide/guide_tab.dart';
import '../ui/harvests/harvests_tab.dart';
import '../ui/journal/journal_tab.dart';
import '../ui/plan/plan_tab.dart';
import 'settings_sheets.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const guideTab = 3;
  final scaffoldKey = GlobalKey<ScaffoldState>();
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final snapshotValue = ref.watch(snapshotProvider);
    final guideValue = ref.watch(cropGuideProvider);
    final snapshot = snapshotValue.valueOrNull;
    final guide = guideValue.valueOrNull;
    final t = context.t;
    final destinations = [
      NavigationDestination(
        icon: const Icon(Icons.grid_view_outlined),
        label: t.plan,
      ),
      NavigationDestination(
        icon: const Icon(Icons.menu_book_outlined),
        label: t.journal,
      ),
      NavigationDestination(
        icon: const Icon(Icons.shopping_basket_outlined),
        label: t.harvests,
      ),
      NavigationDestination(
        icon: const Icon(Icons.eco_outlined),
        label: t.atlas,
      ),
    ];
    final titles = [t.gardenTitle, t.journal, t.harvests, t.atlas];
    final visible = dockCapacity(context, [
      for (final destination in destinations) destination.label,
    ], t.more);
    void select(int value) => setState(() => tab = value);
    final settings = snapshot == null
        ? null
        : () => showSettingsSheet(context, ref, snapshot);
    final plot = snapshot?.selectedPlot;
    return Scaffold(
      key: scaffoldKey,
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: FloatingTopBar(
        height: FloatingTopBar.heightFor(context),
        brand: 'Pip & Plot',
        season: plot == null || tab == guideTab ? null : plot.name,
        seasonYear: '${snapshot?.selectedSeason?.harvestYear}',
        seasonTooltip: t.seasons,
        onSeason: snapshot == null
            ? null
            : () => showSeasonSheet(context, ref, snapshot),
        actions: [
          IconButton(
            tooltip: t.settings,
            onPressed: settings,
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      endDrawer: visible < destinations.length
          ? GardenMoreDrawer(
              title: t.more,
              destinations: destinations,
              firstIndex: visible,
              selectedIndex: tab,
              onDestinationSelected: select,
              footer: [
                ListTile(
                  minTileHeight: 56,
                  shape: const StadiumBorder(),
                  leading: const Icon(Icons.tune),
                  title: Text(t.settings),
                  enabled: settings != null,
                  onTap: () {
                    Navigator.pop(context);
                    settings?.call();
                  },
                ),
              ],
            )
          : null,
      body: snapshot == null || guide == null
          ? _Loading(
              failed: snapshotValue.hasError || guideValue.hasError,
              onRetry: () {
                ref.invalidate(snapshotProvider);
                ref.invalidate(cropGuideProvider);
              },
            )
          : Builder(
              builder: (context) {
                final padding = MediaQuery.paddingOf(context);
                return ListView(
                  key: PageStorageKey((tab, snapshot.selectedSeason?.id)),
                  padding: EdgeInsets.only(bottom: padding.bottom + 24),
                  children: [
                    SeasonHeader(title: titles[tab], topInset: padding.top),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            20 + padding.left,
                            8,
                            20 + padding.right,
                            0,
                          ),
                          child: _tabBody(snapshot, guide),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
      bottomNavigationBar: GardenDock(
        destinations: destinations,
        selectedIndex: tab,
        onDestinationSelected: select,
        visibleCount: visible,
        moreLabel: t.more,
        onMore: () => scaffoldKey.currentState?.openEndDrawer(),
      ),
    );
  }

  Widget _tabBody(GardenSnapshot snapshot, CropGuide guide) {
    final season = ValueKey(snapshot.selectedSeason?.id);
    return switch (tab) {
      0 => PlanTab(snapshot: snapshot, guide: guide, key: season),
      1 => JournalTab(snapshot: snapshot, key: season),
      2 => HarvestsTab(snapshot: snapshot, guide: guide),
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
