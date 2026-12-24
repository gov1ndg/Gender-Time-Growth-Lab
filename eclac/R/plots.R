# plots.R: shared helpers for the descriptives script and the Quarto report.
# Reads the tidy long table and returns tables and ggplot objects. No file I/O
# except read_clean(), so the report and 03_descriptives.R draw identical charts.

suppressPackageStartupMessages({
  library(dplyr); library(tidyr); library(ggplot2); library(readr); library(scales); library(forcats)
})

COL_WOMEN <- "#B8336A"   # magenta
COL_MEN   <- "#2F6690"   # steel blue
COL_PAID  <- "#7A8B99"
COL_UNPAID <- "#E0A458"

theme_eclac <- function(base = 11) {
  theme_minimal(base_size = base) +
    theme(panel.grid.minor = element_blank(),
          panel.grid.major.y = element_blank(),
          plot.title = element_text(face = "bold"),
          plot.title.position = "plot",
          plot.caption = element_text(colour = "grey40", hjust = 0, size = rel(0.8)),
          plot.caption.position = "plot",
          legend.position = "top", legend.justification = "left",
          legend.title = element_blank())
}

# Who each indicator averages over, from ECLAC's own metadata (calculation_methodology in
# data/clean/indicators.csv). These differ, so each chart gets its own caption.
POPULATION <- c(
  "2503" = "Population aged 15+; averages among people who did any paid or unpaid work.",
  "2640" = "Population aged 15+; averages among people who did some unpaid work.",
  "2646" = "Population aged 15+; averages among people who did some unpaid work.",
  "2648" = "Population aged 20 to 44; averages among people who did some unpaid work.",
  "2685" = "Population aged 15+; averages among people who did some unpaid work.",
  "3201" = "Population aged 15+ (some surveys use another age floor); averaged over the whole population.")

caption_for <- function(id, flags = NULL) {
  paste(c(sprintf("Source: ECLAC, CEPALSTAT indicator %s, from national time-use surveys.", id),
          POPULATION[[as.character(id)]],
          "Surveys differ across countries and rounds: compare within a country, not across.",
          flags), collapse = "\n")
}
CAPTION_2503 <- caption_for(2503)

# Label "Country (year)" plus the mark from ROUND_FLAGS, and the notes for marks in use.
round_label <- function(country, year) {
  m <- ROUND_FLAGS$mark[match(paste(country, year), paste(ROUND_FLAGS$country, ROUND_FLAGS$year))]
  paste0(country, " (", year, ")", ifelse(is.na(m), "", m))
}
round_mark <- function(country, year) {
  m <- ROUND_FLAGS$mark[match(paste(country, year), paste(ROUND_FLAGS$country, ROUND_FLAGS$year))]
  ifelse(is.na(m), "", m)
}
flag_notes <- function(country, year) {
  hit <- paste(ROUND_FLAGS$country, ROUND_FLAGS$year) %in% unique(paste(country, year))
  if (!any(hit)) return(NULL)
  paste(ROUND_FLAGS$mark[hit], ROUND_FLAGS$note[hit])
}

read_clean <- function(clean_dir = file.path("eclac", "data", "clean")) {
  read_csv(file.path(clean_dir, "timeuse_long.csv"), show_col_types = FALSE,
           # Every breakdown column is text; only these are numbers. Guessing types can turn
           # a comma-separated note list into a number, or an all-blank column into logical.
           col_types = cols(.default = col_character(), indicator_id = col_integer(),
                            year = col_integer(), value = col_double(), source_id = col_integer(),
                            survey_id = col_integer(), n_notes = col_integer(),
                            few_obs = col_logical()))
}

# Standardise sex and type-of-work labels whatever wording ECLAC uses.
std_sex <- function(x) {
  x <- tolower(x)
  case_when(grepl("wom|fem|mujer", x) ~ "Women",
            grepl("^men|^male|hombre|^man", x) ~ "Men",
            grepl("both|total|ambos", x) ~ "Both sexes",
            TRUE ~ NA_character_)
}
std_work <- function(x) {
  x <- tolower(x)
  case_when(grepl("unpaid|no remun", x) ~ "Unpaid",
            grepl("total", x) ~ "Total",
            grepl("paid|remun", x) ~ "Paid",
            TRUE ~ NA_character_)
}

