# E2. For each pair of comparable rounds of total working time (2503): the change in women's unpaid and
# paid hours a week between the two rounds, from the same survey.
# Data: eclac/analysis/data/e2_paid_unpaid_change.csv (prep.R).
source(file.path("eclac", "analysis", "R", "_setup.R"))
d <- rd("e2_paid_unpaid_change.csv") %>%
  mutate(lab = paste0(country, "  ", y0, "\u2013", substr(y1, 3, 4)), lab = reorder(lab, -d_unpaid_w))
l <- d %>% select(lab, `Unpaid domestic and care work` = d_unpaid_w, `Paid work` = d_paid_w) %>%
  pivot_longer(-lab, names_to = "kind", values_to = "chg") %>%
  mutate(kind = factor(kind, levels = c("Paid work", "Unpaid domestic and care work")))
p <- ggplot(l, aes(chg, lab, fill = kind)) +
  geom_col(position = position_dodge(width = 0.8), width = 0.72) +
  zero_line("x") +
  geom_text(aes(label = sprintf("%+.1f", chg), hjust = ifelse(chg >= 0, -0.2, 1.2)),
            position = position_dodge(width = 0.8), size = lab_sz * 0.9, colour = gl$ink_2) +
  scale_fill_manual(values = c(`Unpaid domestic and care work` = gl$muted, `Paid work` = COL_W), breaks = c("Unpaid domestic and care work", "Paid work")) +
  scale_x_continuous(limits = c(-8.5, 7.5), breaks = seq(-8, 6, 2)) +
  labs(x = "Change in women's hours a week between the two rounds (people who did any work)", y = NULL) +
  theme_gl() + theme(panel.grid.major.y = element_blank())
save_fig(p, "e2_paid_unpaid_change.png", w = 10, h = 5.4)
