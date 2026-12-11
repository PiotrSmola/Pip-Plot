// Garden-wide seed lots with purchase details and a stock filter.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/garden_database.dart';
import '../../data/garden_exception.dart';
import '../../data/garden_snapshot.dart';
import '../../data/providers.dart';
import '../../guide/crop_guide.dart';
import '../common/garden_icons.dart';
import '../common/localized.dart';
import '../common/sheets.dart';
import '../forms/planting_forms.dart' show customCropOption;

class SeedInventoryTab extends ConsumerStatefulWidget {
  const SeedInventoryTab({
    required this.snapshot,
    required this.guide,
    super.key,
  });

  final GardenSnapshot snapshot;
  final CropGuide guide;

  @override
  ConsumerState<SeedInventoryTab> createState() => _SeedInventoryTabState();
}

class _SeedInventoryTabState extends ConsumerState<SeedInventoryTab> {
  SeedStock? _filter;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final repository = ref.read(repositoryProvider);
    final lots = widget.snapshot.seedLots;
    String nameOf(SeedLot lot) =>
        lot.customName ?? widget.guide.nameOf(lot.cropId!, context.lang);
    final visible =
        lots.where((lot) => _filter == null || lot.stock == _filter).toList()
          ..sort((a, b) {
            final byCrop = nameOf(a)
                .toLowerCase()
                .compareTo(nameOf(b).toLowerCase());
            return byCrop != 0 ? byCrop : a.variety.compareTo(b.variety);
          });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => _edit(context),
          icon: const Icon(Icons.add),
          label: Text(t.seedAddLot),
        ),
        if (lots.isNotEmpty) ...[
          const SizedBox(height: 12),
          choiceInput(
            t.seedStock,
            _filter == null ? 0 : _filter!.index + 1,
            {
              0: t.seedAllStock,
              for (final stock in SeedStock.values)
                stock.index + 1: seedStockLabel(stock, t),
            },
            (value) => setState(
              () => _filter = value == 0 ? null : SeedStock.values[value - 1],
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (visible.isEmpty)
          QuietState(
            Icons.inventory_2_outlined,
            lots.isEmpty ? t.seedEmpty : t.seedFilterEmpty,
          ),
        for (final lot in visible)
          Card(
            child: ListTile(
              leading: CropIcon(lot.cropId),
              title: Text(nameOf(lot)),
              subtitle: Text(
                [
                  if (lot.variety.isNotEmpty) lot.variety,
                  seedStockLabel(lot.stock, t),
                  if (lot.purchaseYear case final year?)
                    '${t.seedYear} · $year',
                  if (lot.note.isNotEmpty) lot.note,
                ].join('\n'),
              ),
              onTap: () => _edit(context, lot),
              trailing: PopupMenuButton<bool>(
                itemBuilder: (context) => [
                  PopupMenuItem(value: true, child: Text(t.edit)),
                  PopupMenuItem(value: false, child: Text(t.remove)),
                ],
                onSelected: (edit) async {
                  if (edit) {
                    await _edit(context, lot);
                  } else if (await confirm(
                    context,
                    t.confirmDelete,
                    t.remove,
                  )) {
                    await repository.deleteSeedLot(lot.id);
                  }
                },
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _edit(BuildContext context, [SeedLot? lot]) {
    final repository = ref.read(repositoryProvider);
    final guide = widget.guide;
    var cropId = lot == null
        ? guide.crops.first.id
        : lot.cropId ?? customCropOption;
    var customName = lot?.customName ?? '';
    var variety = lot?.variety ?? '';
    var year = lot?.purchaseYear?.toString() ?? '';
    var stock = lot?.stock ?? _filter ?? SeedStock.inStock;
    var note = lot?.note ?? '';
    return showFormSheet(
      context,
      lot == null ? context.t.seedAddLot : context.t.edit,
      (context, setState) => [
        choiceInput(
          context.t.crop,
          cropId,
          {
            for (final crop in guide.crops) crop.id: crop.name(context.lang),
            if (cropId != customCropOption && guide.byId(cropId) == null)
              cropId: cropId,
            customCropOption: context.t.ownCrop,
          },
          (value) => setState(() => cropId = value),
          iconFor: (id) => CropIcon(id, size: 24),
        ),
        if (cropId == customCropOption)
          textInput(
            context,
            context.t.ownCrop,
            (value) => customName = value,
            value: customName,
            required: true,
          ),
        textInput(
          context,
          context.t.variety,
          (value) => variety = value,
          value: variety,
        ),
        textInput(
          context,
          context.t.seedYear,
          (value) => year = value,
          value: year,
          numeric: true,
        ),
        choiceInput(context.t.seedStock, stock, {
          for (final status in SeedStock.values)
            status: seedStockLabel(status, context.t),
        }, (value) => setState(() => stock = value)),
        textInput(
          context,
          context.t.note,
          (value) => note = value,
          value: note,
        ),
      ],
      () {
        final text = year.trim();
        final parsed = int.tryParse(text);
        if (text.isNotEmpty &&
            (parsed == null || !RegExp(r'^\d{4}$').hasMatch(text))) {
          throw const GardenException(GardenProblem.invalidPurchaseYear);
        }
        return repository.saveSeedLot(
          lotId: lot?.id,
          cropId: cropId == customCropOption ? null : cropId,
          customName: cropId == customCropOption ? customName : null,
          variety: variety,
          purchaseYear: parsed,
          stock: stock,
          note: note,
        );
      },
    );
  }
}
