# run_all.R: run the whole ECLAC pipeline from the repository root.
#   Rscript eclac/run_all.R            # tidy, describe, render (uses the newest raw pull)
#   Rscript eclac/run_all.R download   # pull fresh data from the CEPALSTAT API first
args <- commandArgs(trailingOnly = TRUE)
# Accented names (Estadística) and the flag marks print as <U+00ED> under a non-UTF-8 locale.
if (!l10n_info()$`UTF-8`) for (loc in c("C.UTF-8", "en_US.UTF-8")) {
  if (nzchar(suppressWarnings(Sys.setlocale("LC_CTYPE", loc)))) { Sys.setenv(LC_ALL = loc); break }
}
if ("download" %in% args) source(file.path("eclac", "R", "01_download.R"))
source(file.path("eclac", "R", "02_tidy.R"))
source(file.path("eclac", "R", "03_descriptives.R"))
# Labour-market and pair charts used on the page (eclac/analysis/)
source(file.path("eclac", "analysis", "run_analysis.R"))
if (nzchar(Sys.which("quarto"))) {
  status <- system2("quarto", c("render", file.path("eclac", "report", "index.qmd"), "--output-dir", "../site"))
  if (status != 0) stop("quarto render failed")
} else message("Quarto not found: skipped the report. Install it from https://quarto.org")
# Hash the inputs behind the rendered page, so CI can warn when the page is stale.
if (nzchar(Sys.which("quarto"))) {
inputs <- c(list.files(file.path("eclac", "R"), full.names = TRUE, pattern = "\\.R$"),
            list.files(file.path("eclac", "analysis", "R"), full.names = TRUE, pattern = "\\.R$"),
            file.path("eclac", "report", "index.qmd"),
            list.files(file.path("eclac", "data", "clean"), full.names = TRUE, pattern = "\\.csv$"))
md5 <- tools::md5sum(sort(inputs))
writeLines(paste0(unname(md5), "  ", names(md5)), file.path("eclac", "site", "inputs.md5"))
}
