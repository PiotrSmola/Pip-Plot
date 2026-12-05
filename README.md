# Pip & Plot

An offline garden planner and growing journal for Android, available in English and Polish. Create a plot, draw beds on a grid, and record what happens in each place through the seasons.

## Using the app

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
flutter analyze
flutter test --timeout 60s
flutter run
```

Build an installable development package with `flutter build apk --debug`. The output is `build/app/outputs/flutter-apk/app-debug.apk`. To sign a distribution build, provide `android/key.properties` with `storeFile` (absolute or relative to `android/app`), `storePassword`, `keyAlias` and `keyPassword`, then run `flutter build apk --release`. Without it the release build is signed with the debug key. Keep the signing key and its configuration outside version control. Pushing a `v*` tag runs `.github/workflows/release.yml`, which signs the APK from the `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS` and `KEY_PASSWORD` repository secrets and publishes a pre-release.

## Data and editorial scope

User records live in a local Drift/SQLite database. The guide, translations and fonts are bundled with the app. Each crop profile includes reference height and rooting depth from FAO Irrigation and Drainage Paper 56, tables 12 and 22. These field-model values describe reference conditions. Polish regional sowing windows and grain storage thresholds await source verification.

The widget tests exercise first launch, crop assignment and language support. Database tests cover crop succession, autumn sowing, multi-place work, mass conversion, preservation of earlier layouts and restoring a two-season backup into a fresh database. Physical-phone gesture and Android document-provider checks are part of release acceptance.

## Android beta verification

Run the **APK** workflow manually with **Run the offline beta smoke test on an Android emulator**.
It installs the release APK in airplane mode, records a sowing, restarts the app, and records work and
a harvest. It copies a season and exports through Android's file picker, restores the backup into a
clean database and checks that a malformed file leaves the saved garden intact.

To run the same check locally, connect one disposable English-language Android emulator with a
clean Downloads folder and Pip & Plot absent. Use the same APK you intend to verify.

```sh
python3 test/android/beta_smoke.py build/app/outputs/flutter-apk/app-release.apk
```
