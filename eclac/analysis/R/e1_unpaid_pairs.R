# E1. Is time released? Women's unpaid domestic and care work in the first and last round of each
# like-for-like pair (same survey, same activities counted). Left: total working time series (2503),
# hours a week among people who did any work. Right: SDG 5.4.1 series (3201), hours a day over everyone 15+.
# Data: eclac/analysis/data/e1_pairs_2503.csv, e1_pairs_sdg.csv (prep.R). Her deck: e14a, e1.
source(file.path("eclac", "analysis", "R", "_setup.R"))
a <- rd("e1_pairs_2503.csv") %>% transmute(country, y0, y1, h0 = unpaid_w0, h1 = unpaid_w1, panel = "Hours a week, people who did any work (2503)")
b <- rd("e1_pairs_sdg.csv") %>% transmute(country, y0, y1, h0, h1, panel = "Hours a day, everyone aged 15+ (SDG 5.4.1, 3201)")
d <- bind_rows(a, b) %>%
  mutate(fell = h1 < h0, lab = paste0(country, ifelse(country == "Guatemala" & y1 == 2022, "\u2020", ""), "  ", y0, " \u2192 ", y1)) %>%
  group_by(panel) %>% mutate(lab = reorder(lab, h1 - h0)) %>% ungroup()
p <- ggplot(d, aes(y = lab)) +
  geom_segment(aes(x = h0, xend = h1, yend = lab, colour = fell), linewidth = 1.1,
               arrow = arrow(length = unit(0.12, "inches"), type = "closed")) +
  geom_point(aes(x = h0), shape = 21, size = 2.8, fill = gl$paper, colour = gl$muted_dark, stroke = 0.8) +
  facet_wrap(~ panel, scales = "free", ncol = 2) +
  scale_colour_manual(values = c(`TRUE` = COL_W, `FALSE` = gl$accent),
                      labels = c(`TRUE` = "Fell", `FALSE` = "Rose"), name = NULL) +
  labs(x = "Women's unpaid domestic and care work: circle, first round; arrowhead, last round", y = NULL) +
  theme_gl() + theme(panel.grid.major.y = element_blank())
save_fig(p, "e1_unpaid_pairs.png", w = 11, h = 4.6)