# Wide table for indicator 2503: one row per country-year.
twt_wide <- function(long) {
  long %>%
    filter(indicator_id == 2503) %>%
    mutate(sex = std_sex(sex), work = std_work(type_of_work)) %>%
    filter(sex %in% c("Women", "Men"), !is.na(work)) %>%
    group_by(country, iso3, year) %>%
    mutate(source = first(source), survey_id = first(survey_id), survey = first(survey),
           coverage_notes = first(coverage_notes[work == "Unpaid"]),
           n_notes = max(n_notes), few_obs = any(few_obs)) %>%
    ungroup() %>%
    select(country, iso3, year, source, survey_id, survey, coverage_notes, n_notes, few_obs, sex, work, value) %>%
    pivot_wider(names_from = c(work, sex), values_from = value, names_sep = "_") %>%
    mutate(unpaid_gap   = Unpaid_Women - Unpaid_Men,
           paid_gap     = Paid_Women - Paid_Men,
           total_gap    = Total_Women - Total_Men,
           unpaid_ratio = Unpaid_Women / Unpaid_Men,
           women_unpaid_share_of_own_total = Unpaid_Women / Total_Women,
           check_women  = Total_Women - (Paid_Women + Unpaid_Women),
           check_men    = Total_Men - (Paid_Men + Unpaid_Men)) %>%
    arrange(country, year)
}

latest_round <- function(w) w %>% group_by(country) %>% slice_max(year, n = 1, with_ties = FALSE) %>% ungroup()

# Change in the unpaid gap for countries with 2+ rounds, three ways:
#   change_all_rounds: first to last round, whatever the survey;
#   change_same_survey: first to last round of the most recent survey (survey_id) with 2+ rounds;
#   change_like_for_like: as above, but the rounds must also share the same coverage notes
#     (activities counted, area, age range), so a change of instrument is never read as a
#     change in behaviour. This is the comparison the page leads on.
gap_change <- function(w) {
  multi <- w %>% group_by(country) %>% filter(n() >= 2) %>% ungroup() %>% arrange(country, year)
  chain <- function(d, keys, prefix) d %>% group_by(across(all_of(c("country", keys)))) %>%
    filter(n() >= 2) %>%
    summarise(from = first(year), to = last(year), change = last(unpaid_gap) - first(unpaid_gap),
              .groups = "drop") %>%
    group_by(country) %>% slice_max(to, n = 1, with_ties = FALSE) %>% ungroup() %>%
    select(country, from, to, change) %>% rename_with(~ paste0(prefix, .x), -country)
  all <- multi %>% group_by(country) %>%
    summarise(rounds = n(), years = paste(year, collapse = ", "),
              surveys = n_distinct(survey_id), first_year = first(year), last_year = last(year),
              gap_first = first(unpaid_gap), gap_last = last(unpaid_gap),
              change_all_rounds = gap_last - gap_first, .groups = "drop")
  all %>%
    left_join(chain(multi, "survey_id", "same_survey_"), by = "country") %>%
    left_join(chain(multi, c("survey_id", "coverage_notes"), "like_for_like_"), by = "country")
}

# Figure 1: unpaid hours, women vs men, latest round, sorted by the gap.
fig_unpaid_dumbbell <- function(w) {
  d <- latest_round(w) %>%
    mutate(label = fct_reorder(round_label(country, year), unpaid_gap))
  ggplot(d, aes(y = label)) +
    geom_segment(aes(x = Unpaid_Men, xend = Unpaid_Women, yend = label), colour = "grey75", linewidth = 1.6) +
    geom_point(aes(x = Unpaid_Men, colour = "Men"), size = 3) +
    geom_point(aes(x = Unpaid_Women, colour = "Women"), size = 3) +
    geom_text(aes(x = Unpaid_Women, label = sprintf("+%.0f h", unpaid_gap)), hjust = -0.35, size = 3, colour = "grey30") +
    scale_colour_manual(values = c(Women = COL_WOMEN, Men = COL_MEN), breaks = c("Women", "Men")) +
    scale_x_continuous(expand = expansion(mult = c(0.02, 0.15))) +
    labs(title = "Women do more unpaid work than men in every country",
         subtitle = "Unpaid domestic and care work, average hours per week, latest survey round. Label: women minus men",
         x = "Hours per week", y = NULL, caption = caption_for(2503, flag_notes(d$country, d$year))) +
    theme_eclac()
}

