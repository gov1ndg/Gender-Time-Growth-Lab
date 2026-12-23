# ECLAC time use: where every dataset comes from

A guide for someone who will not open the files. For each dataset it says what it holds,
whether and how it was processed, and what, if anything, was averaged or summed over what.
It follows the chain from ECLAC's own survey processing to the page on GitHub Pages.

The short version: **this pipeline aggregates nothing from people.** Every hour and every
percentage is a figure ECLAC computed from national survey microdata and published (for
indicators 3830 to 3832, figures from the UN SDG database that ECLAC republishes).
Our scripts reshape those figures, drop a few empty or duplicate cells, and then do simple
arithmetic within a country-year (women minus men, women over men). Only the summary tables
and page text look across countries, and there they count countries and give ranges; they
never average countries together.

```
Stage 0  National time-use surveys (microdata)          held by national statistics offices
            |  ECLAC computes weighted averages per country, year, sex and breakdown
            v
         CEPALSTAT API (published indicator values)     api-cepalstat.cepal.org
            |  01_download.R  (runs on GitHub Actions; saves responses byte for byte)
            v
Stage 1  eclac/data/raw/2026-12-17/                     55 indicators, untouched JSON
            |  02_tidy.R  (reshape, keep time-use indicators, drop empty/duplicate/regional cells)
            v
Stage 2  eclac/data/clean/                              13,683 values, one row each
            |  03_descriptives.R + plots.R  (within-country arithmetic, latest round, counts)
            v
Stage 3  eclac/output/tables/  eclac/output/figures/    summary tables and 8 charts
            |  Quarto (report/index.qmd, same functions as stage 3)
            v
Stage 4  eclac/site/index.html                          the page, committed to the repo
            |  .github/workflows/build.yml copies it into the site and deploys
            v
         https://gov1ndg.github.io/Gender-Time-Growth-Lab/eclac/
```

`Rscript eclac/run_all.R` runs stages 2 to 4. `Rscript eclac/run_all.R download` runs stage 1
first, but the CEPALSTAT servers refuse some cloud machines, so the download normally runs
from GitHub: **Actions > ECLAC time-use download > Run workflow**, which commits the new
dated raw folder.

---

## Stage 0: what ECLAC did before we touched anything

ECLAC (its Gender Equality Observatory and the CEPALSTAT team) takes each country's time-use
survey or time-use module, applies the survey weights, and publishes one average per country,
year, sex and breakdown (income quintile, children, labour status and so on). We never see
the microdata. Three things about ECLAC's averaging matter for every number downstream.

