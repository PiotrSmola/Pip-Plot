# Crop guide editorial log

This log records where each published value in `assets/guide/crops.json` comes from. Each entry gives
the source and page so that a reviewer can check the passage; no source text is copied here or into
the app. Card text is written in our own words. Research date: 2026-12-04.

> **Owner review required.** The carrot and winter wheat cards are marked `verified` in the data, but the
> owner must still read them against the source pages below before the release that ships them.

## Sources

| Id in data | Document | Pages |
|---|---|---|
| `mip-carrot-2023` | *Metodyka Integrowanej Produkcji Marchwi*, 5th ed., GIORiN / Instytut Ogrodnictwa – PIB, 2023 | printed page = PDF page |
| `mip-wheat-2023` | *Metodyka Integrowanej Produkcji pszenicy ozimej i jarej*, 4th ed., GIORiN / IOR-PIB, July 2023 | printed page = PDF page |
| `mio-wheat-2014` | *Metodyka integrowanej ochrony pszenicy ozimej i jarej dla producentów*, IOR-PIB Poznań (year from PDF metadata) | printed page = PDF page − 2 |
| `ior-mycotoxins-2013` | *Zapobieganie powstawaniu mikotoksyn – rośliny rolnicze*, IOR-PIB Poznań, 2013 | printed page = PDF page |
| `iung-podolska-2018` | G. Podolska, *Studia i Raporty IUNG-PIB* 57(11): 9–21, 2018 | printed pages 9–21 |
| `coboru-pdo-235` | *Wyniki porejestrowych doświadczeń odmianowych – Zboża ozime 2025*, no. 235, COBORU, 2026 | printed page = PDF page − 2 |
| `io-carrot-organic-2024` | *Poradnik sygnalizatora ochrony marchwi w uprawie ekologicznej*, Instytut Ogrodnictwa – PIB, Skierniewice 2024 (gov.pl attachment) | printed page = PDF page |
| `iung-wheat-organic-2016` | K. Jończyk, J. Kuś, B. Feledyn-Szewczyk, *Zboża w uprawie ekologicznej. Pszenica ozima*, IUNG-PIB, Puławy 2016 | printed page = PDF page |
| `ior-wheat-organic-2010` | *Ochrona pszenicy ozimej przed szkodnikami, chorobami i chwastami w gospodarstwach ekologicznych*, IOR-PIB, Poznań 2010 (6-page leaflet) | no printed numbers; "s." = PDF page |

The MIP, MIO, IOR, IUNG-2018 and COBORU PDFs carry no licence statement; `io-carrot-organic-2024` and
`iung-wheat-organic-2016` reserve all rights. The gov.pl footer gives CC BY-SA 4.0 for site text, but it
is unclear whether it covers attachments, so the guide and this log cite facts, numbers and page
references only, in our own words, and reuse no prose or figures (one MIO-P figure is © Bayer AG). Page
numbers in the data are the printed page numbers.

## Carrot (`carrot`, verified)

All values in the table below are from `mip-carrot-2023`. The seeding densities come from commercial
integrated production; they are kept because a density per m² does not depend on the size of the bed,
and the context says so.

