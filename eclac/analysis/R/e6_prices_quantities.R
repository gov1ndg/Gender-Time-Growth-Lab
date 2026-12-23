# E6. Wages and participation, one country at a time. Each panel follows one country year by year:
# women's labour force participation (120, national, 15+) against the average labour income of employed
# women in multiples of the poverty line (2287). Reading rule in PREREG.md.
# Data: eclac/analysis/data/e6_prices_quantities.csv, e6_periods.csv (prep.R).
source(file.path("eclac", "analysis", "R", "_setup.R"))
d <- rd("e6_prices_quantities.csv") %>% arrange(country, year)
per <- rd("e6_periods.csv") %>% filter(period == "Whole period") %>% select(country, reading)
d <- d %>% left_join(per, by = "country") %>%
  mutate(panel = paste0(short(country), ifelse(time_use_country, "", " (no time-use data)"), "\n", reading))
ends <- d %>% group_by(panel) %>% filter(year %in% c(min(year), max(year))) %>% ungroup()
p <- ggplot(d, aes(lfp_w, inc_w)) +
  geom_path(colour = gl$muted, linewidth = 0.5) +
  geom_point(aes(colour = year), size = 1.4) +
  geom_text(data = ends, aes(label = year), size = lab_sz * 0.7, colour = gl$ink_2, vjust = -0.8) +
  facet_wrap(~ panel, ncol = 6, scales = "free") +
  scale_x_continuous(expand = expansion(mult = 0.12)) + scale_y_continuous(expand = expansion(mult = c(0.08, 0.18))) +
  coord_cartesian(clip = "off") +
  scale_colour_gradient(low = gl$highlight_light, high = gl$highlight_dark, guide = "none") +
  labs(x = "Women's labour force participation, % of women 15+", y = "Employed women's labour income,\nmultiples of the poverty line") +
  theme_gl(10) + theme(strip.text = element_text(size = 7.5))
save_fig(p, "e6_prices_quantities.png", w = 12, h = 7.2)
