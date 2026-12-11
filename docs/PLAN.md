# Pip & Plot — plan

**Garden planner and growing journal** · PL: „Plan ogrodu i dziennik upraw”

Stand at a bed, tap it on the plan and see what grows there, when it was last watered and what grew in the
same spot a year ago. The same mechanism works for a small wheat field.

v1: Android APK, Flutter, Polish and English, fully offline from the first launch, all crop cards bundled,
user data exportable to a file. No accounts, hosting, commercial maps or paid APIs. The overview opens first on launch. The name "Pip & Plot"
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
- Rules for sources and wording: see `CONTRIBUTING.md` → "Crop guide content".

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
| plots | A garden or field with its own grid: columns, rows and cell size in cm. |
| seasons | `(plot, harvest year)`, unique. |
| places | Stable identity of a bed across seasons; can be retired. |
| bed layouts | Per season: place, name, x, y, w, h. |
| plantings | Place layout in a season, guide crop id or custom name, variety, start day, end day. |
| jobs + job targets | One job (kind, day, note) linked to one or more places. |
| harvests | Planting, day, amount, unit (`g`, `kg`, `pcs`), optional grain moisture, note. |
| preferences | Selected season, language override, palette, brightness (light, dark, system). |

## Milestones

| Stage | Done when |
|---|---|
| 0. Setup | Flutter 3.50.1, `material_ui`, CI and release workflows, project rules. |
| 1. Typed data layer | Same behaviour as the prototype on typed drift tables with streams; the prototype tests pass unchanged in meaning; retiring a place with history works. |
| 2. Two cards, one bed | Carrot and winter wheat cards in both languages with verified sources; on a fresh install in airplane mode: read a card, create a place from the list, record a sowing, find it after restart. |
| 3. Plan under the finger | On a physical phone (owner): adjacent beds, move one, zoom, hit the right place; same entry reachable from the list at large text size. |
| 4. Full season | Shared watering, partial harvest, finish crop and next sowing; history test with two crops in one year and winter wheat sown the previous autumn. |
| 5. Guide and recovery | All 12 cards in both languages with checked sources and units; export moves two seasons to a clean install; a damaged file is rejected without data loss. |
| 6. Portfolio release | Analysis, totals/history/import tests and the offline scenario on the release APK pass; screenshot tests (PL/EN, dark, 200% text, landscape, tablet, foldable); README and video. |

Release test: after winter, open the app on a new phone, restore the backup and answer what grew by the
fence, when it was sown and how much was harvested.

## Progress

### Prototype (PR #1)

- [x] Four tabs, plot and season selection, PL/EN UI with language override
- [x] Grid plan with edit mode (create, move, resize), overlap check, list view
- [x] Sowing, jobs for several places, partial harvests, finish crop, succession on one bed
- [x] Next season copies the layout; season = harvest year
- [x] Mass/count totals; grain moisture only for wheat
- [x] JSON export/import through the Android document picker with validation and rollback
- [x] 9 tests (data, editor gestures, first sowing from the guide, backup round trip)
- Prototype cards started with FAO field figures and generic notes. See the later atlas stages for
  the source review and growing guidance.

### Stage 0 — setup

- [x] Flutter 3.50.1 + `material_ui`, analysis clean with infos
- [x] Flutter app `.gitignore`; release build falls back to the debug key
- [x] CI (`ci.yml`: format, codegen, analyze, tests on every PR), APK build (`apk.yml`: main, manual and
      Android-build PRs, Gradle cached; keeps private-repo Actions minutes low) and tagged release (`release.yml`)
- [x] Contribution guidelines and project plan

### Stage 1 — typed data layer

- [x] Drift tables with codegen replacing raw SQL and `Map<String, dynamic>`
- [x] Riverpod `StreamProvider` fed by drift table updates instead of manual invalidation; the snapshot
      is still reloaded whole after each write, which is fine for a personal garden (hundreds of rows)
- [x] A bed with history cannot be removed; a place is retired by removing its copy in the next season
- [x] UI split into `app/`, `ui/plan`, `ui/journal`, `ui/harvests`, `ui/forms`, `ui/common`; file headers
- [x] Backup format version 1 unchanged (same table and column names); prototype tests ported with the
      same meaning plus history, stream and enum checks

