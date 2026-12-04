// Prototype crop guide (format version 1 with FAO-56 reference values),
// kept until the sourced guide format replaces it.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/garden_database.dart';
import '../common/localized.dart';
import '../common/sheets.dart';

typedef GuideEntry = Map<String, dynamic>;

final guideProvider = FutureProvider<Guide>(
  (ref) async =>
      Guide.parse(await rootBundle.loadString('assets/guide/crops.json')),
);

class Guide {
  const Guide(this.crops, this.source);

  factory Guide.parse(String json) {
    final document = jsonDecode(json) as Map<String, dynamic>;
    return Guide(
      List<GuideEntry>.from(document['crops'] as List),
      document['source'] as GuideEntry,
    );
  }

  final List<GuideEntry> crops;
  final GuideEntry source;

  List<String> get cropIds => [for (final crop in crops) crop['id'] as String];

  String nameOf(String? cropId, String lang) =>
      crops.where((crop) => crop['id'] == cropId).firstOrNull?[lang]
          as String? ??
      cropId ??
      '';

  String plantingName(Planting planting, String lang) =>
      planting.customName ?? nameOf(planting.cropId, lang);
}

class PrototypeGuideTab extends StatefulWidget {
  const PrototypeGuideTab({
    required this.guide,
    required this.onAddToPlace,
    super.key,
  });

  final Guide guide;
  final void Function(String cropId) onAddToPlace;

  @override
  State<PrototypeGuideTab> createState() => _PrototypeGuideTabState();
}

class _PrototypeGuideTabState extends State<PrototypeGuideTab> {
  String search = '';
  String group = 'all';

  @override
  Widget build(BuildContext context) {
    final query = search.trim().toLowerCase();
    final crops = widget.guide.crops.where(
      (crop) =>
          (group == 'all' || crop['group'] == group) &&
          [
            'pl',
            'en',
            'latin',
          ].any((key) => (crop[key] as String).toLowerCase().contains(query)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          onChanged: (value) => setState(() => search = value),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            labelText: context.t.search,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            for (final (key, label) in [
              ('all', context.t.all),
              ('veg', context.t.veg),
              ('field', context.t.field),
            ])
              ChoiceChip(
                selected: group == key,
                onSelected: (_) => setState(() => group = key),
                label: Text(label),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (crops.isEmpty) QuietState(Icons.search_off, context.t.noResults),
        for (final crop in crops)
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 5,
              ),
              leading: CropMark(isFieldCrop: crop['group'] == 'field'),
              title: Text(
                crop[context.lang] as String,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              subtitle: Text(
                crop['latin'] as String,
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showDetails(context, crop),
            ),
          ),
      ],
    );
  }

  void _showDetails(BuildContext context, GuideEntry crop) {
    final source = widget.guide.source;
    final format = NumberFormat.decimalPattern(context.lang);
    showSheet(
      context,
      crop[context.lang] as String,
      Builder(
        builder: (sheetContext) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              crop['latin'] as String,
              style: const TextStyle(fontStyle: FontStyle.italic),
            ),
            const Divider(height: 28),
            Text(
              context.t.fieldNotes,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(crop['notes'][context.lang] as String),
            const SizedBox(height: 18),
            Text(
              context.t.reference,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(context.t.faoContext),
            const SizedBox(height: 12),
            Text('${context.t.height} · ${format.format(crop['height'])} m'),
            Text(
              '${context.t.roots} · '
              '${(crop['roots'] as List).map(format.format).join('–')} m',
            ),
            const Divider(height: 28),
            Text(
              context.t.sources,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            SelectableText(
              '${source['title']}\n${source['height']}, ${source['roots']}\n'
              '${source['url']}',
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(sheetContext);
                widget.onAddToPlace(crop['id'] as String);
              },
              icon: const Icon(Icons.add_location_alt_outlined),
              label: Text(context.t.addToBed),
            ),
          ],
        ),
      ),
    );
  }
}

class CropMark extends StatelessWidget {
  const CropMark({required this.isFieldCrop, super.key});

  final bool isFieldCrop;

  @override
  Widget build(BuildContext context) => Container(
    width: 48,
    height: 48,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(13),
      color: isFieldCrop ? const Color(0xfff0e2bf) : const Color(0xffe4ead5),
    ),
    child: Icon(
      isFieldCrop ? Icons.grass : Icons.eco_outlined,
      color: isFieldCrop ? const Color(0xff795c24) : moss,
      size: 28,
    ),
  );
}
