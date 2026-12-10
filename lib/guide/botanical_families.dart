// Botanical families of the taxa in the bundled atlas, checked against the GBIF taxonomy.
import '../l10n/strings.dart';

String botanicalFamily(String? cropId, Strings t) => switch (cropId) {
  'carrot' => t.familyApiaceae,
  'radish' => t.familyBrassicaceae,
  'lettuce' || 'cornflower' || 'cosmos' || 'dahlia' => t.familyAsteraceae,
  'bush_bean' || 'pea' => t.familyFabaceae,
  'beet' => t.familyAmaranthaceae,
  'onion' => t.familyAmaryllidaceae,
  'cucumber' => t.familyCucurbitaceae,
  'tomato' || 'potato' => t.familySolanaceae,
  'spring_wheat' || 'winter_wheat' => t.familyPoaceae,
  'apple' ||
  'sour_cherry' ||
  'plum' ||
  'pear' ||
  'sweet_cherry' ||
  'raspberry' ||
  'strawberry' ||
  'rose' => t.familyRosaceae,
  'blackcurrant' || 'redcurrant' || 'gooseberry' => t.familyGrossulariaceae,
  'highbush_blueberry' => t.familyEricaceae,
  'corn_poppy' => t.familyPapaveraceae,
  'tulip' => t.familyLiliaceae,
  'hydrangea' => t.familyHydrangeaceae,
  'forsythia' => t.familyOleaceae,
  'flower_meadow' => t.familyMixed,
  _ => t.familyUnknown,
};