### Stage 2 — first two guide cards

- [x] New card format: value, context, source (title, page/section, URL); see `docs/guide-sources.md`
- [x] Structured `unit` field on every fact, validated by the parser
- [x] Carrot card from IOR-PIB / other public sources, PL and EN
- [x] Winter wheat card (sowing, water needs by growth stage, grain moisture at harvest vs. storage)
- [x] 12-month bar with text equivalent; Source Serif titles
- [x] Replace the prototype guide with the first verified cards and profiles for the ten other crops.
- [ ] Owner reads both verified cards against the cited pages
- [ ] Offline scenario on a fresh install in airplane mode (owner, phone)
- Not found in free sources, left out of the cards: an explicit full-sun or hours-of-sun requirement,
  in-row spacing and regional sowing dates for carrot; a winter wheat harvest month window. Wheat row
  spacing has only a 2014 source.

### Themes and look (owner request, 2026-12-04)

- [x] Brightness: light, dark, follow system (default); the original garden colours and fonts carry through both modes
- [x] Use full-width header and dock surfaces with directional shadows. Preserve system insets and
      text scaling on phones, landscape screens and hinged devices.
- [x] Use seasonal scenes as full-page backgrounds behind the garden screens.
- [x] Optional seasonal palettes on first launch and in settings: spring (flowers), summer
      (green meadow with cows, sheep and pigs in the background), autumn (golden grain)
- [x] Show both eyes on the cows, sheep and pigs in the summer pasture.
- [x] Layer finer sky, foliage and field textures into all three seasonal illustrations, including
      the central crops visible on a portrait phone.
- [x] Detailed vector illustrations per palette drawn in code (`CustomPainter`), no third-party art
- [x] `preferences` gains palette and brightness; together with plot sizes this is schema 1 → 2 and
      backup format 2, which still imports format 1

### Plots of any size (owner request, 2026-12-04)

- [x] The plot stores columns, rows and cell size, replacing the fixed 12×12 grid
- [x] Plot creator asks for width and length in metres and a grid cell size (presets 10 cm – 10 m,
      suggestion keeps ≤ 30 cells per side when possible)
- [x] Renaming and resizing a plot checks the beds of every season; changing the cell rescales beds when
      cells divide evenly, otherwise it is refused
- [x] Map, bed form and place sheet show bed sizes in metres; large fields stay usable with zoom
- [ ] Phone check (owner): two-finger pan and zoom, edge auto-scroll while drawing, map captures the page
      scroll in edit mode; on a bed larger than its label area a one-finger drag pans, and the bed moves
      only from its label area or after a long press
- Touch-target exception: edit mode keeps grid cells at 28 dp, not 48 dp. Cells are drawn by dragging,
  not tapped, and 48 dp cells would show only about seven cells across a phone, too few to lay out rows.
  Taps hit the nearest bed within 24 dp and every resize handle has a 48 dp hit zone that extends past
  the bed corner. Off-screen beds keep their TalkBack buttons and the map offers scroll actions.
- [x] On large fields in edit mode zoom and "Add a place" sit above the map, before the drawing area
- [x] Numeric bed sizes in metres, with a snapped size preview and overlap validation
- [x] Existing plots migrate as 12×12 cells of 0.5 m

### Overview screen (owner request, 2026-12-04)

- [x] Start view summarising the selected season: what may be ready to harvest, time since sowing,
      recent work and sourced care notes for crops being grown. The date refreshes at midnight and
      when the app resumes. Sowing from the overview uses the harvest year for winter wheat.
- [x] Crop tips, recommended fertiliser types for organic growing and for growing focused on disease
      and pest resistance, and the main pests of each crop; all sourced like the other guide facts
      (carrot and winter wheat; guide format 3)
- [ ] Owner checks the new care facts against their pages; decide on the onion-before-carrot tip that
      warns against brassicas while MIP-M tab. 1 lists them as good preceding crops
- [ ] Pest Latin names are italic, "spp."/"sp." not; the wireworm entry is the family Elateridae, which
      zoological convention writes in roman: decide whether family names stay italic
