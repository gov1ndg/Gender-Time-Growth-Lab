# Shared setup for the ECLAC analysis charts. Run each script from the repository root:
#   Rscript eclac/analysis/R/e1_unpaid_pairs.R
# Style follows the Growth Lab deck charts of 11 Dec 2026 (one chart per script, no title or source
# inside the image: the page's heading and source line carry them). The deck's own gl_graph.R was not
# available, so this is a close copy: same layout rules, a neutral palette with one highlight colour.
suppressPackageStartupMessages({ library(ggplot2); library(dplyr); library(tidyr); library(readr); library(scales) })
A_DATA <- file.path("eclac", "analysis", "data")
A_PLOT <- file.path("eclac", "analysis", "plots")
dir.create(A_PLOT, showWarnings = FALSE, recursive = TRUE)
gl <- list(highlight = "#1B6CA8", highlight_dark = "#0B3F66", highlight_light = "#9CC3E0",
           muted = "#A9ADB3", muted_dark = "#6B7078", muted_light = "#E4E6E9",
           ink = "#1F2328", ink_2 = "#3D434B", ink_3 = "#6B7078", paper = "#FFFFFF", grid = "#E9EBEE",
           accent = "#C0504D")
COL_W <- gl$highlight; COL_M <- gl$muted_dark
lab_sz <- 3.6
theme_gl <- function(base = 12) theme_minimal(base_size = base) +
  theme(plot.title = element_blank(), plot.subtitle = element_blank(), plot.caption = element_blank(),
        panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = gl$grid, linewidth = 0.35),
        axis.title = element_text(colour = gl$ink_2, size = rel(0.9)), axis.text = element_text(colour = gl$ink_3),
        legend.position = "top", legend.justification = "left", legend.title = element_blank(),
        strip.text = element_text(colour = gl$ink_2, face = "bold", hjust = 0),
        plot.background = element_rect(fill = gl$paper, colour = NA))
zero_line <- function(axis = "y") if (axis == "y") geom_hline(yintercept = 0, colour = gl$ink_3, linewidth = 0.4) else
  geom_vline(xintercept = 0, colour = gl$ink_3, linewidth = 0.4)
save_fig <- function(p, name, w = 10, h = 5.4) {
  ggsave(file.path(A_PLOT, name), p, width = w, height = h, dpi = 200, bg = "white"); message("saved ", name)
}
short <- function(x) sub(" \\(.*\\)$", "", x)   # "Bolivia (Plurinational State of)" -> "Bolivia"
rd <- function(f) read_csv(file.path(A_DATA, f), show_col_types = FALSE)
