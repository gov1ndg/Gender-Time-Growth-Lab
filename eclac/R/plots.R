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

CAPTION_2503 <- paste(
  "Source: ECLAC, CEPALSTAT indicator 2503, from national time-use surveys.",
  "Population aged 15+; averages among people who do paid and/or unpaid work.",
  "Surveys differ across countries and rounds: compare within a country, not across.", sep = "\n")

read_clean <- function(clean_dir = file.path("eclac", "data", "clean")) {
  read_csv(file.path(clean_dir, "timeuse_long.csv"), show_col_types = FALSE,
           col_types = cols(notes_ids = col_character(), .default = col_guess()))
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
    mutate(source = first(source), n_notes = max(n_notes)) %>%
    ungroup() %>%
    select(country, iso3, year, source, n_notes, sex, work, value) %>%
    pivot_wider(names_from = c(work, sex), values_from = value, names_sep = "_") %>%
    mutate(unpaid_gap   = Unpaid_Women - Unpaid_Men,
           paid_gap     = Paid_Women - Paid_Men,
           total_gap    = Total_Women - Total_Men,
           unpaid_ratio = Unpaid_Women / Unpaid_Men,
           women_unpaid_share_of_own_total = Unpaid_Women / Total_Women,
           women_share_of_unpaid = Unpaid_Women / (Unpaid_Women + Unpaid_Men),
           check_women  = Total_Women - (Paid_Women + Unpaid_Women),
           check_men    = Total_Men - (Paid_Men + Unpaid_Men)) %>%
    arrange(country, year)
}

latest_round <- function(w) w %>% group_by(country) %>% slice_max(year, n = 1, with_ties = FALSE) %>% ungroup()

# Figure 1: unpaid hours, women vs men, latest round, sorted by the gap.
fig_unpaid_dumbbell <- function(w) {
  d <- latest_round(w) %>%
    mutate(label = paste0(country, " (", year, ")"),
           label = fct_reorder(label, unpaid_gap))
  ggplot(d, aes(y = label)) +
    geom_segment(aes(x = Unpaid_Men, xend = Unpaid_Women, yend = label), colour = "grey75", linewidth = 1.6) +
    geom_point(aes(x = Unpaid_Men, colour = "Men"), size = 3) +
    geom_point(aes(x = Unpaid_Women, colour = "Women"), size = 3) +
    geom_text(aes(x = Unpaid_Women, label = sprintf("+%.0f h", unpaid_gap)), hjust = -0.35, size = 3, colour = "grey30") +
    scale_colour_manual(values = c(Women = COL_WOMEN, Men = COL_MEN), breaks = c("Women", "Men")) +
    scale_x_continuous(expand = expansion(mult = c(0.02, 0.15))) +
    labs(title = "Women do far more unpaid work than men, in every country",
         subtitle = "Unpaid domestic and care work, average hours per week, latest survey round. Label: women minus men",
         x = "Hours per week", y = NULL, caption = CAPTION_2503) +
    theme_eclac()
}

# Figure 2: paid + unpaid = total, by sex, latest round.
fig_total_stack <- function(w) {
  d <- latest_round(w) %>%
    mutate(country = fct_reorder(paste0(country, " (", year, ")"), total_gap)) %>%
    select(country, Paid_Women, Unpaid_Women, Paid_Men, Unpaid_Men, Total_Women, Total_Men) %>%
    pivot_longer(c(Paid_Women, Unpaid_Women, Paid_Men, Unpaid_Men), names_to = c("work", "sex"), names_sep = "_") %>%
    mutate(work = factor(work, levels = c("Unpaid", "Paid")), sex = factor(sex, levels = c("Men", "Women")))
  ggplot(d, aes(x = value, y = sex, fill = work)) +
    geom_col(width = 0.75) +
    facet_grid(country ~ ., switch = "y") +
    scale_fill_manual(values = c(Paid = COL_PAID, Unpaid = COL_UNPAID), breaks = c("Paid", "Unpaid")) +
    labs(title = "Men's longer paid hours and women's longer unpaid hours roughly cancel out",
         subtitle = "Total working time split into paid and unpaid hours, average hours per week, latest round",
         x = "Hours per week", y = NULL, caption = CAPTION_2503) +
    theme_eclac(10) +
    theme(strip.text.y.left = element_text(angle = 0, hjust = 1), strip.placement = "outside",
          panel.spacing.y = unit(0.15, "lines"), axis.text.y = element_text(size = 7))
}

