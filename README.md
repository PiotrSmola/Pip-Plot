# Pip & Plot

An offline garden planner and growing journal for Android, available in English and Polish. Create a plot, draw beds on a grid, and record what happens in each place through the seasons.

## Install the Android beta

Open a successful **APK** workflow run for `main` and download **pip-plot-apk** from its artifacts.
Extract the ZIP and open `app-release.apk` on an Android device. The Actions build uses test signing.
Before installing a build signed with a different key, export a backup of any gardens you want to keep.

1. Turn on airplane mode. Open the app and add a plot and a place.
2. Open the crop guide, select a crop and record a sowing. Close and reopen the app and find the
   planting in the overview.
3. Record work and a harvest, then copy the layout into the next season. Use **Previous season** to
   see the first season's records again.
4. Export a backup from Settings. To verify recovery without disturbing your original garden, restore
   the file on a fresh test installation and check both seasons.

[Android APK runs](https://github.com/PiotrSmola/Pip-Plot/actions/workflows/apk.yml) ·
[English, Polish and seasonal screenshots](docs/screenshots/gallery.md)

## Using the app

- **Overview** — see active crops, possible harvest windows and recent work for the selected season.
- **Plan** — name a plot and select its harvest year. Add places from the list or draw them in edit mode. Tap a place to record a sowing, work or harvest. Finish a crop to clear the place for another sowing.
- **Journal** — record one task against multiple places. Filter by place or task, then edit or delete an entry.
- **Harvests** — record individual pickings, varieties and optional grain moisture readings. Totals combine grams and kilograms and keep counts separate.
- **Crop guide** — browse twelve bundled crop profiles and assign a crop to a free place. Search works with English, Polish and botanical names.

Seasons use the year of harvest, so winter wheat sown in autumn belongs to the following harvest year. Copy a layout from the plot selector to start the next season. Each place retains its history across copies.

Use **Settings → Backup** to export a JSON file through the Android document picker. To restore, select the file, check the record counts, and confirm replacement. The app validates the relationships and dates before committing the replacement in SQLite.

## Development

Use Flutter **3.50.1**, Java **21** and the Android SDK. Contribution guidelines are in `docs/CONTRIBUTING.md` and the v1 plan in `docs/PLAN.md`. From the repository root:

```sh
flutter pub get --enforce-lockfile
dart format lib test
dart run build_runner build
flutter analyze
flutter test --timeout 60s
flutter run
```

Build an installable development package with `flutter build apk --debug`. The output is `build/app/outputs/flutter-apk/app-debug.apk`. To sign a distribution build, provide `android/key.properties` with `storeFile` (absolute or relative to `android/app`), `storePassword`, `keyAlias` and `keyPassword`, then run `flutter build apk --release`. Without it the release build is signed with the debug key. Keep the signing key and its configuration outside version control. Pushing a `v*` tag runs `.github/workflows/release.yml`, which signs the APK from the `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS` and `KEY_PASSWORD` repository secrets and publishes a pre-release.

Run the **Release** workflow manually on `main` to verify the signing secrets and build a signed APK. A successful manual run is a preflight for tagging. Use an annotated tag matching the version before `+` in `pubspec.yaml` to publish the APK and its SHA-256 checksum.

## Data and editorial scope

User records live in a local Drift/SQLite database. The app needs no account or internet connection.
Guide content, translations, icons and fonts are included in the APK. The carrot and winter wheat
profiles include growing guidance for Poland. The other ten profiles include FAO field-model
reference data for height, rooting depth and water use. Their Polish growing calendars and care
guidance are still under review.

[Guide sources](docs/guide-sources.md) · [Bundled icon licence](assets/icons/LICENSE.txt) ·
[DM Sans licence](assets/fonts/DM-Sans-OFL.txt) · [Source Serif licence](assets/fonts/Source-Serif-OFL.txt)

The widget tests exercise first launch, crop assignment and language support. Database tests cover crop succession, autumn sowing, multi-place work, mass conversion, preservation of earlier layouts and restoring a two-season backup into a fresh database. Physical-phone gesture and Android document-provider checks are part of release acceptance.

## Android beta verification

Run the end-to-end check on a disposable Android 11 emulator set to English, with a clean
Downloads folder and Pip & Plot absent. Pass the release APK you intend to verify. The check installs
it in airplane mode, records a sowing, restarts the app, and records work and a harvest. It copies a
season, exports through Android's file picker, restores the backup into a clean database and checks
that a malformed file leaves the saved garden intact.

```sh
python3 test/android/beta_smoke.py build/app/outputs/flutter-apk/app-release.apk
```
