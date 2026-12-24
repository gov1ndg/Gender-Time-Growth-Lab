# prep.R: build every exhibit's data file from the tidy ECLAC tables. No microdata, no new download.
# Run from the repository root: Rscript eclac/analysis/R/prep.R
# Reads  eclac/data/clean/timeuse_long.csv and labour_long.csv (from eclac/R/02_tidy.R)
# Writes eclac/analysis/data/eN_*.csv, one or more per chart. Choices are in eclac/analysis/NOTES.md
# and under each chart on the page.

source(file.path("eclac", "R", "00_config.R"))
source(file.path("eclac", "R", "plots.R"))   # read_clean, twt_wide, std_sex
suppressPackageStartupMessages({ library(dplyr); library(tidyr); library(readr) })

AD <- file.path("eclac", "analysis", "data")
dir_ok(AD)
out <- function(d, f) { write_csv(d, file.path(AD, f), na = ""); message(f, ": ", nrow(d), " rows") }

long <- read_clean()
lab  <- read_csv(file.path(CLEAN_DIR, "labour_long.csv"), show_col_types = FALSE,
                 col_types = cols(.default = col_character(), indicator_id = col_integer(),
                                  year = col_integer(), value = col_double()))
w <- twt_wide(long)

# Nearest year within one year of a target, for joining household-survey series to time-use rounds
nearest <- function(series, cty, yr) {
  s <- series[series$country == cty & abs(series$year - yr) <= 1, ]
  if (!nrow(s)) return(c(NA_real_, NA_real_))
  s <- s[order(abs(s$year - yr), s$year), ][1, ]
  c(s$value, s$year)
}

# Labour series used across exhibits (national, all ages 15+, all job types)
lfp <- function(sx) lab %>% filter(indicator_id == 120, sex == sx, geographical_area == "National",
                                   grepl("^Total", age_group_by_participation_in_epa)) %>% select(country, year, value)
inc <- function(sx) lab %>% filter(indicator_id == 2287, sex == sx,
                                   national_labour_insertion_expanded == "Total employed") %>% select(country, year, value)
lfp_w <- lfp("Women"); lfp_m <- lfp("Men"); inc_w <- inc("Women"); inc_m <- inc("Men")
hours_main <- lab %>% filter(indicator_id == 2323, geographical_area == "National",
                             grepl("^Total", household_with_children)) %>% select(country, year, value)

# E1 and E2: like-for-like pairs of total working time (2503) -------------------------------------
# For each country, the most recent group of rounds with the same survey and coverage notes; first
# and last round of that group (as on the ECLAC page, gap_change()).
pairs <- w %>% group_by(country, survey_id, coverage_notes) %>% filter(n() >= 2) %>%
  arrange(year, .by_group = TRUE) %>%
  summarise(survey = first(survey), y0 = first(year), y1 = last(year),
            unpaid_w0 = first(Unpaid_Women), unpaid_w1 = last(Unpaid_Women),
            unpaid_m0 = first(Unpaid_Men),   unpaid_m1 = last(Unpaid_Men),
            paid_w0 = first(Paid_Women), paid_w1 = last(Paid_Women),
            paid_m0 = first(Paid_Men),   paid_m1 = last(Paid_Men), .groups = "drop") %>%
  group_by(country) %>% slice_max(y1, n = 1, with_ties = FALSE) %>% ungroup() %>%
  mutate(d_unpaid_w = unpaid_w1 - unpaid_w0, d_paid_w = paid_w1 - paid_w0,
         d_unpaid_m = unpaid_m1 - unpaid_m0, d_paid_m = paid_m1 - paid_m0)
out(pairs, "e1_pairs_2503.csv")

# Same idea on the SDG 5.4.1 series (3201: share of the day, whole population 15+), converted to
# hours a day (share x 24).
sdg <- long %>% filter(indicator_id == 3201) %>% mutate(sex = std_sex(sex), hours_day = value / 100 * 24) %>%
  filter(sex %in% c("Women", "Men"))
sdg_pairs <- sdg %>% filter(sex == "Women") %>%
  group_by(country, survey_id, coverage_notes) %>% filter(n() >= 2) %>% arrange(year, .by_group = TRUE) %>%
  summarise(y0 = first(year), y1 = last(year), h0 = first(hours_day), h1 = last(hours_day), .groups = "drop") %>%
  group_by(country) %>% slice_max(y1, n = 1, with_ties = FALSE) %>% ungroup() %>% mutate(d = h1 - h0)