| Topic | Fact (EN label) | Page |
|---|---|---|
| sowing | Sowing for harvest by end of July (end II – early IV) | p. 10, tab. 3 |
| sowing | Sowing for harvest from August (IV – mid VII) | p. 9–10, tab. 3 |
| sowing | Sowing for summer and autumn harvest (IV–V, June only with irrigation) | p. 10, tab. 3 |
| sowing | Sowing for long-term storage (V) | p. 10, tab. 3 |
| sowing | Germination temperature, from 5 °C | p. 6 |
| coverSowing | Covering early sowings, harvest 7–14 days earlier | p. 9 |
| coverSowing | Removing perforated film at 5–8 cm | p. 9 |
| coverSowing | Removing fleece, up to about 15–18 cm | p. 10 |
| coverSowing | Growing in a tunnel, harvest from April | p. 10 |
| sowingDepth | 1.5–2.5 cm | p. 10 |
| spacing | Minimum row spacing 20 cm | p. 10–11 |
| seedingRate | 200–250 seeds/m² (bunching, by end of July) | p. 10, tab. 3; p. 15 |
| seedingRate | 150–200 seeds/m² (bunching, from August) | p. 10, tab. 3 |
| seedingRate | 120–180 seeds/m² (fresh use and storage) | p. 10, tab. 3 |
| sun | Avoid shaded sites | p. 33, p. 37 |
| soil | Best soil | p. 6 |
| soil | Unsuitable soil | p. 6 |
| soil | pH 6–7 (mineral soil) | p. 12 |
| soil | pH 5.5–6 (peat soil) | p. 12 |
| soil | Not in the first year after manure | p. 7, p. 12 |
| soil | Rotation, no more often than every 4 years | p. 7 |
| water | Moderate water needs | p. 14 |
| water | Peak demand about 2 months before harvest | p. 14 |
| water | Sensitive at emergence | p. 14 |
| water | Does not tolerate long waterlogging; late moisture causes cracking | p. 6, p. 14 |
| harvest | Early bunching harvest VI–VII | p. 10, tab. 3 |
| harvest | Later bunching harvest VIII–X | p. 10, tab. 3 |
| harvest | Harvest for fresh use VIII–X | p. 10, tab. 3 |
| harvest | Harvest for storage, second half of September – mid October | p. 50 |
| harvest | Storage conditions 0–1 °C, 97–98% RH | p. 51 |

Context notes taken from the same pages: frost cover in a tunnel (p. 10), harvest before harder frosts and
late harvest shortening storage life (p. 50), no storage with apples, pears or tomatoes (p. 51), crops not
to precede carrot (p. 6, tab. 1; p. 7).

## Winter wheat (`winter_wheat`, verified)

⚠ Both methodologies describe commercial field production. Seeding rates per hectare are published only
with the context "field scale".

| Topic | Fact (EN label) | Source | Page |
|---|---|---|---|
| sowing | NE and E Poland, 15–25 September | `mip-wheat-2023` | p. 24, §5.2 |
| sowing | Central and SE Poland, 20–30 September | `mip-wheat-2023` | p. 24, §5.2 |
| sowing | NW and W Poland, 20 September – 5 October | `mip-wheat-2023` | p. 24, §5.2 |
| sowing | Lower Silesia, 25 September – 10 October | `mip-wheat-2023` | p. 24, §5.2 |
| sowing | Late sowing, end of October | `mip-wheat-2023` | p. 23–24, tab. 4–5 |
| sowing | At least 4–5 leaves before winter | `mio-wheat-2014` | p. 12, §5A |
| sowingDepth | 3–4 cm | `mip-wheat-2023` | p. 25 |
| spacing | 10–15 cm, at most 20 cm | `mio-wheat-2014` | p. 17 |
| seedingRate | 250–400 germinating grains/m² by variety | `mip-wheat-2023` | p. 27, tab. 8 |
| seedingRate | 3.5–4.5 million grains/ha (field scale) | `mip-wheat-2023` | p. 25 |
| seedingRate | 190–215 kg/ha (field scale) | `mip-wheat-2023` | p. 26, tab. 6 |
| seedingRate | 195–220 kg/ha (field scale) | `mip-wheat-2023` | p. 26, tab. 6 |
| seedingRate | 205–228 kg/ha (field scale) | `mip-wheat-2023` | p. 26, tab. 6 |
| water | Low water needs in autumn | `mio-wheat-2014` | p. 7 |
| water | Winter reserve 150–200 mm | `mio-wheat-2014` | p. 7 |
| water | Critical periods | `iung-podolska-2018` | p. 11 |
| water | 1–4 mm per day in critical stages | `iung-podolska-2018` | p. 11 |
| water | Most damaging drought, heading to milk ripeness | `iung-podolska-2018` | p. 11 |
| water | Seasonal water needs 270–300 mm | `iung-podolska-2018` | p. 10, tab. 1 |
| water | Seasonal rainfall needs 230–250 mm | `iung-podolska-2018` | p. 10, tab. 1 |
| water | June best moist and fairly cool | `mio-wheat-2014` | p. 7 |
| harvest | Full ripeness (BBCH 89) to dead ripeness (BBCH 92) | `mip-wheat-2023` | p. 85, p. 89–91 |
| harvest | COBORU trials 2024: 11 July – 12 August | `coboru-pdo-235` | p. 36, tab. 2 |
| harvest | COBORU trials 2025: 23 July – 23 August | `coboru-pdo-235` | p. 36, tab. 2 |
| grainMoistureHarvest | Earliest harvest, below 17% | `mip-wheat-2023` | p. 85 |
| grainMoistureHarvest | Best harvest moment, below 14% | `mip-wheat-2023` | p. 85 |
| grainMoistureHarvest | Drying needed above 14.5% | `mip-wheat-2023` | p. 85 |
| grainMoistureHarvest | Too dry, about 12% or less | `mip-wheat-2023` | p. 85 |
| grainMoistureHarvest | Typical 12–16% | `mio-wheat-2014` | p. 61 |
| grainMoistureHarvest | Typical maximum 20% | `ior-mycotoxins-2013` | p. 49, tab. 8 |
| grainMoistureHarvest | Rain, +1% within 2 hours | `mip-wheat-2023` | p. 86 |
| grainMoistureStorage | Up to 6 months, 14% | `ior-mycotoxins-2013` | p. 49, tab. 8 |
| grainMoistureStorage | Over 6 months, 13% | `ior-mycotoxins-2013` | p. 49, tab. 8 |
| grainMoistureStorage | Long storage without drying, 11–12% | `mio-wheat-2014` | p. 61 |
| grainMoistureStorage | 14% and 5 °C, up to 150 weeks | `ior-mycotoxins-2013` | p. 45 |
| grainMoistureStorage | Danger threshold above 16% | `mio-wheat-2014` | p. 61 |
| grainMoistureStorage | Seed grain below 15% | `mip-wheat-2023` | p. 25 |

