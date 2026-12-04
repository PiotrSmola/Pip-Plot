// The bundled crop guide and the data layer agree on which crops record grain
// moisture at harvest.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pip_plot/data/garden_snapshot.dart';
import 'package:pip_plot/guide/crop_guide.dart';

void main() {
  test('Grain moisture crops match between the guide and the data layer', () {
    final guide = CropGuide.parse(
      File('assets/guide/crops.json').readAsStringSync(),
    );
    expect({
      for (final crop in guide.crops)
        if (crop.tracksGrainMoisture) crop.id,
    }, grainMoistureCropIds);
  });
}
