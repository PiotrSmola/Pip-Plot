# Screenshot tests

`test/screenshots/screenshots_test.dart` renders the welcome screen and a seeded garden on several screen sizes and
writes one PNG per case to `build/screenshots/`. It is meant for looking at the UI without a device and
for catching layout overflows. The tests are skipped unless `SCREENSHOTS=1` is set, so the normal
`flutter test` run in CI reports them as skipped.

## Running

```sh
flutter pub get --enforce-lockfile
dart run build_runner build
SCREENSHOTS=1 flutter test --timeout 120s test/screenshots
```

Run a single case with `--plain-name`, e.g. `--plain-name phone_pl_place_sheet`.

Each case fails when Flutter reports a layout error during rendering (for example
"A RenderFlex overflowed by 35 pixels on the right"); the failure message names the case. The PNG is
written before that check, so the broken screen can still be inspected.

## How the screens are produced

- Fonts: DM Sans, Source Serif 3 and MaterialIcons are loaded from `FontManifest.json` with
  `FontLoader`, so text and icons are real glyphs instead of test boxes. Characters missing from those
  fonts (for example `▾`) render as a box here, while a phone would use a system fallback font.
- Crop and work illustrations load before rendering. The guide adds a distinct painted foreground for each crop.
  The phone cases cover every guide category in Polish with both light and dark themes.
- Data: an in-memory drift database seeded through `GardenRepository`: plot "Za domem", season 2026 with
  "Przy płocie" (carrot), "Grządka 2" (radish finished, then bush bean), "Pole" (winter wheat sown
  2025-10-01, harvest with grain moisture), "Pod oknem" (outdoor tomato) and an empty "Zioła"; four jobs
  (one watering for two beds, one custom job for two beds) and harvests in g, kg and pieces.
- Language comes from the stored preference (`setLanguage`) and the system locale; dark mode sets
  `platformBrightness`; the seasonal welcome cases select a stored palette; large text sets `textScaleFactor`.
- Display sizes are logical pixels (dp) multiplied by the device pixel ratio; the PNG is captured at that
  ratio, so its size equals the physical screen.

## Files

Names follow `<device>_<language>[_dark][_<palette>][_text200]_<screen>.png`. The
[current gallery](preview/README.md) includes English and Polish screenshots and comparisons
with [0.4.0-beta.1](screenshots/gallery.md). The WebP images use the original capture dimensions.
The full PNG files remain in `build/screenshots/` after a test run.

For a quick check of the seasonal welcome screens, drawer and settings, run the following command.

```sh
SCREENSHOTS=1 flutter test --timeout 120s test/screenshots --name 'gallery_pl_.*welcome|phone_pl_summer_more|phone_pl_spring_(styles|seasons|settings)'
```

| Device | Size | Cases |
| --- | --- | --- |
| `gallery` | 412×915 dp, DPR 1.5 | welcome screen in `en` and `pl`, all three seasonal palettes and two brightness modes |
| `phone` | 412×915 dp, DPR 2.625 | every screen in `en` and `pl`; `en` dark plan, journal and place sheet; `en` and `pl` at 200% text for plan, journal and place sheet |
| `small_phone` | 360×640 dp, DPR 3 | every screen in `pl` at 200% text |
| `landscape` | 915×412 dp, DPR 2.625 | `en` plan, journal, place sheet |
| `tablet` | 1280×800 dp, DPR 2 | `pl` plan, journal, harvests |
| `foldable` | 1768×2208 px, DPR 2.6 (680×849 dp), flat vertical fold in the middle | `en` plan, journal, place sheet |
| `foldable_book` | same size, 20 dp vertical hinge, half opened | `pl` place sheet |