# Figure 3: the trade-off. Women's unpaid against paid hours, every country-round.
fig_tradeoff <- function(w) {
  d <- w %>% arrange(country, year)
  lab <- latest_round(w)
  ggplot(d, aes(x = Paid_Women, y = Unpaid_Women)) +
    geom_path(aes(group = country), colour = "grey70", arrow = arrow(length = unit(0.12, "cm"), type = "closed")) +
    geom_point(colour = COL_WOMEN, size = 2.4, alpha = 0.85) +
    geom_text(data = lab, aes(label = iso3), size = 2.8, vjust = -0.9, colour = "grey25") +
    labs(title = "Across surveys, women's paid hours say little about their unpaid hours",
         subtitle = "Women's average weekly hours, one point per country-round; lines join a country's rounds\nin time order, label at the latest",
         x = "Paid work, hours per week", y = "Unpaid work, hours per week", caption = CAPTION_2503) +
    theme_eclac() + theme(panel.grid.major.y = element_line(colour = "grey92"))
}

# Figure 4: change over time in the unpaid gap, countries with 2+ rounds.
fig_gap_trend <- function(w) {
  d <- w %>% group_by(country) %>% filter(n_distinct(year) >= 2) %>% ungroup()
  if (!nrow(d)) return(NULL)
  ggplot(d, aes(x = year, y = unpaid_gap)) +
    geom_line(colour = COL_WOMEN) + geom_point(colour = COL_WOMEN, size = 1.8) +
    facet_wrap(~ country) +
    scale_x_continuous(breaks = pretty_breaks(3)) +
    labs(title = "The unpaid-work gap has narrowed in every country with more than one round",
         subtitle = "Women's minus men's unpaid hours per week, countries with two or more survey rounds",
         x = NULL, y = "Gap, hours per week", caption = CAPTION_2503) +
    theme_eclac(10) + theme(panel.grid.major.y = element_line(colour = "grey92"))
}

# Latest year per country for one indicator, women and men side by side for each
# breakdown. Using one year per country keeps every breakdown from the same survey.
latest_by <- function(long, id) {
  d <- long %>% filter(indicator_id == id) %>% mutate(sex = std_sex(sex)) %>% filter(sex %in% c("Women", "Men"))
  if (!nrow(d)) return(NULL)
  other <- setdiff(names(d), c("indicator_id","indicator_name","unit","country","iso3","year","sex","value",
                               "source_id","notes_ids","n_notes","source"))
  other <- other[vapply(other, function(v) any(!is.na(d[[v]])), logical(1))]
  d %>% group_by(country) %>% filter(year == max(year)) %>% ungroup() %>%
    select(indicator_id, indicator_name, unit, country, iso3, year, all_of(other), sex, value) %>%
    pivot_wider(names_from = sex, values_from = value) %>%
    mutate(gap = Women - Men, ratio = Women / Men)
}
sex_gap_table <- latest_by

# Figure 5: unpaid hours by household income quintile (indicator 2646).
fig_quintile <- function(long) {
  d <- latest_by(long, 2646)
  if (is.null(d)) return(NULL)
  d <- d %>% filter(grepl("^Quintile [1-5]$", income_quintile)) %>%
    mutate(q = as.integer(sub("Quintile ", "", income_quintile)), country = paste0(country, " (", year, ")")) %>%
    pivot_longer(c(Women, Men), names_to = "sex") %>% mutate(sex = factor(sex, c("Women", "Men")))
  ggplot(d, aes(q, value, colour = sex)) + geom_line(linewidth = 0.9) + geom_point(size = 1.4) +
    facet_wrap(~ country, ncol = 4) +
    scale_colour_manual(values = c(Women = COL_WOMEN, Men = COL_MEN)) +
    scale_x_continuous(breaks = 1:5, labels = paste0("Q", 1:5)) +
    labs(title = "Women's unpaid hours fall steeply with household income; men's mostly far less",
         subtitle = "Unpaid work, average hours per week, by household per-capita income quintile (Q1 poorest, Q5 richest),\nlatest round (ECLAC indicator 2646)",
         x = NULL, y = "Hours per week", caption = sub("indicator 2503", "indicator 2646", CAPTION_2503)) +
    theme_eclac(9) + theme(panel.grid.major.y = element_line(colour = "grey92"), axis.text.x = element_text(size = 6.5))
}