- [ ] MIP-P tab. 4 states 307 days to harvest but its phase durations add up to about 267–280 days; the
      card publishes the stated totals
- [x] Add basic cultivation and pest or disease identification for the ten remaining annual profiles.
- [x] Useful tools for each kind of work: the job form has an expandable "Useful tools" section with
      common hand tools for a home garden and, where relevant, a small field, each with a one-line use
      in PL and EN (`lib/ui/common/job_tools.dart`); general know-how, so no numbers, brands or sources
- [ ] Tool lists for the planned kinds plough, lime, mow and protect are ready in the catalogue
      under string ids; show them once the schema change adds those work kinds
- [x] Bottom navigation: the selected item's highlight covers icon and label with proper padding
- [x] Use a stronger colour for the active dock destination.
- [x] When destinations do not fit (narrow screen, large text), the dock shows a "More" item that slides
      out a side panel with the rest

### Fruit, flowers and meadows (owner request, 2026-12-04)

- [x] Guide format 4: groups for fruit trees, soft fruit (strawberry included), flowers and flower
      meadows; topics planting, pruning, flowering, mowing, protection (timing only) and plant height;
      format-3 crop objects stay valid, only the version line changes
- [x] Verified cards with sources and pages: apple, sour cherry, plum, pear, sweet cherry, blackcurrant,
      redcurrant, raspberry, highbush blueberry, gooseberry, strawberry, flower meadow, corn poppy,
      cornflower, cosmos, rose, tulip and dahlia (see `docs/guide-sources.md`)
- [x] Individual crop icons and scenes for orchards, soft fruit, flower beds and meadows
- [x] Check public access, citations and reuse terms for the new atlas sources
- [x] Add planting and care facts for rose, tulip and dahlia from the freely accessible RHS guides
- [x] Record the Kapler article's CC BY 4.0 licence from its DOI record. The app extracts site,
      sowing and mowing facts in original wording.
- The ZPE lesson is freely accessible. It has no stated year or overall licence. The app cites
  factual material by lesson section.
- [ ] Better harvest-window sources: pear (none), strawberry (only from a disease inspection note),
      sweet cherry end of harvest, blackcurrant, redcurrant and gooseberry (none), raspberry autumn crop
      end month
- [ ] Missing for flowers: sowing depth and spacing for poppy, cornflower and cosmos; for blueberry: a
      disease protection calendar; for fruit trees: planting months (sources give only seasons)

### Visual identification (owner request, 2026-12-04)

- [x] Detailed icon for every guide crop (30) and every job kind, used on the map, in lists, journal,
      harvests and guide cards, so crops are recognised by picture, not only by text
- [x] Extend the guide icon strip to the full card height and widen it by 20%. Keep the scene visible
      at the right edge, with a fade behind the text.
- [x] Enlarge the atlas card illustrations by 20%.
- [x] Work and crop choices use the same illustrations as the garden records. The offline SVG
      artwork in `assets/icons/` is CC0 and custom crops get a generic plant icon.

### UI fixes from the screenshot review

- [ ] Every screen follows the system font size up to 200% without clipping (owner request)
- [ ] Whole UI reviewed against Material 3 and accessibility guidelines: hierarchy, spacing, contrast,
      touch targets, states, TalkBack (owner request)

- [x] Map labels only show when the zoom leaves enough height at the current text size; full names remain available in the list and TalkBack
- [ ] Long map labels can still be abbreviated in narrow beds until zoomed
- [x] Guide at 200% on 360 dp: crop names stay readable beside the icon strip and search instructions wrap
- [x] Season chip "▾" glyph missing in DM Sans; use an icon
- [x] Landscape: the rail replaces the dock on short, wide screens
- [x] Tablet: the plan uses a wider column on large displays
- [x] Foldable book posture: the main layout stays within one pane and avoids the hinge
- [x] Place sheet: space between "Record harvest" and "Add work"
- [x] Separate icons for custom work and feeding
- [ ] Adjacent places can share a colour
- [ ] Review journal cards and page titles at 200% text
- [x] Dock labels stay whole and journal filter values can wrap at 200% text

### Later stages

- [x] Screenshot tests (`SCREENSHOTS=1`) for PL/EN, dark theme, 200% text, landscape, tablet, foldable
      and the seasonal welcome screen
