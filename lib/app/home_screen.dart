// Main garden scaffold, primary destinations and right-hand overflow drawer.
import 'dart:async';
import 'dart:ui' show DisplayFeatureType;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/garden_snapshot.dart';
import '../data/garden_database.dart' show GardenPalette, WorkKind;
import '../data/garden_device.dart';
import '../data/providers.dart';
import '../ui/common/botanical_art.dart';
import '../ui/common/localized.dart';
import '../ui/common/season_scene.dart';
import '../ui/forms/planting_forms.dart';
import '../guide/crop_guide.dart';
import '../guide/guide_tab.dart';
import '../ui/harvests/harvests_tab.dart';
import '../ui/journal/journal_tab.dart';
import '../ui/overview/overview_tab.dart';
import '../ui/plan/plan_tab.dart';
import '../ui/seeds/seed_inventory_tab.dart';
import '../ui/tasks/tasks_tab.dart';
import '../ui/tasks/calendar_tab.dart';
import '../ui/ornamental/ornamental_tab.dart';
import '../ui/compare/comparison_tab.dart';
import 'garden_dock.dart';
import 'settings_sheets.dart';
import 'theme.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  _View tab = _View.overview;
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _resume);
    unawaited(_openReminder());
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  void _resume() {
    unawaited(_openReminder());
    final snapshot = ref.read(snapshotProvider).valueOrNull;
    if (snapshot != null) unawaited(syncTaskReminders(context, snapshot));
  }

  Future<void> _openReminder() async {
    final taskId = await takeReminderLaunch();
    if (taskId == null || !mounted) return;
    final repository = ref.read(repositoryProvider);
    final snapshot = await repository.loadSnapshot();
    final task = snapshot.tasks.where((task) => task.id == taskId).firstOrNull;
    final season = snapshot.bed(task?.bedId)?.seasonId;
    if (season != null) await repository.selectSeason(season);
    if (mounted) setState(() => tab = _View.tasks);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(snapshotProvider, (_, next) {
      final snapshot = next.valueOrNull;
      if (snapshot != null) unawaited(syncTaskReminders(context, snapshot));
    });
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
    final welcome =
        snapshot != null &&
        snapshot.selectedPlot == null &&
        (tab == _View.overview || tab == _View.plan);
    final theme = Theme.of(context);
    final ornamental = snapshot?.selectedPlot?.ornamental == true;
    final titles = [
      context.t.overview,
      ornamental ? context.t.ornamentalCollection : context.t.gardenTitle,
      context.t.journal,
      context.t.tasksTitle,
      context.t.harvests,
      context.t.atlas,
      context.t.compareTitle,
      context.t.calendarTitle,
      context.t.seedInventory,
    ];
    final destinations = <GardenDestination>[
      (icon: Icons.home_outlined, label: context.t.overview),
      (
        icon: Icons.grid_view_outlined,
        label: ornamental ? context.t.plantsDock : context.t.plan,
      ),
      (icon: Icons.menu_book_outlined, label: context.t.journal),
      (icon: Icons.checklist_outlined, label: context.t.tasksDock),
      (icon: Icons.shopping_basket_outlined, label: context.t.harvests),
      (icon: Icons.eco_outlined, label: context.t.atlas),
      (icon: Icons.compare_arrows, label: context.t.compareTitle),
      (icon: Icons.calendar_month_outlined, label: context.t.calendarTitle),
      (icon: Icons.inventory_2_outlined, label: context.t.seedInventory),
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
    final plot = snapshot?.selectedPlot;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final wide =
        constraints.maxWidth - padding.horizontal >= 392 && scale <= 1.05;
    final selector =
        plot == null ||
            tab == _View.guide ||
            tab == _View.seeds ||
            snapshot == null
        ? null
        : TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              backgroundColor: theme.colorScheme.secondaryContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
            onPressed: () => showSeasonSheet(context, ref, snapshot),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_on_outlined, size: 17),
                const SizedBox(width: 4),
                if (wide) ...[
                  Flexible(
                    child: Text(
                      plot.name,
                      style: const TextStyle(fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    ' · ${snapshot.selectedSeason!.harvestYear}',
                    style: const TextStyle(fontSize: 13),
                  ),
                ] else
                  Flexible(
                    child: Text(
                      '${plot.name} · ${snapshot.selectedSeason!.harvestYear}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                const SizedBox(width: 3),
                const Icon(Icons.expand_more, size: 17),
              ],
            ),
          );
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
        final title = Text(
          titles[tab.index],
          style: theme.textTheme.headlineMedium,
        );
        return Padding(
          padding: EdgeInsets.only(top: insets.top, bottom: insets.bottom),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: tab == _View.plan && constraints.maxWidth >= 900
                    ? 980
                    : 720,
              ),
              child: ListView(
                key: PageStorageKey((tab, snapshot.selectedSeason?.id)),
                clipBehavior: Clip.none,
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
                children: [
                  if (!welcome || tab == _View.plan) ...[
                    if (!wide && selector != null)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: selector,
                      ),
                    Semantics(
                      header: true,
                      child: LayoutBuilder(
                        builder: (context, bounds) {
                          final sprig =
                              bounds.maxWidth >= 360 &&
                              scale <= 1.05 &&
                              !welcome;
                          return Row(
                            children: [
                              Expanded(
                                child: tab == _View.calendar
                                    ? FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        child: title,
                                      )
                                    : title,
                              ),
                              if (sprig)
                                SizedBox(
                                  width: 68,
                                  height: 46,
                                  child: OverflowBox(
                                    maxHeight: 76,
                                    child: BotanicalSprig(palette, width: 64),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                    SizedBox(height: tab == _View.overview ? 1 : 16),
                  ],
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
          selector: wide ? selector : null,
          onSettings: snapshot == null
              ? null
              : () => showSettingsSheet(context, ref, snapshot),
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (palette != null || welcome)
              SeasonPageBackground(
                palette: palette ?? GardenPalette.spring,
                revealForeground:
                    scale <= 1.15 &&
                    (!welcome &&
                        switch (tab) {
                          _View.tasks ||
                          _View.seeds ||
                          _View.guide ||
                          _View.journal => true,
                          _View.plan => ornamental,
                          _ => false,
                        }),
                welcome:
                    welcome &&
                    tab == _View.overview &&
                    constraints.maxHeight > 700 &&
                    MediaQuery.textScalerOf(context).scale(16) <= 19,
              ),
            const IgnorePointer(child: CustomPaint(painter: PaperGrain())),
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
                                selectedIndex: tab.index,
                                scrollable: true,
                                onDestinationSelected: (index) =>
                                    setState(() => tab = _View.values[index]),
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
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 18, 12, 14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                context.t.moreDestinations,
                                style: theme.textTheme.headlineSmall,
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close),
                              tooltip: MaterialLocalizations.of(context)
                                  .closeButtonTooltip,
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          children: [
                            for (
                              var index = visibleCount;
                              index < destinations.length;
                              index++
                            )
                              ListTile(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                leading: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(13),
                                    color: theme.colorScheme.secondaryContainer,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: Icon(
                                      destinations[index].icon,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ),
                                title: Text(destinations[index].label),
                                trailing: const Icon(
                                  Icons.chevron_right,
                                  size: 19,
                                ),
                                selected: tab.index == index,
                                selectedTileColor:
                                    theme.colorScheme.primaryContainer,
                                onTap: () {
                                  Navigator.pop(context);
                                  setState(() => tab = _View.values[index]);
                                },
                              ),
                          ],
                        ),
                      ),
                      if (constraints.maxHeight >= 790 &&
                          MediaQuery.textScalerOf(context).scale(16) <= 18)
                        SizedBox(
                          height: 145,
                          width: double.infinity,
                          child: SeasonScene(
                            palette: palette ?? GardenPalette.spring,
                            dark: theme.brightness == Brightness.dark,
                          ),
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
                selected: tab.index,
                onSelect: (index) => setState(() => tab = _View.values[index]),
              ),
      ),
    );
  }

  Widget _tabBody(GardenSnapshot snapshot, CropGuide guide) {
    final season = ValueKey(snapshot.selectedSeason?.id);
    return switch (tab) {
      _View.overview => OverviewTab(
        snapshot: snapshot,
        guide: guide,
        onCalendar: () => setState(() => tab = _View.calendar),
      ),
      _View.plan =>
        snapshot.selectedPlot?.ornamental == true
            ? OrnamentalTab(snapshot: snapshot, guide: guide, key: season)
            : PlanTab(snapshot: snapshot, guide: guide, key: season),
      _View.journal => JournalTab(snapshot: snapshot, key: season),
      _View.harvests => HarvestsTab(snapshot: snapshot, guide: guide),
      _View.tasks => TasksTab(
        snapshot: snapshot,
        key: season,
        onCalendar: () => setState(() => tab = _View.calendar),
      ),
      _View.calendar => CalendarTab(snapshot: snapshot, key: season),
      _View.seeds => SeedInventoryTab(snapshot: snapshot, guide: guide),
      _View.compare => ComparisonTab(
        snapshot: snapshot,
        guide: guide,
        key: ValueKey(snapshot.selectedPlot?.id),
      ),
      _View.guide => GuideTab(
        guide: guide,
        onPlan: (crop) {
          final beds = snapshot.currentBeds;
          final matchingBed = beds
              .where(
                (bed) => snapshot.activePlanting(bed.id)?.cropId == crop.id,
              )
              .firstOrNull;
          final guidance = crop.facts
              .where(
                (fact) => const {
                  FactTopic.sowing,
                  FactTopic.coverSowing,
                  FactTopic.planting,
                }.contains(fact.topic),
              )
              .firstOrNull;
          showTaskForm(
            context,
            ref,
            snapshot,
            bedId: matchingBed?.id,
            initialKind: guidance?.topic == FactTopic.planting
                ? WorkKind.plant
                : WorkKind.sow,
            initialNote: [
              crop.name(context.lang),
              if (guidance != null) guidance.value.of(context.lang),
            ].join(' · '),
          );
        },
        onAddToPlace: (cropId) =>
            snapshot.selectedPlot?.ornamental == true ||
                (snapshot.selectedPlot == null &&
                    switch (guide.byId(cropId)?.group) {
                      CropGroup.flower ||
                      CropGroup.ornamentalShrub ||
                      CropGroup.fruitShrub => true,
                      _ => false,
                    })
            ? showOrnamentalPlantForm(
                context,
                ref,
                snapshot,
                guide,
                cropId: cropId,
              )
            : showSowForm(context, ref, snapshot, guide, cropId: cropId),
      ),
    };
  }
}

enum _View {
  overview,
  plan,
  journal,
  tasks,
  harvests,
  guide,
  compare,
  calendar,
  seeds,
}

class _GardenHeader extends StatelessWidget implements PreferredSizeWidget {
  const _GardenHeader({required this.onSettings, required this.selector});
  final Widget? selector;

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
                          CustomPaint(
                            painter: GardenMark(colors.primary),
                            size: const Size.square(34),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Pip & Plot',
                            style: TextStyle(
                              fontFamily: serifFamily,
                              fontSize: 25,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -.6,
                              color: colors.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (selector != null)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 184),
                      child: selector,
                    ),
                  SizedBox.square(
                    dimension: 48,
                    child: IconButton(
                      tooltip: context.t.settings,
                      onPressed: onSettings,
                      style: IconButton.styleFrom(
                        foregroundColor: colors.primary,
                      ),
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