| Indicator family | ECLAC's formula | Who is in the denominator |
|---|---|---|
| Total working time, 2503 and its breakdowns 2506 to 2593, 2744 | Sum of hours of paid (or unpaid) work divided by the number of people | Ages 15+ who did **any** paid or unpaid work in the reference week |
| Unpaid working time, 2640 to 2647, 2685 | Sum of hours of unpaid work divided by the number of people | Ages 15+ who did **some unpaid** work |
| Unpaid working time by children, 2648 | As above | Ages **20 to 44** who did some unpaid work |
| Unpaid working time by own income or poverty, 2652, 2653, 2656 | As above | Ages **20 to 59** who did some unpaid work |
| SDG 5.4.1 share of the day, 3201, 3356 to 3358, 3830 to 3832 | Weekly hours of unpaid domestic and care work, divided by 7, divided by 24 | **Everyone** aged 15+ (or the survey's own age floor), whether or not they did any |

- Paid work means employment plus job search plus commuting. Unpaid work means domestic work,
  care of household members, and unpaid work for other households or the community. Both follow
  the 19th ICLS resolution and the CAUTAL 2015 activity list (ECLAC metadata for 2503 and 2640).
- Surveys differ in instrument, activity list, reference week and age floor. ECLAC records each
  difference as a footnote on the value (for example "Unpaid work excludes time spent on pet and
  plant care as it was not considered in the survey"). ECLAC states that the series are not
  comparable across countries and should not be used for regional averages.
- Two country-rounds sit on a different basis: Cuba 2016 covers ages 15 to 74 and averages over
  the whole population (notes 8662, 8666); Guatemala 2022 is tagged with Mexico's survey in 2503
  and 3201 only and has not yet been checked against INE Guatemala's ENEI 2022 report.

---

## Stage 1: raw download, `eclac/data/raw/2026-12-17/`

**Processed? No.** Every file here is exactly what the API returned, saved byte for byte by
`R/01_download.R`. Later steps read these files and never write to them. 115 files, 64 MB, all
committed to the repository.

| File | What it holds |
|---|---|
| `thematic_tree.json` | CEPALSTAT's full catalogue of areas and indicators (2,796 entries), used to find the time-use indicators. |
| `thematic_tree_flat.csv` | The same catalogue flattened to one row per entry: id, name, whether it is an indicator, and its path in the catalogue. Made by the download script; a lookup aid, not data. |
| `indicator_<id>_data.json` (55 files) | One per indicator. Holds every published value (as text, with its country code, source id, footnote ids and the coded breakdowns), the code lists that turn those codes into labels, the survey behind each source id, and the text of every footnote. |
| `indicator_<id>_metadata.json` (55 files) | ECLAC's definition, calculation method, unit and last-update date for the indicator. |
| `inventory.csv` | One row per indicator requested (56): name, number of records, breakdowns, and whether data and metadata downloaded. |
| `manifest.csv` | One row per file: the exact API address, the time retrieved (UTC), size and SHA-256 hash, so any file can be traced and checked. |
| `download_log.txt` | Run log, including retries and failures. |

**Which indicators were fetched.** Two fixed ones (2503, total working time; 3201, the SDG
measure) plus anything the catalogue search matched: every indicator under an area named "paid
and unpaid work" or "time use", and any indicator whose name contains time-use words. That gave
56 requests; 55 succeeded. The one failure, 2286, is the Gender Equality Observatory's own page
number for "Total work time", not a CEPALSTAT indicator id.

**What came in besides time use.** The search also picked up 27 labour market and income
indicators that sit on the same ECLAC gender pages. They are in the raw folder and listed in
`data/clean/indicators_all_downloaded.csv`, but nothing downstream uses them yet. They come from
household (labour force) surveys rather than time-use surveys, cover 2000 to 2025 and up to 18
countries, and fall into five groups:

- **Labour force participation**: by age and area (120), schooling (2320), poverty (2321),
  quintile (2322); population by activity status (2319).
- **Women outside paid work**: women dedicated exclusively to unpaid domestic and care work, by
  kinship (2317), quintile (2674), age (2676), number of children (2677); people aged 15 to 64
  outside the labour market for that reason (5531).
- **Employment structure**: by sector (122), occupational category (136), productivity (252,
  2679, 2748, 2758); women's hours in their main job by number of children (2323).
- **Income and pay**: average income by sex (2287), women-to-men income and wage ratios (149,
  2296), households with a woman as main earner (2318), contribution to household income (2747);
  unemployment by schooling (119).
- **Social protection**: pension and social security coverage (3136 to 3139).

---

## Stage 2: tidy tables, `eclac/data/clean/`

**Processed? Yes, reshaped and filtered. Aggregated? No.** `R/02_tidy.R` reads the 55 data files,
keeps the 28 time-use indicators, and writes one row per published value. No value is changed,
averaged or recomputed.

What happens, in order, to the 13,899 records in the 28 time-use indicators:

1. **Decode.** Each breakdown code is replaced by ECLAC's label (`dim_10463 = 10464` becomes
   `sex = Women`). Two household types that ECLAC's English labels both leave as "Translation in
   progress..." get their member id added so they stay distinct.
2. **Drop 198 empty cells** that ECLAC publishes with no value (in 2510, 2645, 2685, 2744).
3. **Drop 2 regional aggregate rows** (no country code; both in 3830, women's and men's figures
   for Latin America and the Caribbean). The pipeline is about countries.
4. **Collapse 16 duplicated cells** (in 2685 and 2744) that ECLAC publishes twice. The script
   checks the copies carry the same value and stops with an error if they ever do not.
5. **Flag 38 values** that ECLAC marks as resting on too few observations (note 8059). They are
   kept, with `few_obs = TRUE`; none is plotted.
6. **Add three helper columns**, described below. Values are untouched.

Result: 13,683 values.

| File | Rows | What it holds |
|---|---|---|
| `timeuse_long.csv` | 13,683 | The main dataset. One row per published value: indicator id, name and unit; country and ISO3 code; year; sex; the value; the breakdown it belongs to (one column per breakdown type, blank where the indicator has no such breakdown); ECLAC's source id and footnote ids; and the helper columns. Sex is kept as ECLAC labels it (Women/Men in most indicators, Female/Male in the SDG ones); the analysis step standardises it. |
| `indicators.csv` | 28 | One row per time-use indicator kept: ECLAC's definition and calculation method (HTML stripped), unit, breakdowns, countries, years, last update, and the counts from steps 2 to 5 above, so each drop is accounted for. |
| `indicators_all_downloaded.csv` | 55 | The same summary for every indicator in the raw pull, time use or not. |
| `sources.csv` | 531 | The survey behind each source id, per indicator (for example "Argentina: Module on unpaid work and time use in the Anual Urban Household Survey"). |
| `footnotes.csv` | 921 | The text of every footnote id, per indicator. |
| `raw_folder.txt` | 1 | Which raw pull these tables were built from. |
| `labour_long.csv` | 82,476 | Ten of the labour market indicators (120, 2287, 2296, 119, 252, 136, 2679, 2323, 2677, 5531), same treatment as above (decoded, empty and regional cells dropped, duplicates checked, few-observation values flagged). Used only by `eclac/analysis/`. No survey or coverage-note columns: these come from ECLAC's harmonised household surveys, not time-use surveys. |

The three helper columns in `timeuse_long.csv`:

- `survey_id` and `survey`: ECLAC's source id, with one correction. Guatemala 2022 is tagged with
  Mexico's survey in 2503 and 3201 only; every other Guatemala 2022 indicator cites Guatemala's
  ENEI, so `survey_id` says ENEI. Used only to decide which rounds come from the same survey.
- `coverage_notes`: the subset of a value's footnotes that change what it counts (activities left
  out, a single catch-all question, a narrower area or age range, a different denominator).
  Two rounds count as like for like only if they share the survey and the same coverage notes.