- [ ] Physical phone check of the editor (owner)
- [x] English README with features, a screenshot gallery (PL/EN, each palette, light/dark), Android
      beta installation, build and test commands, data and privacy, sources and licences
- First pre-release tag `v0.1.0-beta.1` uses a temporary Android debug key.
- [ ] Configure a stable signing key for future updates (owner)

### Planning and season review (0.2 beta)

- [x] Plan bed work with optional offline reminders and record a completed task in the journal once.
- [x] Attach camera and gallery photos to journal entries and carry them in versioned backups.
- [x] Compare planting starts, first harvest and yield by crop and variety across two seasons.
- [x] Use four primary dock destinations and More. Move additional destinations into the right-hand
      drawer on narrow screens and at large text sizes.
- [x] Keep ornamental flowers and shrubs in a list-based collection with atlas access, work,
      upcoming tasks and journal photos.
- [x] Add sourced ornamental-shrub cards for hydrangea and forsythia and make pruning a work type.
- [x] Prepare the Android 0.2.0-beta.1 tagged release.
- [ ] Phone check for 0.2 beta. Take a photo and import one from the gallery, restore a photo
      backup, then verify a local reminder with the screen locked.

### Polish growing guidance for the remaining ten cards

- [x] Verify public access and cite reusable facts from public sources.
- [x] Add sourced Polish and English sowing or planting, cultivation and harvest guidance for the
      remaining nine vegetables and spring wheat. Keep FAO figures scoped to field conditions.
- [x] Update the atlas documentation and prepare the 0.2.0-beta.2 Android release.
- [x] Link directly to the latest beta APK at the top of the README. Update the link for every tag.
- Open source gaps remain for a Polish month-by-month salad radish calendar and a general spring
  wheat harvest window. Keep radish season and maturity guidance and use grain maturity for wheat.
  See the editorial log for other values left out and the sources behind each card.

### Calendar, crop rotation and plant observations

- [x] Show the selected season's tasks in a weekly calendar, with recurring series and a way to skip
      one occurrence or stop future ones. Let atlas readers turn growing guidance into dated tasks.
- [x] Show each bed's past plantings by harvest year and botanical family from the plan.
- [x] Record and compare dated observations with notes and photos across seasons for a stable place.
- [x] Carry recurring tasks, observations and photos in backups. Keep imports from formats 1–3.
- [x] Set the Android beta to 0.3.0-beta.1 and update the README and gallery.
- [ ] Check recurring notifications and observation photo capture on a physical Android device.

### Daily garden work, rotation preview and seed inventory (0.4 beta)

- [x] Show the most recent matching crop family for the selected bed before sowing or planting.
- [x] Show today's and overdue tasks in the season overview and complete them from there.
- [x] Keep a garden-wide seed inventory with an atlas or custom crop, variety, purchase year,
      stock status and notes. Show matching seed lots while sowing and restore them from backups.
      Keep imports from formats 1–4.
- [x] Add a seven-day strip with task counts to jump to a day in the calendar.
- [x] Set the Android beta to 0.4.0-beta.1 and update the README and gallery.

### Illustrated garden (0.4.1 beta)

- [x] Refine the three seasonal page illustrations, their textures and the contrast of the content.
- [x] Review the layout of all destinations, the dock, drawer and sheets in both languages and themes.
- [x] Match the grid, furrows and labels on the garden plan to the dark theme.
- [x] Add crop-specific detail to the garden scenes on guide cards. Check labels, icon strips
      and the visible illustration at phone size in both light and dark modes.
- [x] Capture the proposal for review on a separate branch, including [comparisons with 0.4 beta](preview/README.md).
      The first launch previews spring before selection. The garden overview groups three counts,
      the active season stays visible in the header when space allows, and paired controls stack
      at large text sizes.
- [x] Prepare the approved layout for 0.4.1-beta.1 (Android build 12), including the APK link,
      updated screenshots, release notes and backup instructions. Track publication and
      checksum verification in [#54](https://github.com/PiotrSmola/Pip-Plot/issues/54).

### Open questions

- Resolved 2026-12-04: a plot chooses its own size (see "Plots of any size").
