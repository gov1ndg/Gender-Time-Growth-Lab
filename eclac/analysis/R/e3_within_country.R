# E3. Within one country: women's paid and unpaid hours a week by household income quintile, latest
# round of total working time by quintile (2591). Each panel is one survey; read across quintiles, not
# across panels. Data: eclac/analysis/data/e3_quintile.csv (prep.R). Her deck: e5 (Kenya's counties).
source(file.path("eclac", "analysis", "R", "_setup.R"))
d <- rd("e3_quintile.csv") %>% filter(sex == "Women") %>%
  mutate(kind = ifelse(work == "Paid", "Paid work", "Unpaid domestic and care work"),
         country = paste0(country, " (", year, ifelse(country == "Guatemala" & year == 2022, "\u2020", ""), ")"))
p <- ggplot(d, aes(q, value, colour = kind)) +
  geom_line(linewidth = 1) + geom_point(size = 1.6) +
  facet_wrap(~ country, ncol = 5) +
  scale_colour_manual(values = c(`Paid work` = COL_W, `Unpaid domestic and care work` = gl$muted_dark)) +
  scale_x_continuous(breaks = 1:5, labels = paste0("Q", 1:5)) +
  scale_y_continuous(limits = c(0, NA)) +
  labs(x = "Household income quintile, Q1 poorest to Q5 richest", y = "Women's hours a week") +
  theme_gl(11) + theme(axis.text.x = element_text(size = 7.5))
save_fig(p, "e3_within_country.png", w = 11, h = 6.6)