### Sowing windows: 2014 vs 2023

The two IOR-PIB documents disagree. The card uses the **2023** MIP-P windows (p. 24, §5.2) because it is the
newer approved edition. The ≈2014 producer methodology (MIO-P p. 12, §5A) gave windows about 5–10 days
earlier and named different regions: 5–20 September in the north-east and uplands, 10–25 September in the
centre and south-east, 15 September – 1 October in the west and the Sandomierz Basin, 20 September –
5 October in the Silesian Lowland and coastal lowlands. The 2014 regional windows are not published in the
app.

## Care topics (format version 3)

Format version 3 adds the topics `daysToHarvest`, `fertiliserOrganic`, `fertiliserConventional`, `pest`
and `tip`, and a `unit` code on every fact (`descriptive` only for values without numbers). The two
organic sources (`io-carrot-organic-2024`, `iung-wheat-organic-2016`) reserve copyright; like the other
documents they are used for facts and numbers only, and every description below is our own wording. This
section lists topic, our English label and the page; no source text is reproduced.

Rules applied to these topics:

- Pests and diseases: names, symptoms, conditions and prevention only. Where a source recommends chemical
  control, the card says only that a product registered for the crop must be used as its label says (for
  organic carrot: a product registered for organic carrot). No product names or doses are published. The
  pests section shows a general note to the same effect.
- Latin names are given only where the cited document itself names the organism.
- Per-hectare fertiliser and lime rates are published with the context "field scale, per hectare" and
  are not converted to bed sizes. The one home-scale measure published as such (wireworm bait traps) is
  described by the source as suitable for small areas.
- The former winter wheat harvest fact "Growing period" (MIP-P p. 24, tab. 4) moved to `daysToHarvest`
  as three facts: 307, 299 and 287 days for optimal, delayed and late sowing. The table's sum of interphase
  durations for the optimal date (about 267–280 days) is lower than its stated total of 307 days; the
  card publishes the stated totals. To be checked by the owner.
- The tip "Onion before carrot" (IO poradnik p. 21–22) advises against beds after broccoli and
  cauliflower because of cavity spot, while MIP-M p. 6, tab. 1 lists brassicas among recommended
  preceding crops. The tip keeps the poradnik's disease context so the two do not read as a contradiction.

### Carrot (`carrot`)