# Figure 2: paid + unpaid = total, by sex, latest round.
fig_total_stack <- function(w) {
  lat <- latest_round(w)
  near <- sum(abs(lat$total_gap) < 3)
  d <- lat %>%
    mutate(country = fct_reorder(round_label(country, year), total_gap)) %>%
    select(country, Paid_Women, Unpaid_Women, Paid_Men, Unpaid_Men, Total_Women, Total_Men) %>%
    pivot_longer(c(Paid_Women, Unpaid_Women, Paid_Men, Unpaid_Men), names_to = c("work", "sex"), names_sep = "_") %>%
    mutate(work = factor(work, levels = c("Unpaid", "Paid")), sex = factor(sex, levels = c("Men", "Women")))
  ggplot(d, aes(x = value, y = sex, fill = work)) +
    geom_col(width = 0.75) +
    facet_grid(country ~ ., switch = "y") +
    scale_fill_manual(values = c(Paid = COL_PAID, Unpaid = COL_UNPAID), breaks = c("Paid", "Unpaid")) +
    labs(title = sprintf("Men do more paid work, women more unpaid; totals within 3 hours in %d of %d countries", near, nrow(lat)),
         subtitle = "Total working time split into paid and unpaid hours, average hours per week, latest round",
         x = "Hours per week", y = NULL, caption = caption_for(2503, flag_notes(lat$country, lat$year))) +
    theme_eclac(10) +
    theme(strip.text.y.left = element_text(angle = 0, hjust = 1), strip.placement = "outside",
          panel.spacing.y = unit(0.15, "lines"), axis.text.y = element_text(size = 7))
}

# Figure 3: women's paid and unpaid hours across rounds, one panel per country with 2+ rounds.
# A solid line joins consecutive rounds from the same survey counting the same activities; a dotted
# line crosses a change of survey or coverage, so the step it shows may be a measurement change.
fig_tradeoff <- function(w) {
  d <- w %>% group_by(country) %>% filter(n_distinct(year) >= 2) %>% ungroup() %>%
    mutate(key = paste(survey_id, coverage_notes)) %>%
    select(country, year, key, Paid = Paid_Women, Unpaid = Unpaid_Women) %>%
    pivot_longer(c(Paid, Unpaid), names_to = "work", values_to = "hours") %>%
    mutate(work = factor(ifelse(work == "Paid", "Paid work", "Unpaid domestic and care work"),
                         levels = c("Unpaid domestic and care work", "Paid work"))) %>%
    group_by(country, work) %>% arrange(year, .by_group = TRUE) %>%
    mutate(xend = lead(year), yend = lead(hours),
           link = ifelse(lead(key) == key, "Same survey and activities counted", "Survey or activities counted changed")) %>%
    ungroup()
  segs <- filter(d, !is.na(xend))
  ends <- d %>% group_by(country, work) %>% filter(year == max(year)) %>% ungroup()
  ggplot(d, aes(year, hours, colour = work)) +
    geom_segment(data = segs, aes(xend = xend, yend = yend, linetype = link), linewidth = 0.8) +
    geom_point(size = 1.9) +
    geom_text(data = ends, aes(label = formatC(hours, format = "f", digits = 1),
                               vjust = ifelse(work == "Paid work", 1.1, -0.3)), size = 2.6,
              hjust = -0.25, show.legend = FALSE) +
    facet_wrap(~ country, ncol = 4) +
    scale_colour_manual(values = c(`Unpaid domestic and care work` = COL_UNPAID, `Paid work` = COL_PAID)) +
    scale_linetype_manual(values = c(`Same survey and activities counted` = "solid",
                                     `Survey or activities counted changed` = "22")) +
    scale_x_continuous(breaks = pretty_breaks(3), expand = expansion(mult = c(0.08, 0.28))) +
    scale_y_continuous(limits = c(0, NA)) +
    labs(title = "Women's paid and unpaid hours across survey rounds, by country",
         subtitle = "Women's average weekly hours, countries with two or more rounds. Solid lines join rounds from the same\nsurvey counting the same activities; dotted lines cross a change, so the step may reflect measurement",
         x = NULL, y = "Hours per week", caption = caption_for(2503, flag_notes(d$country, d$year))) +
    guides(colour = guide_legend(order = 1), linetype = guide_legend(order = 2)) +
    theme_eclac(10) + theme(panel.grid.major.y = element_line(colour = "grey92"),
                            legend.box = "vertical", legend.spacing.y = unit(0, "lines"),
                            legend.text = element_text(size = rel(0.85)))
}

