# E9. Children: employed women's hours in their main job with and without children under 6 (2323,
# national), next to women's unpaid hours with and without children under 5 (2648, ages 20 to 44).
# Latest year of each series; the two can come from different surveys and years.
# Data: eclac/analysis/data/e9_children.csv (prep.R).
source(file.path("eclac", "analysis", "R", "_setup.R"))
d <- rd("e9_children.csv") %>% mutate(country = short(country),
  kids = ifelse(group == "No children", "No children", "Young children"))
w <- d %>% select(country, measure, kids, value) %>% pivot_wider(names_from = kids, values_from = value)
ord <- w %>% filter(grepl("unpaid", measure)) %>% arrange(`Young children` - `No children`) %>% pull(country)
w <- w %>% mutate(country = factor(country, levels = unique(c(ord, sort(setdiff(w$country, ord))))))
p <- ggplot(w, aes(y = country)) +
  geom_segment(aes(x = `No children`, xend = `Young children`, yend = country), colour = gl$muted, linewidth = 1) +
  geom_point(aes(x = `No children`, shape = "No children"), size = 2.6, fill = gl$paper, colour = gl$muted_dark, stroke = 0.8) +
  geom_point(aes(x = `Young children`, shape = "Young children in the household"), size = 2.8, colour = COL_W) +
  facet_wrap(~ measure, scales = "free_x") +
  scale_shape_manual(values = c(`No children` = 21, `Young children in the household` = 16)) +
  labs(x = "Hours a week", y = NULL) + theme_gl() + theme(panel.grid.major.y = element_blank())
save_fig(p, "e9_children.png", w = 11, h = 5.6)
