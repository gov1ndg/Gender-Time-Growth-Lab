# 00_config.R: shared settings and helpers for the ECLAC time-use pipeline.
# Sourced by every other script. Run all scripts from the repository root, e.g.
#   Rscript eclac/R/01_download.R

suppressPackageStartupMessages({
  library(jsonlite)
})

ECLAC_DIR  <- file.path("eclac")
RAW_DIR    <- file.path(ECLAC_DIR, "data", "raw")
CLEAN_DIR  <- file.path(ECLAC_DIR, "data", "clean")
OUT_DIR    <- file.path(ECLAC_DIR, "output")
FIG_DIR    <- file.path(OUT_DIR, "figures")
TAB_DIR    <- file.path(OUT_DIR, "tables")

# CEPALSTAT public API (documented at
# https://statistics.cepal.org/portal/cepalstat/open-data.html?lang=en)
API_BASE <- "https://api-cepalstat.cepal.org/cepalstat/api/v1"

# Indicators always fetched, whatever the thematic-tree search finds.
#   2503: Total working time by type of work and sex (CEPALSTAT DataBank link Govind sent)
#   3201: Proportion of time spent on unpaid domestic and care work, by sex (SDG 5.4.1)
# These are the CEPALSTAT ids behind the OIG's "Total work time" and "Time spent on unpaid
# domestic and care work" pages. The OIG's own page ids (2286, 2287) are not CEPALSTAT ids:
# on CEPALSTAT 2286 does not exist and 2287 is an unrelated income indicator.
CORE_INDICATORS <- c(2503L, 3201L)

# Which downloaded indicators count as time use for the tidy tables and the report.
# The download keeps everything the thematic-tree search finds (labour market and
# income indicators from the same ECLAC gender pages included) in data/raw.
TIME_USE_KEEP <- "working time|work time|time spent"

# The time-use indicators the 2026-12-17 pull kept. 02_tidy.R warns if a later pull keeps
# a different set, so a renamed or new indicator never slips in or out unnoticed.
EXPECTED_TIME_USE_IDS <- c(2503, 2506, 2507, 2509, 2510, 2591, 2592, 2593, 2640, 2642, 2643,
  2644, 2645, 2646, 2647, 2648, 2652, 2653, 2656, 2685, 2744, 3201, 3356, 3357, 3358,
  3830, 3831, 3832)

# Labour market indicators from the same ECLAC gender pages, tidied into labour_long.csv for
# the analysis in eclac/analysis/ (household surveys, ECLAC's BADEHOG; not time use).
#   120 participation by sex, age, area      2287 labour income by sex and job type (poverty lines)
#   2296 women-to-men income ratio            119 urban unemployment by sex and schooling
#   252 urban low-productivity (informal) jobs   136 employment by category   2679 by sector productivity
#   2323 women's main-job hours by children   2677 women dedicated to unpaid work by children
#   5531 outside the labour force for domestic and care work
LABOUR_IDS <- c(120L, 2287L, 2296L, 119L, 252L, 136L, 2679L, 2323L, 2677L, 5531L)

# ECLAC footnote 8059: "The data for this category are not representative due to too few
# observations". Values carrying it are kept but flagged (few_obs) in the tidy data.
FEW_OBS_NOTE <- "8059"

# ECLAC footnotes that change what a round counts: activities left out, a single catch-all
# question, a narrower area or age range, or a different denominator. Two rounds count as
# like for like only if they share the survey and the same set of these notes.
COVERAGE_NOTE_PATTERN <- paste(
  "exclud|only one question|single question|includes only|not considered|metropolitan",
  "urban reach|aged 18|15 and 74|between 15|total population", sep = "|")

# Source-tag corrections. ECLAC's API tags Guatemala 2022 in indicators 2503 and 3201 with
# Mexico's ENUT (source 1329); every other Guatemala 2022 indicator cites Guatemala's ENEI
# (source 1408). Only the survey tag is corrected, never a value. Used to decide which rounds
# come from the same survey.
SOURCE_FIX <- data.frame(country = "Guatemala", year = 2022L, wrong_source_id = 1329L,
                         source_id = 1408L)

# Country-rounds read on a different basis from the rest. Marked in chart labels and
# explained under each chart.
#   Cuba 2016: ages 15 to 74, averaged over the whole population rather than over people who
#     did paid or unpaid work (ECLAC notes 8662 and 8666).
#   Guatemala 2022: survey tag corrected (above); the jump from 2019 (women's unpaid hours
#     29.9 to 41.9) has not been checked against INE Guatemala's own ENEI 2022 report.
ROUND_FLAGS <- data.frame(
  country = c("Cuba", "Guatemala"), year = c(2016L, 2022L), mark = c("*", "\u2020"),
  note = c("Cuba 2016: ages 15 to 74, averaged over the whole population (ECLAC notes 8662, 8666).",
           "Guatemala 2022: not yet checked against INE Guatemala's ENEI 2022 report; ECLAC tags it with Mexico's survey in this series."))

# Words that mark an indicator as time use when searching the thematic tree.
TIME_USE_PATTERN <- paste(
  c("time use", "time-use", "working time", "work time", "unpaid", "domestic and care",
    "care work", "hours per week", "uso del tiempo", "trabajo no remunerado",
    "tiempo total de trabajo"),
  collapse = "|")

dir_ok <- function(...) { p <- file.path(...); dir.create(p, recursive = TRUE, showWarnings = FALSE); invisible(p) }

# Newest dated folder under data/raw (YYYY-MM-DD), so later steps use the latest pull
latest_raw_dir <- function() {
  d <- list.dirs(RAW_DIR, recursive = FALSE, full.names = TRUE)
  d <- d[grepl("^\\d{4}-\\d{2}-\\d{2}$", basename(d))]
  if (!length(d)) stop("No dated folder in ", RAW_DIR, ": run 01_download.R first.")
  sort(d, decreasing = TRUE)[1]
}

`%||%` <- function(a, b) if (is.null(a)) b else a
