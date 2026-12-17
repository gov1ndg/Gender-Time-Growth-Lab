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
