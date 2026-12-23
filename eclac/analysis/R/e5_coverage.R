# E5. Coverage: which countries have time-use rounds (2503 or 3201) and which years have both
# women's participation and labour income (120, 2287). Data: eclac/analysis/data/e5_coverage.csv. Her deck: e7.
source(file.path("eclac", "analysis", "R", "_setup.R"))
d <- rd("e5_coverage.csv")
ord <- d %>% count(country, kind) %>% filter(kind == "Time-use round") %>% arrange(n) %>% pull(country)
d <- d %>% mutate(country = factor(country, levels = unique(c(ord, sort(setdiff(unique(d$country), ord))))))
p <- ggplot() +
  geom_tile(data = filter(d, kind == "Participation and income"), aes(year, country),
            fill = gl$muted_light, colour = gl$paper, width = 1, height = 0.85) +
  geom_point(data = filter(d, kind == "Time-use round"), aes(year, country), shape = 21, size = 3,
             fill = COL_W, colour = gl$highlight_dark) +
  scale_x_continuous(breaks = seq(1998, 2026, 4)) +
  labs(x = NULL, y = NULL) + theme_gl() + theme(panel.grid.major.y = element_blank())
save_fig(p, "e5_coverage.png", w = 10, h = 5.8)
