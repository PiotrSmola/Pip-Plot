<p align="center"><img src="docs/assets/logo.svg" alt="Pip &amp; Plot logo" width="112"></p>

# Pip & Plot

**[Download the latest Android beta APK · 0.4.1-beta.1](https://github.com/PiotrSmola/Pip-Plot/releases/download/v0.4.1-beta.1/pip-plot-v0.4.1-beta.1.apk)**

[SHA-256 checksum](https://github.com/PiotrSmola/Pip-Plot/releases/download/v0.4.1-beta.1/pip-plot-v0.4.1-beta.1.apk.sha256) · [Release notes](https://github.com/PiotrSmola/Pip-Plot/releases/tag/v0.4.1-beta.1) · [All releases](https://github.com/PiotrSmola/Pip-Plot/releases)

**Upgrading from an earlier beta?** Export a garden backup before uninstalling. Each beta build can use a different Android signing key.

An offline garden planner and growing journal for Android. Draw your beds, record what grows in each
place and see what you sowed, tended and harvested in previous seasons. Available in Polish and English.

<p align="center"><img src="docs/preview/gallery_en_spring_welcome.webp" alt="Spring welcome screen with a flowering orchard" width="300"></p>

## What's new in 0.4.1

- See active crops, possible harvests and free places together at the top of the overview.
- Choose a spring orchard, summer pasture or autumn field. The new illustrations fill the screen in light and dark modes.
- Identify all 32 guide plants by the foreground of each landscape, from leaf veins and grain heads to fruit clusters and layered petals.
- Spot planted beds by their furrows. The grid and labels now follow dark mode too.
- Check due dates in the calendar, scan stock labels in the seed inventory and filter journal entries side by side when space allows.

[Browse the new screens](docs/preview/README.md) · [Crop illustrations](docs/preview/README.md#crop-illustrations) · [Compare with 0.4.0](docs/preview/README.md#before-and-after)

## Features

- **Overview** — see active crops, possible harvest windows and recent work for the selected season.
  In Today in the garden, complete tasks due today and overdue tasks.
- **Plot plan** — draw, move and resize places on a grid, or open them from a list. A place shows its
  active crop, variety, recent work and growing history.
- **Crop rotation history** — open a bed to see what grew there by harvest year, with varieties,
  planting dates and botanical families. While recording a sowing, see the most recent planting
  from the same family on the chosen bed.
- **Ornamental plants** — keep flowers and shrubs in a collection without drawing a plot. Open their
  atlas profiles, plan care, and see work and photos from earlier seasons.
- **Seasons** — copy a layout while keeping earlier records. Seasons follow the harvest year, so
  winter wheat sown in autumn belongs to the following year.
- **Journal** — record work for several places at once. Filter by place or task, and edit or delete entries.
- **Tasks** — choose a place, work type and due date. Set an optional offline Android reminder and
  record the work in the journal when it is done.
- **Calendar** — tap any day in the week strip to jump to its tasks. Schedule recurring tasks, skip
  a date or stop a series. Start a task from growing guidance in the crop guide.
- **Seed inventory** — track seed lots by crop, variety, purchase year and stock status. Check
  supplies for the chosen crop when recording a sowing.
- **Plant observations** — keep a dated timeline of budding, flowering, frost, pests and notes for a
  bed or a plant in the collection. Browse previous seasons and filter by observation type.
- **Photos** — attach images from the camera or system picker to journal entries and observations.
  Both share 16 MB of compressed photo storage per garden, with up to six per entry.
- **Harvests** — log individual pickings, varieties and optional grain moisture for wheat. Totals
  combine grams and kilograms and keep counts separate.
- **Compare seasons** — see when a crop was started and first harvested in two seasons. Compare
  varieties and see mass and piece totals separately.
- **Crop guide** — browse 32 illustrated profiles for vegetables, field crops, fruit, flowers,
  ornamental shrubs and meadows. Search by English, Polish or botanical name and add a crop to a place from its card.
- **Backup** — export and restore a versioned JSON file with Android's file picker. Preview the record
  counts before confirming replacement. Format 5 includes seed lots, recurring tasks, observations
  and their photos. It accepts backups from formats 1–4.
- **Appearance** — choose spring blossoms, a clover pasture or an autumn stubble field as the page
  background. Each scene has a day and a dusk version that can follow the system setting. Layouts
  support large text, portrait and landscape screens, tablets and foldables.

Use **More** at the right of the dock to open Calendar, Seed inventory, Harvests, Crop guide and
Compare seasons. Narrow screens and larger text can move more destinations into the same drawer.

## Architecture highlights

- **Season data in SQLite** — Drift links planting, work and harvest records to the places used in
  each season. Stable place identities connect records when layouts are copied.
- **Reactive screens** — Riverpod providers expose the garden snapshot and preferences. A committed
  write updates the screens that use them.
- **Backup validation** — the import checks the file format, dates and links between records before
  replacing the garden in one SQLite transaction.
- **Offline guide** — the APK bundles translated crop data, illustrations and fonts. Facts include
  units, growing context and source references.

## Tech stack

| Area | Technologies |
| --- | --- |
| App | Flutter 3.50.1, Dart 3.14, Material 3 (`material_ui`) |
| State and storage | Riverpod, Drift and SQLite |
| Backup | Versioned JSON and Android Storage Access Framework |
| Languages | `flutter_localizations`, PL and EN ARB files |
| Quality | Flutter widget and screenshot tests, `flutter analyze`, GitHub Actions |

## Install the beta

1. Download the APK from the link at the top of this README.
2. Open the APK on an Android 7.0 or newer phone. If prompted, allow your browser or file manager to
   install apps from that source.
3. Open Pip & Plot and create your first plot.

If Android refuses an update, open **Settings → Backup** in the installed app. Export the garden
to a file outside the app and check that the file is saved. Then uninstall the old APK, install
the new one and restore your backup.

For a quick offline check, turn on airplane mode, create a plot and sow a crop from the guide. Reopen
the app to check the sowing, record work and a harvest, then copy the layout into the next season.
Export a backup from Settings and try restoring it on a fresh test installation.

## Contributing

See the [project plan](docs/PLAN.md) and [contribution rules](docs/CONTRIBUTING.md).

## Prerequisites

- Flutter 3.50.1 with Dart 3.14
- Android SDK platform 36 and Java 21

## Quick start

```sh
git clone https://github.com/PiotrSmola/Pip-Plot.git
cd Pip-Plot
flutter pub get --enforce-lockfile
dart run build_runner build
flutter run
```

## Development commands

```sh
flutter pub get --enforce-lockfile
git ls-files -z -- '*.dart' | xargs -0 dart format
dart run build_runner build
flutter analyze
flutter test --timeout 60s
SCREENSHOTS=1 flutter test --timeout 120s test/screenshots
flutter build apk --release
```

Run the end-to-end check on a disposable Android 11 emulator set to English with a clean Downloads
folder and Pip & Plot absent. The check installs the APK in airplane mode, records work and a harvest,
copies a season and verifies backup and recovery through the file picker.

```sh
python3 test/android/beta_smoke.py build/app/outputs/flutter-apk/app-release.apk
```

## Releases

An annotated `v*` tag matching the version before `+` in `pubspec.yaml` triggers the
[Release workflow](.github/workflows/release.yml). It publishes a GitHub pre-release with the APK and
its SHA-256 checksum. A manual run builds the APK as a preflight. Update the direct download
link at the top of the README to the new tagged APK, then verify it after publication.

The beta uses an Android debug key by default. To use a stable signing key, set all four Actions
secrets (`KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`). For a local signed build,
set `storeFile`, `storePassword`, `keyAlias` and `keyPassword` in `android/key.properties`. Keep the
keystore and signing configuration outside version control.

## Privacy and sources

Garden records live in the app's private SQLite database. The release APK runs entirely offline and
Android Auto Backup is disabled. The JSON backup goes to the location you choose in the system file picker.

All 32 crop guide profiles include sourced growing or care information. The ten updated vegetable
and cereal cards keep FAO figures as field references. The guide cites freely accessible publications,
describes the facts in original Polish and English wording and uses original illustrations.

[Guide sources](docs/guide-sources.md) · [Icon licence](assets/icons/LICENSE.txt) ·
[DM Sans licence](assets/fonts/DM-Sans-OFL.txt) · [Source Serif licence](assets/fonts/Source-Serif-OFL.txt)

## Screenshots

| Overview | Plot plan | Crop guide |
| --- | --- | --- |
| <img src="docs/preview/phone_en_overview.webp" width="205" alt="Season overview"> | <img src="docs/preview/phone_en_plan.webp" width="205" alt="Plot plan"> | <img src="docs/preview/phone_en_guide.webp" width="205" alt="Crop guide"> |

| Polish overview | Polish plot plan | Autumn in dark mode |
| --- | --- | --- |
| <img src="docs/preview/phone_pl_autumn_overview.webp" width="205" alt="Przegląd sezonu"> | <img src="docs/preview/phone_pl_summer_plan.webp" width="205" alt="Plan działki"> | <img src="docs/preview/gallery_pl_dark_autumn_welcome.webp" width="205" alt="Jesienny ekran w trybie ciemnym"> |

[Full screenshot gallery](docs/preview/README.md) · [Screenshot test instructions](docs/screenshots.md)