# Figure 4: the unpaid gap over time, countries with 2+ rounds. A line joins rounds only if
# they are like for like (same survey, same coverage notes), consecutive or not. A filled point
# has a like-for-like partner; a hollow one has none, so its level compares with no other round.
fig_gap_trend <- function(w) {
  d <- w %>% group_by(country) %>% filter(n_distinct(year) >= 2) %>% ungroup() %>%
    mutate(key = paste(survey_id, coverage_notes)) %>%
    group_by(country, key) %>% arrange(year, .by_group = TRUE) %>%
    mutate(paired = n() >= 2, xend = lead(year), yend = lead(unpaid_gap)) %>% ungroup()
  if (!nrow(d)) return(NULL)
  ch <- gap_change(w) %>% filter(!is.na(like_for_like_change))
  ttl <- sprintf("Like for like, the gap narrowed in %d countries and widened in %d; %d have no comparable pair",
                 sum(ch$like_for_like_change < 0), sum(ch$like_for_like_change > 0),
                 n_distinct(d$country) - nrow(ch))
  lab_y <- "Like-for-like round: joined to its comparable round(s)"
  lab_n <- "No comparable round: survey or activities counted differ"
  ggplot(d, aes(x = year, y = unpaid_gap)) +
    geom_segment(data = filter(d, !is.na(xend)), aes(xend = xend, yend = yend), colour = COL_WOMEN) +
    geom_point(aes(shape = ifelse(paired, lab_y, lab_n)), colour = COL_WOMEN, size = 1.9, fill = "white") +
    scale_shape_manual(values = setNames(c(16, 21), c(lab_y, lab_n))) +
    facet_wrap(~ country) +
    scale_x_continuous(breaks = pretty_breaks(3)) +
    labs(title = ttl,
         subtitle = "Women's minus men's unpaid hours per week. Lines join like-for-like rounds only (same survey and\nsame activities counted, per ECLAC's notes); a hollow point compares with no other round",
         x = NULL, y = "Gap, hours per week", caption = caption_for(2503, flag_notes(d$country, d$year))) +
    theme_eclac(10) + theme(panel.grid.major.y = element_line(colour = "grey92"),
                            legend.text = element_text(size = rel(0.8)))
}

# Latest year per country for one indicator, women and men side by side for each
# breakdown. Using one year per country keeps every breakdown from the same survey.
latest_by <- function(long, id) {
  d <- long %>% filter(indicator_id == id) %>% mutate(sex = std_sex(sex)) %>% filter(sex %in% c("Women", "Men"))
  if (!nrow(d)) return(NULL)
  other <- setdiff(names(d), c("indicator_id","indicator_name","unit","country","iso3","year","sex","value",
                               "source_id","notes_ids","n_notes","source","survey_id","survey","few_obs",
                               "coverage_notes"))
  other <- other[vapply(other, function(v) any(!is.na(d[[v]])), logical(1))]
  d <- d %>% group_by(country) %>% filter(year == max(year)) %>% ungroup()
  # few_obs: TRUE if ECLAC marks either sex's value as resting on too few observations
  fl <- d %>% group_by(across(all_of(c("country", "year", other)))) %>%
    summarise(few_obs = any(few_obs), .groups = "drop")
  d %>% select(indicator_id, indicator_name, unit, country, iso3, year, all_of(other), sex, value) %>%
    pivot_wider(names_from = sex, values_from = value) %>%
    left_join(fl, by = c("country", "year", other)) %>%
    mutate(gap = Women - Men, ratio = Women / Men)
}
sex_gap_table <- latest_by

# Figure 5: unpaid hours by household income quintile (indicator 2646).
fig_quintile <- function(long) {
  d <- latest_by(long, 2646)
  fl <- flag_notes(d$country, d$year)
  if (is.null(d)) return(NULL)
  d <- d %>% filter(grepl("^Quintile [1-5]$", income_quintile)) %>%
    mutate(q = as.integer(sub("Quintile ", "", income_quintile)), country = round_label(country, year)) %>%
    pivot_longer(c(Women, Men), names_to = "sex") %>% mutate(sex = factor(sex, c("Women", "Men")))
  ggplot(d, aes(q, value, colour = sex)) + geom_line(linewidth = 0.9) + geom_point(size = 1.4) +
    facet_wrap(~ country, ncol = 4) +
    scale_colour_manual(values = c(Women = COL_WOMEN, Men = COL_MEN)) +
    scale_x_continuous(breaks = 1:5, labels = paste0("Q", 1:5)) +
    labs(title = "Women's unpaid hours fall with household income; men's change less",
         subtitle = "Unpaid work, average hours per week, by household per-capita income quintile (Q1 poorest, Q5 richest),\nlatest round (ECLAC indicator 2646)",
         x = NULL, y = "Hours per week", caption = caption_for(2646, fl)) +
    theme_eclac(9) + theme(panel.grid.major.y = element_line(colour = "grey92"), axis.text.x = element_text(size = 6.5))
}

