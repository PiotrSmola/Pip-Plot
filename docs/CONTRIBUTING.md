# Pip & Plot — project rules

Offline Android garden planner and growing journal (Flutter). Scope, data model and progress live in
`docs/PLAN.md`; read it before any change and record every new to-do there immediately.

## Development environment

Use Flutter 3.50.1, Dart 3.14, Java 21 and the Android SDK. Run the commands
in the README from the repository root. CI builds the APK and runs the full
test suite. Verify touch gestures and the Android file picker on a device.

## Workflow

- One topic per branch: issue → branch → commits → PR → CI green → review → merge.
- Commits: Conventional Commits in English (`feat:`, `fix:`, `build:`, `ci:`, `docs:`, `test:`,
  `refactor:`, `style:`, `chore:`). Author `Piotr Smoła <piotrsmola2002@gmail.com>`.
- Quality gate before each commit:
  1. `flutter pub get`
  2. `dart format lib test` (before codegen: generated `*.g.dart` files are not tracked or formatted)
  3. `dart run build_runner build`
  4. `flutter analyze` — zero issues, infos included
  5. tests of the changed code and its dependents with `--timeout 60s` (CI runs the full suite)
- Review pull requests against these rules and the plan before merging.

## Code

- Code, identifiers, docs and commits in English. UI strings only through ARB files (`lib/l10n/app_*.arb`),
  always in both `pl` and `en`.
- Comments: exactly one header block at the top of each file saying what the file is for; no other
  comments.
- Import `package:material_ui/material_ui.dart` (and `cupertino_ui` where needed), never
  `package:flutter/material.dart`, which is deprecated in Flutter 3.50. The generated `lib/l10n/strings*.dart`
  is excluded from analysis; localization delegates are listed explicitly in `lib/main.dart`.
- Dates of garden work are local calendar days stored as `YYYY-MM-DD` strings, never timestamps.
- A season is identified by its harvest year. Places keep stable ids across seasons; layouts are stored
  per season. Mass (g, kg) and counts (pcs) are summed separately.
- Every backup or import change keeps the "all or nothing" rule: a failed import leaves existing data intact.
- Touch targets at least 48 dp; screens must work with 200% text and TalkBack labels.

## Tests

- Inside `testWidgets` never do real async I/O outside `tester.runAsync`; override providers with fakes
  or an in-memory database.
- `pumpAndSettle` hangs on endless animations; pump a fixed duration instead.
- Go back with `tester.tap(find.byType(BackButton))`, not `tester.pageBack()`.
- Use `await tester.ensureVisible(finder)` before tapping items that may be off-screen.
- Assert throwing futures with `await expectLater(...)`.

## Crop guide content

- Data lives in `assets/guide/crops.json`, versioned with the app; crop ids are stable and shared by PL/EN.
- Every published value carries its unit, the context it applies to and a source with page or section.
- Use only freely accessible public sources (e.g. IOR-PIB methodologies, COBORU, gov.pl, FAO). Facts and
  numbers may be cited; descriptions are written in our own words, never copied. No image or text copied
  from sources with unclear licences.
- Never invent or estimate a value. If no source confirms a field, leave it out and note it in the plan.
- Industrial-production recommendations are not transferred to a home bed without a stated reason.

## Costs and legal

- Nothing paid: no paid APIs, services, fonts or assets. Bundled fonts and assets must have a licence that
  allows redistribution (OFL, Apache, CC0) with the licence file kept next to them.
- No accounts, hosting, analytics or network access in the app.
