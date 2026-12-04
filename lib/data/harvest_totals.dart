// Season harvest totals grouped by crop, variety and kind of unit: grams and
// kilograms are summed together in kilograms, pieces are counted separately.
import 'garden_database.dart';
import 'garden_snapshot.dart';

enum TotalUnit { kg, pcs }

typedef TotalKey = ({
  String? cropId,
  String? customName,
  String variety,
  TotalUnit unit,
});

Map<TotalKey, double> harvestTotals(
  Iterable<Harvest> harvests,
  GardenSnapshot snapshot,
) {
  final totals = <TotalKey, double>{};
  for (final harvest in harvests) {
    final planting = snapshot.planting(harvest.plantingId)!;
    final key = (
      cropId: planting.cropId,
      customName: planting.customName,
      variety: planting.variety,
      unit: harvest.unit == HarvestUnit.pcs ? TotalUnit.pcs : TotalUnit.kg,
    );
    final amount = harvest.unit == HarvestUnit.g
        ? harvest.amount / 1000
        : harvest.amount;
    totals.update(key, (sum) => sum + amount, ifAbsent: () => amount);
  }
  return totals;
}
