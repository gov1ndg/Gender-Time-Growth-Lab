# run_all.R: run the whole ECLAC pipeline from the repository root.
#   Rscript eclac/run_all.R            # tidy, describe, render (uses the newest raw pull)
#   Rscript eclac/run_all.R download   # pull fresh data from the CEPALSTAT API first
args <- commandArgs(trailingOnly = TRUE)
if ("download" %in% args) source(file.path("eclac", "R", "01_download.R"))
source(file.path("eclac", "R", "02_tidy.R"))
source(file.path("eclac", "R", "03_descriptives.R"))
if (nzchar(Sys.which("quarto"))) {
  status <- system2("quarto", c("render", file.path("eclac", "report", "index.qmd"), "--output-dir", "../site"))
  if (status != 0) stop("quarto render failed")
} else message("Quarto not found: skipped the report. Install it from https://quarto.org")
