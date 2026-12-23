# E7. Slack: share of urban employed women and men in low-productivity (informal) jobs (252) and the
# urban unemployment rate (119), per country over time. Urban only.
# Data: eclac/analysis/data/e7_slack.csv (prep.R).
source(file.path("eclac", "analysis", "R", "_setup.R"))
d <- rd("e7_slack.csv") %>% filter(measure == "Low-productivity jobs, % of urban employed") %>% mutate(country = short(country))
p <- ggplot(d, aes(year, value, colour = sex)) +
  geom_line(linewidth = 0.8) +
  facet_wrap(~ country, ncol = 6) +
  scale_colour_manual(values = c(Women = COL_W, Men = COL_M)) +
  scale_y_continuous(limits = c(0, 100)) +
  scale_x_continuous(breaks = c(2000, 2010, 2020)) +
  labs(x = NULL, y = "Urban employed in low-productivity jobs, %") + theme_gl(10)
save_fig(p, "e7_slack.png", w = 11, h = 6)