# Figure 6: unpaid hours by presence of children (indicator 2648).
fig_children <- function(long) {
  d <- latest_by(long, 2648)
  if (is.null(d)) return(NULL)
  d <- d %>% rename(group = presence_of_children_in_the_household) %>%
    mutate(group = recode(group, "Households without children" = "No children",
                          "Households with children under 15 years old" = "Children under 15",
                          "Households with children under 5 years old" = "Children under 5"),
           group = factor(group, c("No children", "Children under 15", "Children under 5")),
           country = paste0(country, " (", year, ")")) %>%
    pivot_longer(c(Women, Men), names_to = "sex") %>% mutate(sex = factor(sex, c("Women", "Men")))
  ord <- d %>% filter(sex == "Women", group == "Children under 5") %>% arrange(value) %>% pull(country)
  ggplot(d, aes(value, factor(country, ord), colour = sex, shape = group)) +
    geom_line(aes(group = interaction(country, sex)), colour = "grey80") +
    geom_point(size = 2.2) +
    scale_colour_manual(values = c(Women = COL_WOMEN, Men = COL_MEN)) +
    scale_shape_manual(values = c(1, 17, 16)) +
    labs(title = "Young children add far more to women's unpaid hours than to men's",
         subtitle = "Unpaid work, average hours per week, by children in the household, latest round (ECLAC indicator 2648)",
         x = "Hours per week", y = NULL, caption = sub("indicator 2503", "indicator 2648", CAPTION_2503)) +
    theme_eclac(10) + guides(colour = guide_legend(order = 1), shape = guide_legend(order = 2))
}

# Figure 7: unpaid hours by labour market status (indicator 2685), employed vs homemakers.
fig_status <- function(long) {
  d <- latest_by(long, 2685)
  if (is.null(d)) return(NULL)
  d <- d %>% filter(activity_situation %in% c("Employed", "Full-time homemaker")) %>%
    transmute(country = paste0(country, " (", year, ")"),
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
    labs(title = "Employed women do less unpaid work than homemakers, and far more than employed men",
         subtitle = "Unpaid work, average hours per week, by labour market status, latest round (ECLAC indicator 2685)",
         x = "Hours per week", y = NULL, caption = sub("indicator 2503", "indicator 2685", CAPTION_2503)) +
    theme_eclac(10)
}

# Figure 8: SDG 5.4.1, share of the day spent on unpaid domestic and care work (indicator 3201).
fig_sdg <- function(long) {
  d <- latest_by(long, 3201)
  if (is.null(d)) return(NULL)
  d <- d %>% mutate(country = sub(" \\(Plurinational State of\\)", "", country),
                    label = fct_reorder(paste0(country, " (", year, ")"), gap))
  ggplot(d, aes(y = label)) +
    geom_segment(aes(x = Men, xend = Women, yend = label), colour = "grey75", linewidth = 1.6) +
    geom_point(aes(x = Men, colour = "Men"), size = 3) + geom_point(aes(x = Women, colour = "Women"), size = 3) +
    scale_colour_manual(values = c(Women = COL_WOMEN, Men = COL_MEN), breaks = c("Women", "Men")) +
    scale_x_continuous(labels = function(x) paste0(x, "%")) +
    labs(title = "The SDG measure tells the same story in share-of-the-day terms",
         subtitle = "Proportion of the day spent on unpaid domestic and care work, latest round (SDG 5.4.1, indicator 3201)",
         x = "Share of a 24-hour day", y = NULL,
         caption = paste("Source: ECLAC, CEPALSTAT indicator 3201, from national time-use surveys.",
                         "Age floors and survey designs differ by country: compare within a country, not across.", sep = "\n")) +
    theme_eclac()
}