- `few_obs`: the flag from step 5.

The 28 time-use indicators, by family:

| Family | Indicators | Breakdown | Countries, years |
|---|---|---|---|
| Total working time, paid / unpaid / total | 2503 | none | 16, 2007 to 2024 |
| | 2506, 2507, 2509, 2510, 2591, 2592, 2593, 2744 | area, age, schooling, employment status, income quintile, household type, children, labour status | 11 to 15, 2007 to 2024 |
| Unpaid working time | 2640 | none | 16, 2007 to 2024 |
| | 2642 to 2648, 2685 | area, age, schooling, employment status, quintile, household type, children, labour status | 11 to 15, 2007 to 2024 |
| | 2652, 2653, 2656 | own income, poverty, poverty by children (ages 20 to 59) | 13, 2007 to 2022 |
| SDG 5.4.1, share of the day | 3201 | none | 18, 1998 to 2024 |
| | 3356, 3357, 3358 | area, age, domestic vs care | 12 to 16, 1998 to 2024 |
| | 3830, 3831, 3832 (UN SDG database versions) | age, location; domestic and care, care only, domestic only | 16 to 17, 2001 to 2025 |

---

## Stage 3: tables and figures, `eclac/output/`

**Processed? Yes. Aggregated? Only in the narrow senses stated per row.** `R/03_descriptives.R`
writes these, using the functions in `R/plots.R` that the page also uses.

| File | One row is | Built from | What was computed, over what |
|---|---|---|---|
| `tables/t0_coverage.csv` | an indicator | `timeuse_long.csv`, all 28 | Counts per indicator: countries, country-rounds, first and last year, number of values. |
| `tables/t1_twt_all_rounds.csv` | a country-year (35) | 2503 | Women's and men's total, paid and unpaid hours side by side. Within each country-year: unpaid, paid and total gap (women minus men), unpaid ratio (women over men), women's unpaid share of their own total, and a check that paid plus unpaid equals total (largest difference 0.1 h). |
| `tables/t2_twt_latest_round.csv` | a country (16) | t1 | The latest year per country. A selection, not an average. |
| `tables/t3_twt_rounds_and_change.csv` | a country with 2+ rounds (11) | t1 | Change in the unpaid gap three ways: first to last round; within the most recent survey; and like for like (same survey and same coverage notes). Differences between two rounds of one country. |
| `tables/t4_twt_summary.csv` | a statistic (11) | t1, t2 | The only cross-country figures: counts (countries where women do more unpaid work), the minimum and maximum unpaid gap and ratio, the count of countries whose totals are within 3 hours, and a within-country correlation of women's paid and unpaid hours (each round minus its own country's mean; 30 rounds in 11 countries). No cross-country average or median. |
| `tables/t_indicator_<id>_by_sex_latest.csv` (27 files) | a country by breakdown | each indicator other than 2503 | Latest year per country **for that indicator**, women and men side by side, gap and ratio, and `few_obs`. The latest year can differ from 2503's (for example Costa Rica 2011 in 2648). |
| `session_info.txt` | | | R and package versions of the last run. |

