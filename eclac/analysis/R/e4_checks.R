# E4. Checks. Left: ECLAC's own SDG 5.4.1 series (3201) against the UN SDG database version it
# republishes (3830), same country, year and sex, all areas, ages 15+. Right: women's unpaid hours a day,
# latest round, by instrument (stand-alone survey or module in another survey).
# Data: eclac/analysis/data/e4_sdg_vs_un.csv, e4_instrument.csv (prep.R). Her deck: A7, A11.
source(file.path("eclac", "analysis", "R", "_setup.R"))
library(patchwork)
m <- rd("e4_sdg_vs_un.csv")
p1 <- ggplot(m, aes(un, eclac, colour = sex)) +
  geom_abline(slope = 1, intercept = 0, colour = gl$muted, linetype = "dashed") +
  geom_point(size = 2.4, alpha = 0.85) +
  scale_colour_manual(values = c(Women = COL_W, Men = COL_M)) +
  labs(x = "UN SDG database (3830), % of the day", y = "ECLAC (3201), % of the day") + theme_gl()
i <- rd("e4_instrument.csv") %>% filter(sex == "Women") %>%
  mutate(country = short(country), lab = paste0(country, " ", year, ifelse(country == "Guatemala" & year == 2022, "\u2020", ifelse(country == "Cuba" & year == 2016, "*", ""))), lab = reorder(lab, hours_day))
p2 <- ggplot(i, aes(hours_day, lab, fill = instrument)) +
  geom_col(width = 0.7) +
  scale_fill_manual(values = c(`Dedicated time-use survey` = gl$muted, `Module in another survey` = COL_W)) +
  scale_x_continuous(expand = expansion(mult = c(0, 0.05))) +
  labs(x = "Women's unpaid domestic and care work, hours a day", y = NULL) +
  theme_gl() + theme(panel.grid.major.y = element_blank())
save_fig(p1 + p2 + plot_layout(widths = c(1, 1.2)), "e4_checks.png", w = 11, h = 5.4)
