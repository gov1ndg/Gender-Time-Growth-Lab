# E6. Women's participation and labour income, one country at a time. Each panel follows one country:
# women's labour force participation (120, national, 15+) against the average labour income of employed
# women in multiples of the poverty line (2287). Faint points: each survey year as published. Line:
# 3-year centred averages over neighbouring survey years.
# Data: eclac/analysis/data/e6_prices_quantities.csv (prep.R).
source(file.path("eclac", "analysis", "R", "_setup.R"))
d <- rd("e6_prices_quantities.csv") %>% arrange(country, year) %>%
  mutate(panel = paste0(short(country), ifelse(time_use_country, "", " (no time-use data)")))
sm <- d %>% filter(!is.na(lfp_w_3))
ends <- sm %>% group_by(panel) %>% filter(year %in% c(min(year), max(year))) %>% ungroup()
p <- ggplot(d, aes(lfp_w, inc_w)) +
  geom_point(colour = gl$muted, size = 1, alpha = 0.7) +
  geom_path(data = sm, aes(lfp_w_3, inc_w_3, colour = year), linewidth = 0.9) +
  geom_point(data = ends, aes(lfp_w_3, inc_w_3, colour = year), size = 1.8) +
  geom_text(data = ends, aes(lfp_w_3, inc_w_3, label = year), size = lab_sz * 0.7, colour = gl$ink_2, vjust = -0.9) +
  facet_wrap(~ panel, ncol = 6, scales = "free") +
  scale_colour_gradient(low = gl$highlight_light, high = gl$highlight_dark, guide = "none") +
  scale_x_continuous(expand = expansion(mult = 0.12)) + scale_y_continuous(expand = expansion(mult = c(0.08, 0.18))) +
  coord_cartesian(clip = "off") +
  labs(x = "Women's labour force participation, % of women 15+", y = "Employed women's labour income,\nmultiples of the poverty line") +
  theme_gl(10) + theme(strip.text = element_text(size = 8))
save_fig(p, "e6_prices_quantities.png", w = 12, h = 7)
