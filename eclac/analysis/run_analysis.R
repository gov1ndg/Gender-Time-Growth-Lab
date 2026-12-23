# run_analysis.R: rebuild the analysis from the tidy ECLAC tables, from the repository root.
#   Rscript eclac/analysis/run_analysis.R
# Needs eclac/data/clean/ (run eclac/run_all.R first if 02_tidy.R changed), R packages ggplot2, dplyr,
# tidyr, readr, scales, patchwork, knitr, rmarkdown, and Quarto for the page.
if (!l10n_info()$`UTF-8`) for (loc in c("C.UTF-8", "en_US.UTF-8")) {
  if (nzchar(suppressWarnings(Sys.setlocale("LC_CTYPE", loc)))) { Sys.setenv(LC_ALL = loc); break }
}
A <- file.path("eclac", "analysis")
for (f in c("prep.R", sort(list.files(file.path(A, "R"), pattern = "^e\\d.*\\.R$")))) {
  message("== ", f); status <- system2("Rscript", file.path(A, "R", f)); if (status != 0) stop(f, " failed")
}
if (nzchar(Sys.which("quarto"))) {
  status <- system2("quarto", c("render", file.path(A, "report", "index.qmd"), "--output-dir", "../site"))
  if (status != 0) stop("quarto render failed")
} else message("Quarto not found: skipped the page.")