| Topic | Fact (EN label) | Unit | Source | Page |
|---|---|---|---|---|
| fertiliserOrganic | Green manure instead of fresh manure | descriptive | `mip-carrot-2023` | s. 12 |
| fertiliserOrganic | Green manure catch crop after cereals | descriptive | `mip-carrot-2023` | s. 7 |
| fertiliserOrganic | Fertilisers allowed in organic production | descriptive | `io-carrot-organic-2024` | s. 4 |
| fertiliserConventional | Start with a soil test | descriptive | `mip-carrot-2023` | s. 11–12 |
| fertiliserConventional | Nitrogen by intended use | kg N/ha | `mip-carrot-2023` | s. 13 |
| fertiliserConventional | Timing of nitrogen | weeks | `mip-carrot-2023` | s. 12–13 |
| fertiliserConventional | Potassium | descriptive | `mip-carrot-2023` | s. 13 |
| fertiliserConventional | Spring fertiliser ahead of sowing | cm | `mip-carrot-2023` | s. 13 |
| fertiliserConventional | Magnesium | descriptive | `mip-carrot-2023` | s. 13 |
| fertiliserConventional | Soil pH, calcium and root quality | mg/dm³ | `mip-carrot-2023` | s. 12 |
| fertiliserConventional | Boron deficiency | hours | `mip-carrot-2023` | s. 13–14 |
| fertiliserConventional | Foliar feeding | weeks | `mip-carrot-2023` | s. 14 |
| fertiliserConventional | Calcium, potassium and grey mould | descriptive | `io-carrot-organic-2024` | s. 20 |
| pest | Carrot fly (*Chamaepsila rosae*, pest) | descriptive | `io-carrot-organic-2024` | s. 25–28 |
| pest | Willow–carrot aphid (*Cavariella aegopodii*, pest) | descriptive | `io-carrot-organic-2024` | s. 33–34 |
| pest | Poplar–carrot root aphid (*Pemphigus phenax*, pest) | descriptive | `io-carrot-organic-2024` | s. 28–30 |
| pest | Wireworms (*Elateridae*, pest) | descriptive | `io-carrot-organic-2024` | s. 39–41 |
| pest | Cutworms, mainly the turnip moth (*Agrotis segetum*, pest) | descriptive | `io-carrot-organic-2024` | s. 42–45 |
| pest | Northern root-knot nematode (pest) | descriptive | `io-carrot-organic-2024` | s. 22–25 |
| pest | Alternaria leaf blight and black rot (*Alternaria dauci, Alternaria radicina*, disease) | descriptive | `io-carrot-organic-2024` | s. 13–14 |
| pest | Powdery mildew (*Erysiphe heraclei*, disease) | descriptive | `io-carrot-organic-2024` | s. 14–15 |
| pest | Sclerotinia rot (*Sclerotinia sclerotiorum*, disease) | descriptive | `io-carrot-organic-2024` | s. 18–19 |
| pest | Grey mould (*Botrytis cinerea*, disease) | descriptive | `io-carrot-organic-2024` | s. 19–20 |
| tip | Lime a year ahead | descriptive | `mip-carrot-2023` | s. 12 |
| tip | Stale seedbed | days | `mip-carrot-2023` | s. 14 |
| tip | Remove wild carrot in autumn | descriptive | `io-carrot-organic-2024` | s. 35–36 |
| tip | Onion before carrot | descriptive | `io-carrot-organic-2024` | s. 21–22 |

### Winter wheat (`winter_wheat`)

