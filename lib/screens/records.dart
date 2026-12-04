import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/garden.dart';
import '../data/providers.dart';
import 'forms.dart';

class Journal extends ConsumerStatefulWidget {
  const Journal(this.state, {super.key});
  final GardenState state;
  @override
  ConsumerState<Journal> createState() => _JournalState();
}

class _JournalState extends ConsumerState<Journal> {
  int bed = 0;
  String kind = 'all';
  @override
  Widget build(BuildContext context) {
    final c = context, s = widget.state;
    final selectedBed = s.beds.any((b) => b['id'] == bed) ? bed : 0;
    final jobs =
        s
            .where('jobs', 'season', s.season?['id'])
            .where(
              (j) =>
                  (kind == 'all' || kind == j['kind']) &&
                  (selectedBed == 0 ||
                      s
                          .where('targets', 'job', j['id'])
                          .any((t) => t['bed'] == selectedBed)),
            )
            .toList()
          ..sort((a, b) => (b['day'] as String).compareTo(a['day']));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => jobForm(c, ref, s),
          icon: const Icon(Icons.add),
          label: Text(c.t.addJob),
        ),
        const SizedBox(height: 16),
        choice(c.t.beds, selectedBed, {
          0: c.t.allBeds,
          for (final b in s.beds) b['id'] as int: b['name'] as String,
        }, (v) => setState(() => bed = v)),
        const SizedBox(height: 8),
        choice(c.t.workType, kind, {
          'all': c.t.allKinds,
          for (final k in workTypes) k: jobName(k, c.t),
        }, (v) => setState(() => kind = v)),
        const SizedBox(height: 14),
        if (jobs.isEmpty) QuietState(Icons.menu_book_outlined, c.t.noJobs),
        for (final j in jobs)
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: const Color(0xffe6ebda),
                child: Icon(switch (j['kind']) {
                  'water' => Icons.water_drop_outlined,
                  'sow' => Icons.grass,
                  _ => Icons.yard_outlined,
                }, color: moss),
              ),
              title: Text(jobName(j['kind'], c.t)),
              subtitle: Text(
                [
                  c.dateLabel(j['day']),
                  s
                      .where('targets', 'job', j['id'])
                      .map((t) => s.byId('beds', t['bed'])!['name'])
                      .join(', '),
                  if (j['note'] != '') j['note'],
                ].join('\n'),
              ),
              onTap: () => jobForm(c, ref, s, existing: j),
              trailing: PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'edit') {
                    await jobForm(c, ref, s, existing: j);
                    return;
                  }
                  if (await confirm(c, c.t.confirmDelete, c.t.remove)) {
                    await ref.read(databaseProvider).deleteJob(j['id']);
                    ref.invalidate(gardenProvider);
                  }
                },
                itemBuilder: (c) => [
                  PopupMenuItem(value: 'edit', child: Text(c.t.edit)),
                  PopupMenuItem(value: 'delete', child: Text(c.t.remove)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class QuietState extends StatelessWidget {
  const QuietState(this.icon, this.label, {super.key});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 12),
    child: Column(
      children: [
        Icon(icon, size: 40, color: moss),
        const SizedBox(height: 12),
        Text(label, textAlign: TextAlign.center),
      ],
    ),
  );
}

class Harvests extends ConsumerWidget {
  const Harvests(this.s, this.g, {super.key});
  final GardenState s;
  final Guide g;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final beds = s.beds.map((b) => b['id']).toSet(),
        plants = s
            .all('plants')
            .where((p) => beds.contains(p['bed']))
            .map((p) => p['id'])
            .toSet();
    final rows =
        s.all('harvests').where((h) => plants.contains(h['plant'])).toList()
          ..sort((a, b) => (b['day'] as String).compareTo(a['day']));
    final totals = harvestTotals(rows, s),
        fmt = NumberFormat.decimalPatternDigits(
          locale: c.lang,
          decimalDigits: 3,
        )..minimumFractionDigits = 0;
    String unit(String u) => u == 'pcs' ? c.t.pieces : u;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => harvestForm(c, ref, s, g),
          icon: const Icon(Icons.add),
          label: Text(c.t.addHarvest),
        ),
        const SizedBox(height: 18),
        if (rows.isEmpty)
          QuietState(Icons.shopping_basket_outlined, c.t.noHarvests)
        else ...[
          Text(c.t.totals, style: Theme.of(c).textTheme.titleLarge),
          for (final entry in totals.entries)
            Card(
              child: ListTile(
                title: Text(
                  [
                    entry.key.crop.startsWith('custom:')
                        ? entry.key.crop.substring(7)
                        : g.name(entry.key.crop, c.lang),
                    if (entry.key.variety.isNotEmpty) entry.key.variety,
                  ].join(' · '),
                ),
                trailing: Text(
                  '${fmt.format(entry.value)} ${unit(entry.key.unit)}',
                  style: Theme.of(c).textTheme.titleMedium,
                ),
              ),
            ),
          const SizedBox(height: 14),
          Text(c.t.records, style: Theme.of(c).textTheme.titleLarge),
          for (final h in rows)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                '${g.plant(s.byId('plants', h['plant'])!, c.lang)} · ${fmt.format(h['amount'])} ${unit(h['unit'])}',
              ),
              subtitle: Text(
                [
                  c.dateLabel(h['day']),
                  s.byId('beds', s.byId('plants', h['plant'])!['bed'])!['name'],
                  if (h['moisture'] != null)
                    '${c.t.moisture} · ${fmt.format(h['moisture'])}%',
                  if (h['note'] != '') h['note'],
                ].join(' · '),
              ),
            ),
        ],
      ],
    );
  }
}
