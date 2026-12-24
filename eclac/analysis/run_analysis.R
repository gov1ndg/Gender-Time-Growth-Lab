# run_analysis.R: build the labour-market and pair charts used on the ECLAC page, from the repository
# root. Rscript eclac/analysis/run_analysis.R (eclac/run_all.R calls it before rendering the page).
A <- file.path("eclac", "analysis")
for (f in c("prep.R", sort(list.files(file.path(A, "R"), pattern = "^e\\d.*\\.R$")))) {
  message("== ", f); status <- system2("Rscript", file.path(A, "R", f)); if (status != 0) stop(f, " failed")
}
