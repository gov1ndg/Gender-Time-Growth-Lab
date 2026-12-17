# 03_descriptives.R: descriptive tables and figures from the tidy ECLAC data.
#
# Reads  eclac/data/clean/timeuse_long.csv (from 02_tidy.R)
# Writes eclac/output/tables/*.csv and eclac/output/figures/*.png
#
# Every figure is drawn by a function in plots.R, which the Quarto report also
# calls, so the PNGs here and the charts on the page are the same charts.

source(file.path("eclac", "R", "00_config.R"))
source(file.path("eclac", "R", "plots.R"))

dir_ok(TAB_DIR); dir_ok(FIG_DIR)
long <- read_clean(CLEAN_DIR)

# T0: coverage of every indicator pulled
coverage <- long %>%
  group_by(indicator_id, indicator_name, unit) %>%
  summarise(countries = n_distinct(country), country_rounds = n_distinct(paste(country, year)),
            first_year = min(year, na.rm = TRUE), last_year = max(year, na.rm = TRUE),
            values = n(), .groups = "drop")
write_csv(coverage, file.path(TAB_DIR, "t0_coverage.csv"))

# Indicator 2503 (total working time by type of work and sex)
if (any(long$indicator_id == 2503)) {
  w <- twt_wide(long)
  bad <- w %>% filter(abs(check_women) > 0.15 | abs(check_men) > 0.15)
  if (nrow(bad)) warning(nrow(bad), " country-rounds where paid + unpaid differs from total by more than rounding")

  write_csv(w, file.path(TAB_DIR, "t1_twt_all_rounds.csv"))
  write_csv(latest_round(w), file.path(TAB_DIR, "t2_twt_latest_round.csv"))
  rounds <- w %>% group_by(country) %>%
    summarise(rounds = n(), years = paste(year, collapse = ", "),
              unpaid_gap_first = first(unpaid_gap), unpaid_gap_last = last(unpaid_gap),
              change = unpaid_gap_last - unpaid_gap_first, .groups = "drop")
  write_csv(rounds, file.path(TAB_DIR, "t3_twt_rounds_and_change.csv"))
  write_csv(tibble(
    statistic = c("countries", "country_rounds", "median_unpaid_gap_latest", "min_unpaid_gap_latest",
                  "max_unpaid_gap_latest", "median_unpaid_ratio_latest", "median_total_gap_latest",
                  "median_women_share_of_unpaid_latest", "corr_women_paid_unpaid_all_rounds"),
    value = with(latest_round(w), c(n_distinct(w$country), nrow(w), median(unpaid_gap), min(unpaid_gap),
                  max(unpaid_gap), median(unpaid_ratio), median(total_gap), median(women_share_of_unpaid),
                  cor(w$Paid_Women, w$Unpaid_Women, use = "complete.obs")))),
    file.path(TAB_DIR, "t4_twt_summary.csv"))

  save_fig <- function(p, name, h = 6) if (!is.null(p))
    ggsave(file.path(FIG_DIR, name), p, width = 8, height = h, dpi = 200, bg = "white")
  n <- n_distinct(w$country)
  save_fig(fig_unpaid_dumbbell(w), "f1_unpaid_gap_latest.png", h = 1.6 + 0.3 * n)
  save_fig(fig_total_stack(w),     "f2_total_work_paid_unpaid.png", h = 1.6 + 0.45 * n)
  save_fig(fig_tradeoff(w),        "f3_women_paid_vs_unpaid.png", h = 5.5)
  save_fig(fig_gap_trend(w),       "f4_unpaid_gap_over_time.png", h = 6)
}
save_fig <- function(p, name, h = 6) if (!is.null(p))
  ggsave(file.path(FIG_DIR, name), p, width = 8, height = h, dpi = 200, bg = "white")
save_fig(fig_quintile(long), "f5_unpaid_by_income_quintile.png", h = 7)
save_fig(fig_children(long), "f6_unpaid_by_children.png", h = 6.5)
save_fig(fig_status(long),   "f7_unpaid_by_labour_status.png", h = 6.5)
save_fig(fig_sdg(long),      "f8_sdg_541_share_of_day.png", h = 6.5)

# Any other sex-disaggregated indicator: latest-round women vs men
for (id in setdiff(unique(long$indicator_id), 2503)) {
  t <- sex_gap_table(long, id)
  if (!is.null(t)) write_csv(t, file.path(TAB_DIR, sprintf("t_indicator_%s_by_sex_latest.csv", id)))
}
message("Tables in ", TAB_DIR, "; figures in ", FIG_DIR)