| Topic | Fact (EN label) | Unit | Source | Page |
|---|---|---|---|---|
| daysToHarvest | Sown at the optimal date | days | `mip-wheat-2023` | s. 24, tab. 4 |
| daysToHarvest | Delayed sowing | days | `mip-wheat-2023` | s. 24, tab. 4 |
| daysToHarvest | Late sowing | days | `mip-wheat-2023` | s. 23–24, tab. 4 |
| fertiliserOrganic | Nitrogen from the preceding crop | descriptive | `iung-wheat-organic-2016` | s. 27–28, tab. 12 |
| fertiliserOrganic | Manure or compost for the preceding crop | t/ha | `iung-wheat-organic-2016` | s. 34 |
| fertiliserOrganic | Ploughed-in legume residues | kg N/ha | `iung-wheat-organic-2016` | s. 34 |
| fertiliserOrganic | After oats, manure or compost | t/ha | `iung-wheat-organic-2016` | s. 28, s. 34 |
| fertiliserOrganic | Liquid manure in spring | ratio | `iung-wheat-organic-2016` | s. 34 |
| fertiliserOrganic | Liming in organic growing | t CaO/ha | `iung-wheat-organic-2016` | s. 32 |
| fertiliserOrganic | Phosphorus and potassium in organic growing | % | `iung-wheat-organic-2016` | s. 33 |
| fertiliserConventional | Fertilising by nutrient balance | descriptive | `mip-wheat-2023` | s. 30 |
| fertiliserConventional | Soil pH and yield | % | `mip-wheat-2023` | s. 31–32 |
| fertiliserConventional | Phosphorus before sowing | descriptive | `mip-wheat-2023` | s. 33 |
| fertiliserConventional | Potassium and sulphur | descriptive | `mip-wheat-2023` | s. 33–34; s. 38, tab. 17 (zboża / cereals) |
| fertiliserConventional | Nitrogen in split doses | kg N/ha | `mip-wheat-2023` | s. 34–36 |
| fertiliserConventional | No excess nitrogen | descriptive | `mip-wheat-2023` | s. 49, s. 53 |
| pest | Septoria tritici blotch (*Mycosphaerella graminicola*, disease) | descriptive | `mip-wheat-2023` | s. 47, s. 50, s. 52, s. 54 |
| pest | Powdery mildew (*Blumeria graminis*, disease) | descriptive | `mip-wheat-2023` | s. 47, s. 51, s. 54 |
| pest | Brown rust (*Puccinia recondita*, disease) | descriptive | `mip-wheat-2023` | s. 47, s. 52, s. 54 |
| pest | Yellow rust (*Puccinia striiformis*, disease) | descriptive | `mip-wheat-2023` | s. 46, s. 52, s. 54 |
| pest | Fusarium head blight (*Fusarium spp.*, disease) | descriptive | `mip-wheat-2023` | s. 46, s. 49, s. 51, s. 53 |
| pest | Eyespot (*Oculimacula spp.*, disease) | descriptive | `mip-wheat-2023` | s. 47, s. 49, s. 51, s. 54 |
| pest | Common bunt (*Tilletia caries*, disease) | descriptive | `mip-wheat-2023` | s. 47, s. 50, s. 52 |
| pest | Cereal aphids (pest) | descriptive | `mip-wheat-2023` | s. 60, s. 64, s. 66–67 |
| pest | Cereal leaf beetles (pest) | descriptive | `ior-wheat-organic-2010` | s. 2, s. 5 |
| pest | Frit fly (pest) | descriptive | `ior-wheat-organic-2010` | s. 2 |
| pest | Slugs (pest) | descriptive | `mip-wheat-2023` | s. 60, s. 64 |
| tip | Check germination at home | days | `iung-wheat-organic-2016` | s. 36 |
| tip | A break from wheat | years | `mip-wheat-2023` | s. 53 |
| tip | Do not sow late | descriptive | `iung-wheat-organic-2016` | s. 36 |
| tip | Harrowing against weeds | leaves | `iung-wheat-organic-2016` | s. 39–41 |
| tip | Clean the grain right after harvest | descriptive | `iung-wheat-organic-2016` | s. 42 |
| tip | Variety mixtures | descriptive | `ior-wheat-organic-2010` | s. 6 |
| tip | Avoid shade and waterlogged spots | descriptive | `ior-wheat-organic-2010` | s. 5 |

## Draft cards

Radish, lettuce, bush bean, pea, beetroot, onion, outdoor cucumber, outdoor tomato, potato and spring wheat
are `draft` with no facts. The FAO-56 crop height and rooting depth values from the prototype were dropped:
they are irrigation-model inputs, not gardener advice. Notes that referred to FAO values were reworded.

## Not found / omitted

Not found in the sources (left out, to be recorded in `docs/PLAN.md`):

- Carrot: an explicit sun requirement (full sun or hours of sun); only "avoid shaded sites" was found.
- Carrot: in-row plant spacing or thinning distance; only seeds per m² were found.
- Carrot: regional sowing differences.
- Winter wheat: a recommended calendar harvest window; only the ripeness criterion and COBORU observed
  dates were found. The harvest facts therefore carry no months and no month bar.