out(sdg_pairs, "e1_pairs_sdg.csv")

# E2: change in women's unpaid and paid hours between the two rounds of each pair, with participation
# (120) and main-job hours (2323) at the nearest household-survey year within one year of each round.
e2 <- pairs %>% rowwise() %>%
  mutate(lfp0 = nearest(lfp_w, country, y0)[1], lfp0_year = nearest(lfp_w, country, y0)[2],
         lfp1 = nearest(lfp_w, country, y1)[1], lfp1_year = nearest(lfp_w, country, y1)[2],
         hrs0 = nearest(hours_main, country, y0)[1], hrs1 = nearest(hours_main, country, y1)[1]) %>%
  ungroup() %>%
  mutate(d_lfp = lfp1 - lfp0, d_hrs = hrs1 - hrs0)
out(e2, "e2_paid_unpaid_change.csv")

# E3: within one country, by income quintile (2591) and by area (2506), latest round ------------------
by_q <- long %>% filter(indicator_id == 2591, grepl("^Quintile [1-5]$", income_quintile)) %>%
  mutate(sex = std_sex(sex), work = std_work(type_of_work), q = as.integer(sub("Quintile ", "", income_quintile))) %>%
  filter(work %in% c("Paid", "Unpaid")) %>%
  group_by(country) %>% filter(year == max(year)) %>% ungroup() %>%
  select(country, year, sex, q, work, value)
out(by_q, "e3_quintile.csv")
by_a <- long %>% filter(indicator_id == 2506, geographic_area %in% c("Urban", "Rural")) %>%
  mutate(sex = std_sex(sex), work = std_work(type_of_work)) %>% filter(work %in% c("Paid", "Unpaid")) %>%
  group_by(country) %>% filter(year == max(year)) %>% ungroup() %>%
  select(country, year, sex, area = geographic_area, work, value)
out(by_a, "e3_area.csv")

# E4: instrument and checks ---------------------------------------------------------------------------
# Instrument from the survey's name: a stand-alone time-use survey, or a module or chapter in another
# household survey. Latest SDG round per country, women and men, hours a day.
instr <- function(s) ifelse(grepl("module|chapter|household survey|living conditions|PNAD|Multiple Purpose|Gender Equality",
                                  s, ignore.case = TRUE), "Module in another survey", "Dedicated time-use survey")
e4a <- sdg %>% group_by(country) %>% filter(year == max(year)) %>% ungroup() %>%
  mutate(instrument = instr(survey)) %>% select(country, year, survey, instrument, sex, hours_day)
out(e4a, "e4_instrument.csv")
# ECLAC's own SDG series (3201) against the UN SDG database version it republishes (3830), same
# country, year and sex, all areas, ages 15+
un <- long %>% filter(indicator_id == 3830, location == "All areas", age == "15 years old and over") %>%
  mutate(sex = std_sex(sex)) %>% select(country, year, sex, un = value)
e4b <- sdg %>% select(country, year, sex, eclac = value) %>% inner_join(un, by = c("country", "year", "sex")) %>%
  mutate(diff = eclac - un)
out(e4b, "e4_sdg_vs_un.csv")

# E5: coverage grid -------------------------------------------------------------------------------------
cov <- bind_rows(
  long %>% filter(indicator_id %in% c(2503, 3201)) %>% distinct(country, year) %>% mutate(kind = "Time-use round"),
  inner_join(lfp_w, inc_w, by = c("country", "year")) %>% distinct(country, year) %>% mutate(kind = "Participation and income")) %>%
  mutate(country = sub(" \\(.*\\)$", "", country))
out(cov, "e5_coverage.csv")

# E6: women's participation and labour income, one country at a time ------------------------------
pq <- lfp_w %>% rename(lfp_w = value) %>%
  inner_join(rename(inc_w, inc_w = value), by = c("country", "year")) %>%
  left_join(rename(lfp_m, lfp_m = value), by = c("country", "year")) %>%
  left_join(rename(inc_m, inc_m = value), by = c("country", "year")) %>%
  left_join(lab %>% filter(indicator_id == 2296, geographical_area == "National", escolaridad_hs == "Total") %>%
              select(country, year, income_ratio = value), by = c("country", "year")) %>%
  mutate(lfp_gap = lfp_w - lfp_m, time_use_country = country %in% unique(w$country)) %>%
  group_by(country) %>% arrange(year, .by_group = TRUE) %>%
  # 3-observation centred means over the neighbouring survey years, for the chart
  mutate(lfp_w_3 = (lag(lfp_w) + lfp_w + lead(lfp_w)) / 3, inc_w_3 = (lag(inc_w) + inc_w + lead(inc_w)) / 3) %>%
  ungroup()
