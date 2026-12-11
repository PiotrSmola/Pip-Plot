// Botanical families of the taxa in the bundled atlas, checked against the GBIF taxonomy.
import '../l10n/strings.dart';

enum _Family {
  apiaceae,
  brassicaceae,
  asteraceae,
  fabaceae,
  amaranthaceae,
  amaryllidaceae,
  cucurbitaceae,
  solanaceae,
  poaceae,
  rosaceae,
  grossulariaceae,
  ericaceae,
  papaveraceae,
  liliaceae,
  hydrangeaceae,
  oleaceae,
}

bool sameBotanicalFamily(String? first, String? second) {
  final family = _familyOf(first);
  return family != null && family == _familyOf(second);
}

String botanicalFamily(String? cropId, Strings t) =>
    switch (_familyOf(cropId)) {
      _Family.apiaceae => t.familyApiaceae,
      _Family.brassicaceae => t.familyBrassicaceae,
      _Family.asteraceae => t.familyAsteraceae,
      _Family.fabaceae => t.familyFabaceae,
      _Family.amaranthaceae => t.familyAmaranthaceae,
      _Family.amaryllidaceae => t.familyAmaryllidaceae,
      _Family.cucurbitaceae => t.familyCucurbitaceae,
      _Family.solanaceae => t.familySolanaceae,
      _Family.poaceae => t.familyPoaceae,
      _Family.rosaceae => t.familyRosaceae,
      _Family.grossulariaceae => t.familyGrossulariaceae,
      _Family.ericaceae => t.familyEricaceae,
      _Family.papaveraceae => t.familyPapaveraceae,
      _Family.liliaceae => t.familyLiliaceae,
      _Family.hydrangeaceae => t.familyHydrangeaceae,
      _Family.oleaceae => t.familyOleaceae,
      null => cropId == 'flower_meadow' ? t.familyMixed : t.familyUnknown,
    };

_Family? _familyOf(String? cropId) => switch (cropId) {
  'carrot' => _Family.apiaceae,
  'radish' => _Family.brassicaceae,
  'lettuce' || 'cornflower' || 'cosmos' || 'dahlia' => _Family.asteraceae,
  'bush_bean' || 'pea' => _Family.fabaceae,
  'beet' => _Family.amaranthaceae,
  'onion' => _Family.amaryllidaceae,
  'cucumber' => _Family.cucurbitaceae,
  'tomato' || 'potato' => _Family.solanaceae,
  'spring_wheat' || 'winter_wheat' => _Family.poaceae,
  'apple' ||
  'sour_cherry' ||
  'plum' ||
  'pear' ||
  'sweet_cherry' ||
  'raspberry' ||
  'strawberry' ||
  'rose' => _Family.rosaceae,
  'blackcurrant' || 'redcurrant' || 'gooseberry' => _Family.grossulariaceae,
  'highbush_blueberry' => _Family.ericaceae,
  'corn_poppy' => _Family.papaveraceae,
  'tulip' => _Family.liliaceae,
  'hydrangea' => _Family.hydrangeaceae,
  'forsythia' => _Family.oleaceae,
  _ => null,
};
