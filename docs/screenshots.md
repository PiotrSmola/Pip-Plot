# Screenshot tests

`test/screenshots/screenshots_test.dart` renders the app with a seeded garden on several screen sizes and
writes one PNG per case to `build/screenshots/`. It is meant for looking at the UI without a device and
for catching layout overflows. The tests are skipped unless `SCREENSHOTS=1` is set, so the normal
`flutter test` run in CI reports them as skipped.

## Running

```sh
export PATH=/opt/sdk/flutter/bin:$PATH ANDROID_HOME=/opt/sdk/android
flutter pub get
dart run build_runner build --delete-conflicting-outputs
SCREENSHOTS=1 flutter test --timeout 120s test/screenshots
```

Run a single case with `--plain-name`, e.g. `--plain-name phone_pl_place_sheet`.

Each case fails when Flutter reports a layout error during rendering (for example
"A RenderFlex overflowed by 35 pixels on the right"); the failure message names the case. The PNG is
written before that check, so the broken screen can still be inspected.

## How the screens are produced

- Fonts: Atkinson Hyperlegible Next, Alegreya and MaterialIcons are loaded from `FontManifest.json` with
  `FontLoader`, so text and icons are real glyphs instead of test boxes. Characters missing from those
  fonts render as a box here, while a phone would use a system fallback font.
- Data: an in-memory drift database seeded through `GardenRepository`: plot "Za domem", season 2026 with
  "Przy płocie" (carrot), "Grządka 2" (radish finished, then bush bean), "Pole" (winter wheat sown
  2025-10-01, harvest with grain moisture), "Pod oknem" (outdoor tomato) and an empty "Zioła"; four jobs
  (one watering for two beds, one custom job for two beds) and harvests in g, kg and pieces.
- Language comes from the stored preference (`setLanguage`) and the system locale; palette and
  light/dark come from the stored preferences (`setPalette`, `setBrightness`), so dark cases use the
  real dark theme; the picker cases leave the palette unset; large text sets `textScaleFactor`.
- Display sizes are logical pixels (dp) multiplied by the device pixel ratio; the PNG is captured at that
  ratio, so its size equals the physical screen.

## Files

Names follow `<device>_<language>[_<palette>][_dark][_text200]_<screen>.png`; the palette is omitted
for summer, the default. Screens: `plan`, `journal`, `harvests`, `guide` (crop guide tab),
`place_sheet` (plan tab with the "Przy płocie" bed sheet open), `picker` (first-launch palette
picker), `settings` (settings sheet) and `more` (the dock's "More" drawer). `scenes.png` shows the
three seasonal scenes in their light and dark variants.

| Device | Size | Cases |
| --- | --- | --- |
| `phone` | 412×915 dp, DPR 2.625 | every screen in `en` and `pl`; `en` dark plan, journal and place sheet; `en` and `pl` at 200% text for plan, journal and place sheet |
| `phone` (palettes) | 412×915 dp, DPR 2.625 | `en` plan and `pl` journal for spring, summer and autumn, light and dark; picker `en` light and `pl` dark; settings `pl` spring and `en` dark |
| `small_phone` | 360×640 dp, DPR 3 | every screen in `pl` at 200% text, plus the picker and the "More" drawer |
| `landscape` | 915×412 dp, DPR 2.625 | `en` plan, journal, place sheet; `pl` autumn dark plan |
| `tablet` | 1280×800 dp, DPR 2 | `pl` plan, journal, harvests |
| `foldable` | 1768×2208 px, DPR 2.6 (680×849 dp), flat vertical fold in the middle | `en` plan, journal, place sheet |
| `foldable_book` | same size, 20 dp vertical hinge, half opened | `pl` place sheet |
