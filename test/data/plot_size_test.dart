// Plot size arithmetic: metres to grid cells, the suggested grid cell for
// fields from a balcony box to a large field, and bed rescaling between cell
// sizes.
import 'package:flutter_test/flutter_test.dart';
import 'package:pip_plot/data/grid.dart';
import 'package:pip_plot/data/plot_size.dart';

void main() {
  test('Metres become whole centimetres and cells cover the field', () {
    expect(centimetresOf(12), 1200);
    expect(centimetresOf(0.3), 30);
    expect(centimetresOf(2.345), 235);
    expect(centimetresOf(0), isNull);
    expect(centimetresOf(0.001), isNull);
    expect(centimetresOf(double.nan), isNull);
    expect(cellsCovering(1200, 50), 24);
    expect(cellsCovering(1210, 50), 25);
    expect(cellsCovering(30, 10), 3);
  });

  test('The suggested cell keeps the grid small enough to work with', () {
    expect(suggestedCellCm(1200, 800), 50);
    expect(suggestedCellCm(80, 20), 10);
    expect(suggestedCellCm(600, 600), 25);
    expect(suggestedCellCm(10000, 5000), 500);
    expect(suggestedCellCm(200000, 100000), 1000);
    expect(suggestedCellCm(300000, 100), isNull);
  });

  test('Plot sizes stay within 1 to 200 cells per side', () {
    expect(validPlotSize(200, 1, 50), isTrue);
    expect(validPlotSize(201, 1, 50), isFalse);
    expect(validPlotSize(1, 0, 50), isFalse);
    expect(validPlotSize(1, 1, 0), isFalse);
  });

  test('Beds rescale only when they line up with the new cell', () {
    const bed = GridRect(1, 2, 3, 4);
    expect(rescaledRect(bed, 50, 25), const GridRect(2, 4, 6, 8));
    expect(rescaledRect(bed, 50, 50), bed);
    expect(
      rescaledRect(const GridRect(2, 4, 6, 8), 25, 50),
      const GridRect(1, 2, 3, 4),
    );
    expect(rescaledRect(bed, 50, 100), isNull);
    expect(rescaledRect(bed, 50, 20), isNull);
  });
}
