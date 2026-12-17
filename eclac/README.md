# ECLAC time-use descriptives

Descriptive statistics on gender and time use in Latin America and the Caribbean, from
ECLAC's CEPALSTAT database and Gender Equality Observatory. The questions and the rules for
reading the numbers are in [LENS.md](LENS.md). The rendered report is published with the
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
  data/clean/           timeuse_long.csv, indicators.csv, sources.csv, footnotes.csv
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

## Where every number comes from
- Each figure on the report is ECLAC's own published value from the API, never recomputed.
  Gaps, ratios and shares are simple arithmetic on those values, done in `R/plots.R`.
- `data/raw/<date>/manifest.csv` lists every file with its API URL, retrieval time (UTC),
  size and SHA-256 hash. `data/clean/raw_folder.txt` says which pull the tidy tables came from.
- In `data/clean/timeuse_long.csv`, `source_id` links each value to the survey listed in
  `sources.csv`, and `notes_ids` to ECLAC's footnotes in `footnotes.csv`.
- API documentation: https://statistics.cepal.org/portal/cepalstat/open-data.html?lang=en