- Winter wheat: MIP-P (2023) gives no row spacing; the 10–15 cm (max 20 cm) value comes only from MIO-P.
- The InHort carrot integrated protection methodology (inhort.pl) could not be opened; nothing is taken
  from it.

- Carrot: no free public source gives a sowing-to-harvest duration in days; only commercial seed
  catalogues and magazines do, so carrot has no `daysToHarvest` fact.
- Carrot: no public source gives organic fertiliser types or rates specific to carrot (the IO organic
  poradnik covers protection only); the organic section holds the general principles from MIP-M and the
  official lists of allowed fertilisers.
- Winter wheat pests: the sources give no Latin names for aphids, cereal leaf beetles, frit fly or slugs,
  so those facts carry none.

Found but deliberately omitted:

- Carrot row spacing of 30 or 45 cm (MIP-M p. 9): the less common layout of commercial flat-field growing
  next to tractor-width bed strips, and only for deep, well-structured soil; the card keeps the 20 cm
  minimum, whose reason (weeding by hand) applies to a home bed.

- Carrot late-summer and before-winter sowing terms for bunching carrot (MIP-M p. 9): the source calls
  them unreliable and rarely used; the reason given concerns commercial production.
- Carrot processing rows of Table 3 (large and medium roots for processing): industrial use.
- Carrot ridge and raised-bed geometry, tractor-bed row layouts (Table 2), 12–20 million seeds/ha and
  autumn ploughing depth (MIP-M p. 7–9): machine and field-scale values.
- Carrot seasonal irrigation doses 40–230 mm / m³ per ha (MIP-M p. 14–15): field irrigation figures.
- Carrot aphid note about poplar, willow and conifers (MIP-M p. 7) and the PODR-M carrot fly remark:
  covered by the "avoid shaded sites" fact.
- Winter wheat 12–13 cm rows and 3 cm depth (MIP-P p. 29): these belong to spring wheat.
- Winter wheat thousand-grain weight and seed-rate formula, Table 7 adjustments (MIP-P p. 25–26): field
  calculations.
- Winter wheat 2014 regional sowing windows (see above) and the general remark about the second and third ten-day periods of September.
- Winter wheat "full ripeness 15–20 days after wax ripeness": the page reference was ambiguous in the
  research notes; to be checked before adding.
- Winter wheat COBORU harvest moisture of standard varieties (13.2% in 2025, 12.9% in 2024) and observed
  sowing dates (average 7.10, 27.09–23.10): trial data that add little for the user.
- Winter wheat root mass in the top 0–20 cm (86%, MIP-P p. 8).
- Economic thresholds for pests and diseases (MIP-M, IO poradnik, MIP-P tab. 29): field monitoring
  criteria for commercial plantations, tied to chemical treatment decisions.
- Pesticide programmes, seed dressings, soil disinfection and named products (MIP-M p. 34–35, MIP-P
  p. 54–58, p. 65): no product names or doses for home use.
- Carrot fly egg-laying strip of 30 m and trap numbers per hectare (IO poradnik p. 27–28): they
  describe multi-hectare fields.
- Carrot foliar spray concentrations and copper sulphate or borax rates per hectare (MIP-M p. 13–14):
  field rates of single substances.
- Winter wheat Nmin algorithm, nutrient uptake per tonne and P/K correction tables (MIP-P p. 31–39):
  farm calculations.
- Winter wheat variety-trait list "early ripening" (IUNG p. 15): the stated reason appears garbled in the
  source, so it is not used.
- Winter wheat seed rate 450–600 grains/m² (IOR 2010 p. 6): differs from the newer MIP-P tab. 8 range
  already on the card.


## Field reference data for the remaining ten cards

FAO Irrigation and Drainage Paper 56 (Allen, Pereira, Raes and Smith, 1998) supplies the average
maximum plant height and the mid-season Kc coefficient in table 12, and the effective rooting depth
range in table 22. These are model parameters for reference field conditions. The guide keeps the
unverified Polish calendar, spacing, fertiliser and pest advice out of those cards.

Table rows are recorded on every fact. The field assumptions and figures were cross-checked against the
[pyfao56 transcription](https://github.com/kthorp/pyfao56/blob/1d242ee985be0edbc4946f06e7e94a487d4bc0c9/src/pyfao56/tools/tables.py).
