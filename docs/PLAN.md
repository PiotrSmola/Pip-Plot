# Pip & Plot — plan

**Garden planner and growing journal** · PL: „Plan ogrodu i dziennik upraw”

Stand at a bed, tap it on the plan and see what grows there, when it was last watered and what grew in the
same spot a year ago. The same mechanism works for a small wheat field.

v1: Android APK, Flutter, Polish and English, fully offline from the first launch, all crop cards bundled,
user data exportable to a file. No accounts, hosting, commercial maps or paid APIs. The name "Pip & Plot"
is a working name; trademark availability is unchecked.

## Scope of v1

### Tabs

| Tab | Must do |
|---|---|
| Plan | Create a plot, add beds, name them, assign a crop. Switch between plan and list. Tapping a place shows crop, variety, sowing date, recent work and quick actions "Add work" and "Record harvest". |
| Journal | Record sowing, planting, watering, weeding, feeding or a custom job. Date defaults to today. One job can target several places. Filter by place and kind; edit and delete. |
| Harvests | Pick a planting, enter amount and unit. Multiple harvests per planting. Season view sums by crop, variety and unit. Optional grain moisture for cereals. |
| Crop guide | Search by PL or EN name, switch vegetables and field crops, read cards offline. "Add to place" opens plot and bed choice with the crop preselected. |

Last selected plot and season are remembered. Settings open from the top bar.

### Plan editor

- Edit mode only: drag on an empty grid to create a rectangle; move and resize the selected place with
  handles. View mode never moves anything.
- Schematic grid, no GPS or area. Rectangles never overlap. One crop per place at a time.
- The full journal works from the list view too.

### History

- A partial harvest keeps the planting active; "Finish crop" frees the place.
- A season is identified by its **harvest year** (winter wheat sown in autumn 2026 belongs to season 2027).
- A new season copies names and layout; plantings and jobs stay in their own season.
- "Previous season" shows the old layout. A place card lists all its plantings chronologically.
- A place with history can be retired from the next plan without deleting old harvests.
- Crops missing from the guide can be recorded under a custom name.

### Crop guide (12 cards)

Carrot, radish, lettuce, bush bean, pea, beetroot, onion, field cucumber, field tomato, potato, spring
wheat, winter wheat. First two cards to verify: **carrot** and **winter wheat**.

- Vegetable card: sowing under cover / direct sowing / transplanting (as relevant), spacing, typical
  height or habit, sun, water needs, approximate harvest window, 12-month bar with a text equivalent.
- Cereal card: sowing, water needs in key growth stages, grain moisture (harvest measurement vs. storage
  recommendation kept apart).
- Each value: value or description, unit, context, source with page or section. Polish conditions, with
  region where the source distinguishes it. Values without a source are omitted.
- Rules for sources and wording: see `CLAUDE.md` → "Crop guide content".

### Languages and look

- Full UI and guide in PL and EN. Default: phone language, English for other languages. User-entered
  names and notes are never translated.
- Ivory `#FAF8EF` background, dark green `#20382D` text, `#315C40` primary buttons, muted ochre and
  terracotta for crops on the plan; every place also has a text label.
- DM Sans for UI, Source Serif for guide titles; both bundled under OFL.
- Large text, TalkBack, touch targets ≥ 48 dp.

### Out of scope for v1

Live weather, disease diagnosis from photos, GPS boundaries, automatic crop-rotation advice, accounts,
sync, iOS.

## Stack and data

| Area | Decision |
|---|---|
| App | Flutter 3.50.1 + Dart, `material_ui` with a custom theme, Riverpod. |
| Plan | `InteractiveViewer` for pan/zoom, `CustomPainter` for the grid and places, separate edit mode. |
| User data | Drift + SQLite with typed tables and code generation; reactive streams into Riverpod. |
| Guide and i18n | Versioned JSON asset with stable crop ids; `flutter_localizations`, `gen_l10n`, `intl`. |
| Backup | Versioned JSON export via the Android document picker (`ACTION_CREATE_DOCUMENT` / `ACTION_OPEN_DOCUMENT`). Import validates version and references, shows counts, replaces data in one transaction. |
| Distribution | Signed APK on GitHub Releases (tag `v*`, pushed by the owner), English README, PL/EN screenshots, short phone video. |

### Data model

