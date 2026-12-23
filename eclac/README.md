# ECLAC time-use descriptives

Descriptive statistics on gender and time use in Latin America and the Caribbean, from
ECLAC's CEPALSTAT database and Gender Equality Observatory. The questions and the rules for
reading the numbers are in [LENS.md](LENS.md). What each dataset holds, how it was processed and what was
aggregated over what, from the raw download to the page, is in [DATA_LINEAGE.md](DATA_LINEAGE.md). Exhibits in the style of the 11 December Growth Lab deck, on time use, participation, pay and
employment structure, are in [analysis/](analysis/) and on the page **https://gov1ndg.github.io/Gender-Time-Growth-Lab/eclac/analysis/**. The rendered report is published with the
atlas at **https://gov1ndg.github.io/Gender-Time-Growth-Lab/eclac/**.

## Layout
```
eclac/
  R/00_config.R         paths, API address, indicator list, helpers
  R/01_download.R       pull raw JSON from the CEPALSTAT API
  R/02_tidy.R           raw JSON -> tidy CSVs
  R/plots.R             shared table and chart functions (used by 03 and the report)
  R/03_descriptives.R   tables and figures
  run_all.R             runs 02, 03 and the report (add "download" to run 01 first)
  report/index.qmd      Quarto report
  site/index.html       rendered report (self-contained HTML)
  data/raw/<date>/      untouched API responses, manifest.csv, inventory.csv, download_log.txt
  data/clean/           timeuse_long.csv (the 28 time-use indicators, one row per value),
                        indicators.csv, indicators_all_downloaded.csv, sources.csv, footnotes.csv
  output/tables/        descriptive tables (CSV)
  output/figures/       figures (PNG)
```

## How to run
Requirements: R 4.2+ with `jsonlite dplyr tidyr purrr readr ggplot2 scales forcats knitr
rmarkdown`, and [Quarto](https://quarto.org) for the report. Run everything from the
repository root.

```sh
Rscript eclac/run_all.R download   # fresh pull, then tidy, describe, render
Rscript eclac/run_all.R            # reuse the newest pull in eclac/data/raw/
```

Or one step at a time:
```sh
Rscript eclac/R/01_download.R
Rscript eclac/R/02_tidy.R
Rscript eclac/R/03_descriptives.R
quarto render eclac/report/index.qmd --output-dir ../site
```

The download can also run on GitHub's servers: **Actions > ECLAC time-use download > Run
workflow**. It commits the new dated folder in `eclac/data/raw/`.

## What the download brings in
`01_download.R` searches CEPALSTAT's thematic tree for time-use words and also pulls the
ECLAC gender pages' related labour market and income indicators: 55 indicators in the
2026-12-17 pull. All of them stay untouched in `data/raw/<date>/`. `02_tidy.R` keeps the
28 whose names mark them as time use (`TIME_USE_KEEP` in `00_config.R`), drops cells ECLAC
publishes empty, collapses a handful of cells published twice with the same value, and
labels two household types that ECLAC's English labels leave as "Translation in
progress..." by their member id. It also:
- drops ECLAC's regional aggregate rows (no country code);
- stops with an error if a cell is published twice with different values;
- flags values ECLAC marks as resting on too few observations (`few_obs`, note 8059);
- adds `survey_id` and `survey`, which correct one known source tag (`SOURCE_FIX` in
  `00_config.R`: Guatemala 2022, tagged with Mexico's survey in 2503 and 3201 only);
- adds `coverage_notes`, the footnotes that change which activities or people a round
  counts. Trends in the report compare only rounds with the same survey and coverage notes.

## Where every number comes from
- Each figure on the report is ECLAC's own published value from the API, never recomputed.
  Gaps, ratios and shares are simple arithmetic on those values, done in `R/plots.R`.
- `data/raw/<date>/manifest.csv` lists every file with its API URL, retrieval time (UTC),
  size and SHA-256 hash. `data/clean/raw_folder.txt` says which pull the tidy tables came from.
- In `data/clean/timeuse_long.csv`, `source_id` links each value to the survey listed in
  `sources.csv`, and `notes_ids` to ECLAC's footnotes in `footnotes.csv`.
- `output/session_info.txt` records the R and package versions of the last run.
- `run_all.R` writes `site/inputs.md5`, hashes of the scripts and clean data behind the
  rendered page. The atlas build warns if they no longer match, which means the page is stale.
- API documentation: https://statistics.cepal.org/portal/cepalstat/open-data.html?lang=en
