# Draws assets/banner.png (README header and GitHub social preview, 1280x640).
suppressPackageStartupMessages(library(ggplot2))
t <- seq((2.24 / 7.5)^2, 1, length.out = 200)
z_bound <- function(t) 2.24 / sqrt(t)              # O'Brien-Fleming-shaped boundary
x0 <- 0.47; sx <- 0.50                               # boundary drawn on the right half
bd <- data.frame(x = x0 + sx * t, up = pmin(z_bound(t), 7.5) / 7.5 * 0.42 + 0.5,
                 lo = 0.5 - pmin(z_bound(t), 7.5) / 7.5 * 0.42)
fut <- data.frame(x = x0 + sx * t[t > 0.32], f = ((2.8 * sqrt(t[t > 0.32]) - 0.84 / sqrt(t[t > 0.32])) / 7.5) * 0.42)
looks <- c(0.06, 0.13, 0.22, 0.34, 0.47, 0.6, 0.74, 0.88, 1)
zc <- c(1.1, 2.1, 2.6, 2.3, 2.9, 3.3, 3.6, 4.1, 4.4)
zz <- data.frame(x = c(x0, x0 + sx * looks), y = 0.5 + c(0, zc) / 7.5 * 0.42)
bg <- "#0B1F3A"
p <- ggplot() +
  annotate("rect", xmin = 0, xmax = 1, ymin = 0, ymax = 1, fill = bg) +
  geom_ribbon(data = fut, aes(x, ymin = 0.5 - f, ymax = 0.5 + f), fill = "#E69F00", alpha = 0.35) +
  annotate("segment", x = x0, xend = 0.985, y = 0.5 + c(-1, 1) * 1.96 / 7.5 * 0.42,
           yend = 0.5 + c(-1, 1) * 1.96 / 7.5 * 0.42, colour = "#8FA3BF", linetype = "22", linewidth = 0.5) +
  annotate("segment", x = x0, xend = 0.985, y = 0.5, yend = 0.5, colour = "#3B5375", linewidth = 0.4) +
  geom_line(data = bd, aes(x, up), colour = "#FF5A5F", linewidth = 1.6) +
  geom_line(data = bd, aes(x, lo), colour = "#FF5A5F", linewidth = 1.6) +
  annotate("segment", x = x0 + sx, xend = x0 + sx, y = 0.08, yend = 0.92, colour = "#C9D4E3", linewidth = 0.6) +
  geom_line(data = zz, aes(x, y), colour = "#56B4E9", linewidth = 2.2) +
  geom_point(data = zz[-1, ], aes(x, y), shape = 21, fill = bg, colour = "#56B4E9", size = 3.6, stroke = 1.6) +
  annotate("text", x = 0.05, y = 0.70, label = "Trial Sequential\nAnalysis", hjust = 0, vjust = 0.5,
           colour = "white", size = 17, fontface = "bold", lineheight = 0.9) +
  annotate("text", x = 0.05, y = 0.43, label = "Is your meta-analysis conclusive?", hjust = 0,
           colour = "#56B4E9", size = 7.2) +
  annotate("text", x = 0.05, y = 0.31,
           label = "PubMed → data → boundaries → figures → manuscript",
           hjust = 0, colour = "#C9D4E3", size = 5.4) +
  annotate("text", x = 0.05, y = 0.17, label = "R package + AI agent skill  ·  validated against RTSA",
           hjust = 0, colour = "#8FA3BF", size = 4.6) +
  annotate("text", x = x0 + sx - 0.01, y = 0.93, label = "RIS", hjust = 1, colour = "#C9D4E3", size = 4.6) +
  coord_cartesian(xlim = c(0, 1), ylim = c(0, 1), expand = FALSE) +
  theme_void() + theme(plot.background = element_rect(fill = bg, colour = NA))
dir.create("assets", showWarnings = FALSE)
ggsave("assets/banner.png", p, width = 12.8, height = 6.4, dpi = 100, bg = bg,
       device = if (requireNamespace("ragg", quietly = TRUE)) ragg::agg_png else "png")
