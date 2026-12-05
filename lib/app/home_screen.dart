// Main scaffold with the five tabs (overview, plan, journal, harvests, crop
// guide), the selected plot and season, and the settings entry in the top bar.
import 'dart:ui' show DisplayFeatureType;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/garden_snapshot.dart';
import '../data/providers.dart';
import '../ui/common/localized.dart';
import '../ui/common/season_scene.dart';
import '../ui/forms/planting_forms.dart';
import '../guide/crop_guide.dart';
import '../guide/guide_tab.dart';
import '../ui/harvests/harvests_tab.dart';
import '../ui/journal/journal_tab.dart';
import '../ui/overview/overview_tab.dart';
import '../ui/plan/plan_tab.dart';
import 'garden_dock.dart';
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
    final layout = LayoutBuilder(
      builder: (context, constraints) => _buildHome(context, constraints),
    );
    final hasHinge = MediaQuery.displayFeaturesOf(context)
        .any((feature) => feature.type == DisplayFeatureType.hinge);
    return hasHinge
        ? ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: DisplayFeatureSubScreen(child: layout),
          )
        : layout;
  }

  Widget _buildHome(BuildContext context, BoxConstraints constraints) {
    final snapshotValue = ref.watch(snapshotProvider);
    final guideValue = ref.watch(cropGuideProvider);
    final snapshot = snapshotValue.valueOrNull;
    final guide = guideValue.valueOrNull;
    final palette = snapshot?.preferences.palette;
    final theme = Theme.of(context);
    final titles = [
      context.t.overview,
      context.t.gardenTitle,
      context.t.journal,
      context.t.harvests,
      context.t.atlas,
    ];
    final destinations = <GardenDestination>[
      (icon: Icons.home_outlined, label: context.t.overview),
      (icon: Icons.grid_view_outlined, label: context.t.plan),
      (icon: Icons.menu_book_outlined, label: context.t.journal),
      (icon: Icons.shopping_basket_outlined, label: context.t.harvests),
      (icon: Icons.eco_outlined, label: context.t.atlas),
    ];
    final rail = constraints.maxWidth >= 640 && constraints.maxHeight < 500;
    final padding = MediaQuery.paddingOf(context);
    final slots = GardenDock.slots(
      context,
      constraints.maxWidth - padding.horizontal,
      destinations.length,
    );
    final visibleCount = slots < destinations.length ? slots - 1 : slots;
    final more = !rail && visibleCount < destinations.length;
    final content = Builder(
      builder: (context) {
        if (snapshot == null || guide == null) {
          return SafeArea(
            child: _Loading(
              failed: snapshotValue.hasError || guideValue.hasError,
              onRetry: () {
                ref.invalidate(snapshotProvider);
                ref.invalidate(cropGuideProvider);
              },
            ),
          );
        }
        final insets = MediaQuery.paddingOf(context);
        return Padding(
          padding: EdgeInsets.only(top: insets.top, bottom: insets.bottom),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: tab == 1 && constraints.maxWidth >= 900 ? 980 : 720,
              ),
              child: ListView(
                key: PageStorageKey((tab, snapshot.selectedSeason?.id)),
                clipBehavior: Clip.none,
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                children: [
                  if (snapshot.selectedPlot case final plot?
                      when tab != guideTab)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(padding: EdgeInsets.zero),
                        onPressed: () =>
                            showSeasonSheet(context, ref, snapshot),
                        icon: const Icon(Icons.location_on_outlined, size: 18),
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
                  Text(titles[tab], style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 18),
                  _tabBody(snapshot, guide),
                ],
              ),
            ),
          ),
        );
      },
    );
    final systemIcons = theme.brightness == Brightness.dark
        ? Brightness.light
        : Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarIconBrightness: systemIcons,
        systemNavigationBarIconBrightness: systemIcons,
      ),
      child: Scaffold(
        extendBody: true,
        extendBodyBehindAppBar: true,
        appBar: _GardenHeader(
          onSettings: snapshot == null
              ? null
              : () => showSettingsSheet(context, ref, snapshot),
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (palette != null)
              SeasonPageBackground(
                palette: palette,
                welcome:
                    snapshot?.selectedPlot == null && (tab == 0 || tab == 1),
              ),
            SafeArea(
              top: false,
              bottom: false,
              child: rail
                  ? Row(
                      children: [
                        SafeArea(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              NavigationRail(
                                labelType: NavigationRailLabelType.selected,
                                selectedIndex: tab,
                                scrollable: true,
                                onDestinationSelected: (index) =>
                                    setState(() => tab = index),
                                destinations: [
                                  for (final destination in destinations)
                                    NavigationRailDestination(
                                      icon: Icon(destination.icon),
                                      label: Text(destination.label),
                                    ),
                                ],
                              ),
                              const VerticalDivider(width: 1),
                            ],
                          ),
                        ),
                        Expanded(child: content),
                      ],
                    )
                  : content,
            ),
          ],
        ),
        endDrawer: more
            ? Drawer(
                child: SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      for (
                        var index = visibleCount;
                        index < destinations.length;
                        index++
                      )
                        ListTile(
                          leading: Icon(destinations[index].icon),
                          title: Text(destinations[index].label),
                          selected: tab == index,
                          onTap: () {
                            Navigator.pop(context);
                            setState(() => tab = index);
                          },
                        ),
                    ],
                  ),
                ),
              )
            : null,
        bottomNavigationBar: rail
            ? null
            : GardenDock(
                destinations: destinations,
                visibleCount: visibleCount,
                moreLabel: context.t.moreDestinations,
                selected: tab,
                onSelect: (index) => setState(() => tab = index),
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

class _GardenHeader extends StatelessWidget implements PreferredSizeWidget {
  const _GardenHeader({required this.onSettings});

  final VoidCallback? onSettings;

  @override
  Size get preferredSize => const Size.fromHeight(58);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GardenBarSurface(
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      alignment: AlignmentDirectional.centerStart,
                      fit: BoxFit.scaleDown,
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
                  ),
                  SizedBox.square(
                    dimension: 48,
                    child: IconButton(
                      tooltip: context.t.settings,
                      onPressed: onSettings,
                      icon: const Icon(Icons.tune),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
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