| Table | Purpose |
|---|---|
| plots | A garden or field with its own grid. |
| seasons | `(plot, harvest year)`, unique. |
| places | Stable identity of a bed across seasons; can be retired. |
| bed layouts | Per season: place, name, x, y, w, h. |
| plantings | Place layout in a season, guide crop id or custom name, variety, start day, end day. |
| jobs + job targets | One job (kind, day, note) linked to one or more places. |
| harvests | Planting, day, amount, unit (`g`, `kg`, `pcs`), optional grain moisture, note. |
| preferences | Selected season, language override. |

## Milestones

| Stage | Done when |
|---|---|
| 0. Setup | Flutter 3.50.1, `material_ui`, CI and release workflows, project rules and reviewer agent. |
| 1. Typed data layer | Same behaviour as the prototype on typed drift tables with streams; the prototype tests pass unchanged in meaning; retiring a place with history works. |
| 2. Two cards, one bed | Carrot and winter wheat cards in both languages with verified sources; on a fresh install in airplane mode: read a card, create a place from the list, record a sowing, find it after restart. |
| 3. Plan under the finger | On a physical phone (owner): adjacent beds, move one, zoom, hit the right place; same entry reachable from the list at large text size. |
| 4. Full season | Shared watering, partial harvest, finish crop and next sowing; history test with two crops in one year and winter wheat sown the previous autumn. |
| 5. Guide and recovery | All 12 cards in both languages with checked sources and units; export moves two seasons to a clean install; a damaged file is rejected without data loss. |
| 6. Portfolio release | Analysis, totals/history/import tests and the offline scenario on the release APK pass; screenshot tests (PL/EN, dark, 200% text, landscape, tablet, foldable); README and video. |

Release test: after winter, open the app on a new phone, restore the backup and answer what grew by the
fence, when it was sown and how much was harvested.

## Progress

### Prototype (PR #1, imported from an earlier assistant)

- [x] Four tabs, plot and season selection, PL/EN UI with language override
- [x] Grid plan with edit mode (create, move, resize), overlap check, list view
- [x] Sowing, jobs for several places, partial harvests, finish crop, succession on one bed
- [x] Next season copies the layout; season = harvest year
- [x] Mass/count totals; grain moisture only for wheat
- [x] JSON export/import through the Android document picker with validation and rollback
- [x] 9 tests (data, editor gestures, first sowing from the guide, backup round trip)
- [ ] Guide cards hold only FAO-56 crop height and rooting depth plus generic notes — not the planned content

### Stage 0 — setup

- [x] Flutter 3.50.1 + `material_ui`, analysis clean with infos
- [x] Flutter app `.gitignore`; release build falls back to the debug key
- [x] CI (`ci.yml`) and tagged release (`release.yml`) workflows
- [x] `CLAUDE.md`, this plan, `rules-reviewer` agent

### Stage 1 — typed data layer

- [x] Drift tables with codegen replacing raw SQL and `Map<String, dynamic>`
- [x] Riverpod `StreamProvider` fed by drift table updates instead of manual invalidation; the snapshot
      is still reloaded whole after each write, which is fine for a personal garden (hundreds of rows)
- [x] A bed with history cannot be removed; a place is retired by removing its copy in the next season
- [x] UI split into `app/`, `ui/plan`, `ui/journal`, `ui/harvests`, `ui/forms`, `ui/common`; file headers
- [x] Backup format version 1 unchanged (same table and column names); prototype tests ported with the
      same meaning plus history, stream and enum checks

### Stage 2 — first two guide cards

- [ ] New card format: value, unit, context, source (title, page/section, URL)
- [ ] Carrot card from IOR-PIB / other public sources, PL and EN
- [ ] Winter wheat card (sowing, water needs by growth stage, grain moisture at harvest vs. storage)
- [ ] 12-month bar with text equivalent; Source Serif titles

### Later stages

- [ ] Screenshot tests (`SCREENSHOTS=1`) for PL/EN, dark theme, 200% text, landscape, tablet, foldable
- [ ] Remaining 10 cards
- [ ] Physical phone check of the editor (owner)
- [ ] README with screenshots, release signing secrets, first `v0.1.0` tag (owner)

### Open questions

- Grid is fixed at 12×12 cells; enough for a small field, or should a plot choose its grid size?