The eight figures, each drawn from the tables or indicators above:

| Figure | Indicator | Shows |
|---|---|---|
| `f1_unpaid_gap_latest.png` | 2503 | Women's and men's unpaid hours, latest round per country |
| `f2_total_work_paid_unpaid.png` | 2503 | Paid and unpaid hours stacked into total working time, latest round |
| `f3_women_paid_vs_unpaid.png` | 2503 | Women's paid against unpaid hours, every round, joined within country |
| `f4_unpaid_gap_over_time.png` | 2503 | Unpaid gap over time; lines join like-for-like rounds only |
| `f5_unpaid_by_income_quintile.png` | 2646 | Unpaid hours by household income quintile, latest round |
| `f6_unpaid_by_children.png` | 2648 | Unpaid hours by children in the household, ages 20 to 44, latest round |
| `f7_unpaid_by_labour_status.png` | 2685 | Unpaid hours of women homemakers, employed women and employed men |
| `f8_sdg_541_share_of_day.png` | 3201 | Share of the day on unpaid domestic and care work, latest round |

---

## Stage 4: the page and what is on GitHub

| What | Where | Processed? |
|---|---|---|
| Report source | `eclac/report/index.qmd` | Text plus R chunks that call the stage 3 functions on `timeuse_long.csv`, so every number in the prose is computed at render time, not typed. |
| Rendered page | `eclac/site/index.html` | One self-contained HTML file (charts embedded). Rendered locally by `run_all.R` and committed. |
| Staleness check | `eclac/site/inputs.md5` | Hashes of the scripts, report source and clean data at render time. The site build warns if they no longer match, meaning the page is older than its inputs. |
| Live page | https://gov1ndg.github.io/Gender-Time-Growth-Lab/eclac/ | `.github/workflows/build.yml` copies the committed HTML into the atlas site on every push to main and deploys it. The build never re-renders the page. |

Everything in stages 1 to 4 is committed to the repository: raw JSON, clean CSVs, output tables
and figures, the rendered page and the scripts. Anyone can rebuild stages 2 to 4 from the
committed raw folder with `Rscript eclac/run_all.R`.

---

## The analysis folder, `eclac/analysis/`

A second page, https://gov1ndg.github.io/Gender-Time-Growth-Lab/eclac/analysis/, built the same way:
`R/prep.R` reads `timeuse_long.csv` and `labour_long.csv` and writes one small table per exhibit to
`analysis/data/`; one script per chart writes `analysis/plots/`; `report/index.qmd` renders
`analysis/site/index.html`, which the site build copies. Reading rules for its two tests are in
`analysis/PREREG.md`, written before the results, and every choice is in `analysis/NOTES.md`.
Aggregation there follows the same rule: differences within a country (between two rounds, two years,
two quintiles, or women and men) and counts of countries, never averages across countries.

---

## Summary: where anything is aggregated

| Step | Aggregation |
|---|---|
| Stage 0, ECLAC | Survey microdata to weighted averages per country, year, sex and breakdown. The only aggregation over people. Denominators differ by indicator (table above). |
| Stage 1, download | None. |
| Stage 2, tidy | None. Empty, duplicate and regional cells removed; labels decoded; helper columns added. |
| Stage 3, within a country-year | Differences and ratios between women and men (gap, ratio); paid plus unpaid check. |
| Stage 3, within a country over time | Difference between two rounds (t3); deviation from the country's own mean (correlation in t4). |
| Stage 3, across countries | Counts, minimum and maximum only (t0, t4, page text). No averages or medians, following ECLAC's advice. |
