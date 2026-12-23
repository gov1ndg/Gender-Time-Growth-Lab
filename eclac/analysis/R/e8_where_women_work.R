# E8. Where women work: employed women and men by category (136, national), latest year.
# Employees work for firms, government or non-profits; the rest work on their own account, for a
# household, or unpaid in a family business. Data: eclac/analysis/data/e8_category.csv. Her deck: e3.
source(file.path("eclac", "analysis", "R", "_setup.R"))
d <- rd("e8_category.csv") %>% filter(when == "Latest") %>% mutate(country = short(country)) %>%
  mutate(category = recode(category, Self_employed = "Self-employed"),
         category = factor(category, levels = rev(c("Employees", "Employers", "Self-employed", "Domestic service", "Unpaid family workers"))))
ord <- d %>% filter(sex == "Women", category == "Employees") %>% arrange(value) %>% pull(country)
d <- d %>% mutate(country = factor(country, levels = ord), sex = factor(sex, levels = c("Men", "Women")))
p <- ggplot(d, aes(value, sex, fill = category)) +
  geom_col(width = 0.8) +
  facet_grid(country ~ ., switch = "y") +
  scale_fill_manual(values = c(Employees = COL_W, Employers = gl$highlight_light, `Self-employed` = gl$muted,
                               `Domestic service` = gl$accent, `Unpaid family workers` = gl$muted_dark),
                    breaks = c("Employees", "Employers", "Self-employed", "Domestic service", "Unpaid family workers")) +
  scale_x_continuous(expand = c(0, 0), labels = function(x) paste0(x, "%")) +
  labs(x = "Share of employed, latest year", y = NULL) +
  theme_gl(10) + theme(strip.text.y.left = element_text(angle = 0, hjust = 1, face = "plain"),
                       panel.grid.major.y = element_blank(), axis.text.y = element_text(size = 6.5),
                       panel.spacing.y = unit(0.15, "lines"))
save_fig(p, "e8_where_women_work.png", w = 10, h = 8)
