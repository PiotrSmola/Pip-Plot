import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/garden.dart';
import '../data/providers.dart';
import 'forms.dart';
import 'records.dart';

class Atlas extends ConsumerStatefulWidget {
  const Atlas(this.s, this.guide, {super.key});
  final GardenState s;
  final Guide guide;
  @override
  ConsumerState<Atlas> createState() => _AtlasState();
}

class _AtlasState extends ConsumerState<Atlas> {
  String search = '', group = 'all';
  @override
  Widget build(BuildContext context) {
    final c = context;
    final rows = widget.guide.crops.where(
      (p) =>
          (group == 'all' || p['group'] == group) &&
          ['pl', 'en', 'latin'].any(
            (k) => (p[k] as String).toLowerCase().contains(
              search.trim().toLowerCase(),
            ),
          ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          onChanged: (v) => setState(() => search = v),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            labelText: c.t.search,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            for (final k in ['all', 'veg', 'field'])
              ChoiceChip(
                selected: group == k,
                onSelected: (_) => setState(() => group = k),
                label: Text(
                  k == 'veg'
                      ? c.t.veg
                      : k == 'field'
                      ? c.t.field
                      : c.t.all,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (rows.isEmpty) QuietState(Icons.search_off, c.t.noResults),
        for (final p in rows)
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 5,
              ),
              leading: CropMark(p['group'] == 'field'),
              title: Text(p[c.lang], style: Theme.of(c).textTheme.titleLarge),
              subtitle: Text(
                p['latin'],
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => details(c, p),
            ),
          ),
      ],
    );
  }

  void details(BuildContext c, Entry p) {
    final g = widget.guide,
        s = widget.s,
        fmt = NumberFormat.decimalPattern(c.lang);
    sheet(
      c,
      p[c.lang],
      Builder(
        builder: (ctx) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              p['latin'],
              style: const TextStyle(fontStyle: FontStyle.italic),
            ),
            const Divider(height: 28),
            Text(c.t.fieldNotes, style: Theme.of(c).textTheme.titleLarge),
            Text(p['notes'][c.lang]),
            const SizedBox(height: 18),
            Text(c.t.reference, style: Theme.of(c).textTheme.titleLarge),
            Text(c.t.faoContext),
            const SizedBox(height: 12),
            Text('${c.t.height} · ${fmt.format(p['height'])} m'),
            Text(
              '${c.t.roots} · ${(p['roots'] as List).map(fmt.format).join('–')} m',
            ),
            const Divider(height: 28),
            Text(c.t.sources, style: Theme.of(c).textTheme.titleMedium),
            SelectableText(
              "${g.source['title']}\n${g.source['height']}, ${g.source['roots']}\n${g.source['url']}",
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                sowForm(c, ref, s, g, crop: p['id']);
              },
              icon: const Icon(Icons.add_location_alt_outlined),
              label: Text(c.t.addToBed),
            ),
          ],
        ),
      ),
    );
  }
}

class CropMark extends StatelessWidget {
  const CropMark(this.grain, {super.key});
  final bool grain;
  @override
  Widget build(BuildContext c) => Container(
    width: 48,
    height: 48,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(13),
      color: grain ? const Color(0xfff0e2bf) : const Color(0xffe4ead5),
    ),
    child: Icon(
      grain ? Icons.grass : Icons.eco_outlined,
      color: grain ? const Color(0xff795c24) : moss,
      size: 28,
    ),
  );
}