# Figure 6: unpaid hours by presence of children (indicator 2648).
fig_children <- function(long) {
  d <- latest_by(long, 2648)
  fl <- flag_notes(d$country, d$year)
  if (is.null(d)) return(NULL)
  d <- d %>% rename(group = presence_of_children_in_the_household) %>%
    mutate(group = recode(group, "Households without children" = "No children",
                          "Households with children under 15 years old" = "Children under 15",
                          "Households with children under 5 years old" = "Children under 5"),
           group = factor(group, c("No children", "Children under 15", "Children under 5")),
           country = round_label(country, year)) %>%
    pivot_longer(c(Women, Men), names_to = "sex") %>% mutate(sex = factor(sex, c("Women", "Men")))
  ord <- d %>% filter(sex == "Women", group == "Children under 5") %>% arrange(value) %>% pull(country)
  ggplot(d, aes(value, factor(country, ord), colour = sex, shape = group)) +
    geom_line(aes(group = interaction(country, sex)), colour = "grey80") +
    geom_point(size = 2.2) +
    scale_colour_manual(values = c(Women = COL_WOMEN, Men = COL_MEN)) +
    scale_shape_manual(values = c(1, 17, 16)) +
    labs(title = "Young children add more to women's unpaid hours than to men's",
         subtitle = "Unpaid work, average hours per week, people aged 20 to 44, by children in the household,\nlatest round (ECLAC indicator 2648)",
         x = "Hours per week", y = NULL, caption = caption_for(2648, fl)) +
    theme_eclac(10) + guides(colour = guide_legend(order = 1), shape = guide_legend(order = 2))
}

# Figure 7: unpaid hours by labour market status (indicator 2685), employed vs homemakers.
fig_status <- function(long) {
  d <- latest_by(long, 2685)
  fl <- flag_notes(d$country, d$year)
  if (is.null(d)) return(NULL)
  d <- d %>% filter(activity_situation %in% c("Employed", "Full-time homemaker")) %>%
    transmute(country = round_label(country, year),
              `Employed women` = ifelse(activity_situation == "Employed", Women, NA),
              `Women homemakers` = ifelse(activity_situation == "Full-time homemaker", Women, NA),
              `Employed men` = ifelse(activity_situation == "Employed", Men, NA)) %>%
    group_by(country) %>% summarise(across(everything(), ~ suppressWarnings(max(.x, na.rm = TRUE))), .groups = "drop") %>%
    pivot_longer(-country, names_to = "group") %>% filter(is.finite(value)) %>%
    mutate(group = factor(group, c("Women homemakers", "Employed women", "Employed men")))
  ord <- d %>% filter(group == "Employed women") %>% arrange(value) %>% pull(country)
  ggplot(d, aes(value, factor(country, ord), colour = group)) +
    geom_line(aes(group = country), colour = "grey80") + geom_point(size = 2.6) +
    scale_colour_manual(values = c("Women homemakers" = "#E0A458", "Employed women" = COL_WOMEN, "Employed men" = COL_MEN)) +
    labs(title = "Employed women do less unpaid work than homemakers and more than employed men",
         subtitle = "Unpaid work, average hours per week, by labour market status, latest round (ECLAC indicator 2685)",
         x = "Hours per week", y = NULL, caption = caption_for(2685, fl)) +
    theme_eclac(10)
}

# Figure 8: SDG 5.4.1, share of the day spent on unpaid domestic and care work (indicator 3201).
fig_sdg <- function(long) {
  d <- latest_by(long, 3201)
  fl <- flag_notes(d$country, d$year)
  if (is.null(d)) return(NULL)
  d <- d %>% mutate(country = sub(" \\(Plurinational State of\\)", "", country),
                    label = fct_reorder(round_label(country, year), gap))
  ggplot(d, aes(y = label)) +
    geom_segment(aes(x = Men, xend = Women, yend = label), colour = "grey75", linewidth = 1.6) +
    geom_point(aes(x = Men, colour = "Men"), size = 3) + geom_point(aes(x = Women, colour = "Women"), size = 3) +
    scale_colour_manual(values = c(Women = COL_WOMEN, Men = COL_MEN), breaks = c("Women", "Men")) +
    scale_x_continuous(labels = function(x) paste0(x, "%")) +
    labs(title = "Share of the day spent on unpaid domestic and care work, women and men",
         subtitle = "Proportion of the day spent on unpaid domestic and care work, latest round (SDG 5.4.1, indicator 3201)",
         x = "Share of a 24-hour day", y = NULL,
         caption = caption_for(3201, fl)) +
    theme_eclac()
}
