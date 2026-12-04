# Crop guide editorial log

This log records where each published value in `assets/guide/crops.json` comes from. Quotes are short
verbatim excerpts (at most 25 words) kept only so that a reviewer can find and check the passage; they
are not shown in the app. Card text is written in our own words. Research date: 2026-12-04.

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

None of the PDFs carries a licence statement. The gov.pl footer gives CC BY-SA 4.0 for site text, but it
is unclear whether it covers attachments, so the guide and this log cite facts, numbers and page
references only and reuse no prose or figures (one MIO-P figure is © Bayer AG). Page numbers in the data are the printed page numbers.

## Carrot (`carrot`, verified)

All values are from `mip-carrot-2023`. The seeding densities come from commercial integrated production;
they are kept because a density per m² does not depend on the size of the bed, and the context says so.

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
| harvest | Growing period 307 days | `mip-wheat-2023` | p. 24, tab. 4 |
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