out(pq, "e6_prices_quantities.csv")
# Change per period two ways: first to last year, and the change implied by a straight line through
# every year (OLS of participation, and of log income, on year), with whether each slope's 95% interval
# excludes zero.
period_change <- function(d, label) d %>% group_by(country) %>% filter(n() >= 3) %>% arrange(year) %>%
  summarise(period = label, years = n(), y0 = first(year), y1 = last(year),
            dQ = last(lfp_w) - first(lfp_w), dP = 100 * (last(inc_w) / first(inc_w) - 1),
            bq = coef(lm(lfp_w ~ year))[2], seq = summary(lm(lfp_w ~ year))$coef[2, 2],
            bp = coef(lm(log(inc_w) ~ year))[2], sep = summary(lm(log(inc_w) ~ year))$coef[2, 2],
            d_gap = last(lfp_gap) - first(lfp_gap), d_ratio = last(income_ratio) - first(income_ratio),
            .groups = "drop") %>%
  mutate(dQ_trend = bq * (y1 - y0), dP_trend = 100 * (exp(bp * (y1 - y0)) - 1),
         q_trend_clear = abs(bq) > 1.96 * seq, p_trend_clear = abs(bp) > 1.96 * sep) %>%
  select(-bq, -seq, -bp, -sep)
e6p <- bind_rows(period_change(pq, "Whole period"),
                 period_change(filter(pq, year <= 2014), "Up to 2014"),
                 period_change(filter(pq, year >= 2015), "From 2015")) %>%
  mutate(time_use_country = country %in% unique(w$country))
out(e6p, "e6_periods.csv")

# E7: slack, informal (low-productivity) employment and unemployment, urban, women and men ----------
e7 <- bind_rows(
  lab %>% filter(indicator_id == 252, sex %in% c("Women", "Men"),
                 employed_in_low_productivity == "Total employed in low-productivity") %>%
    transmute(country, year, sex, measure = "Low-productivity jobs, % of urban employed", value),
  lab %>% filter(indicator_id == 119, sex %in% c("Women", "Men"), escolaridad_hs == "Total") %>%
    transmute(country, year, sex, measure = "Urban unemployment rate, %", value)) %>%
  filter(country %in% unique(pq$country))
out(e7, "e7_slack.csv")

# E8: where women work, employment by category (136) and sector productivity (2679), national --------
cat_d <- lab %>% filter(indicator_id == 136, geographical_area == "National", sex %in% c("Women", "Men")) %>%
  select(country, year, sex, category = category_of_employment, value) %>%
  group_by(country) %>% filter(year %in% c(min(year), max(year))) %>% ungroup() %>%
  group_by(country) %>% mutate(when = ifelse(year == max(year), "Latest", "First")) %>% ungroup()
out(cat_d, "e8_category.csv")
prod_d <- lab %>% filter(indicator_id == 2679, geographical_area == "National", sex %in% c("Women", "Men")) %>%
  select(country, year, sex, productivity = sector_of_economic_activity_by_productivity, value) %>%
  group_by(country) %>% filter(year == max(year)) %>% ungroup()
out(prod_d, "e8_productivity.csv")

# E9: children ------------------------------------------------------------------------------------------
e9 <- bind_rows(
  lab %>% filter(indicator_id == 2323, geographical_area == "National",
                 household_with_children %in% c("No children", "One or more children")) %>%
    group_by(country) %>% filter(year == max(year)) %>% ungroup() %>%
    transmute(country, year, measure = "Employed women's hours in main job, a week",
              group = ifelse(household_with_children == "No children", "No children", "Children under 6"), value),
  long %>% filter(indicator_id == 2648, std_sex(sex) == "Women",
                  presence_of_children_in_the_household %in% c("Households without children", "Households with children under 5 years old")) %>%
    group_by(country) %>% filter(year == max(year)) %>% ungroup() %>%
    transmute(country, year, measure = "Women's unpaid work, hours a week (ages 20-44)",
              group = ifelse(grepl("without", presence_of_children_in_the_household), "No children", "Children under 5"), value))
out(e9, "e9_children.csv")
