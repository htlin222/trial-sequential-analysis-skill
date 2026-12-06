# Colour-vision-safe palette (Okabe-Ito based). Boundaries keep one hue that no
# data series uses.
.pal <- list(z = "#0072B2", boundary = "#B2182B", futility = "#E69F00",
             ris = "#444444", conv = "#888888", grid = "#EBEBEB",
             sig = "#0072B2", ns = "#333333", trial = "#999999")

#' ggplot2 theme used by every figure of the pipeline
#' @param base_size base font size in points.
#' @export
theme_tsa <- function(base_size = 9) {
  ggplot2::theme_classic(base_size = base_size) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "plain", hjust = 0, size = base_size),
      plot.subtitle = ggplot2::element_text(colour = "#555555", size = base_size - 1),
      plot.caption = ggplot2::element_text(colour = "#555555", hjust = 0, size = base_size - 2),
      axis.text = ggplot2::element_text(size = base_size - 2, colour = "#222222"),
      axis.title = ggplot2::element_text(size = base_size),
      legend.position = "bottom",
      legend.title = ggplot2::element_blank(),
      legend.text = ggplot2::element_text(size = base_size - 1),
      legend.key.width = ggplot2::unit(16, "pt"),
      plot.margin = ggplot2::margin(6, 10, 6, 6)
    )
}

.k_label <- function(x) {
  ifelse(abs(x) >= 1e6, paste0(format(x / 1e6, trim = TRUE), "M"),
         ifelse(abs(x) >= 1e3, paste0(format(x / 1e3, trim = TRUE), "k"), format(x, trim = TRUE)))
}

#' Trial sequential analysis plot
#'
#' Cumulative Z-curve with monitoring boundaries (benefit and harm),
#' non-binding futility wedge, conventional significance lines and the
#' required information size.
#'
#' @param fit a `tsa` object from [run_tsa()].
#' @param label_trials label each look with its trial name.
#' @param title optional title; defaults to the conclusion in short form.
#' @return a ggplot object.
#' @export
plot_tsa <- function(fit, label_trials = TRUE, title = NULL) {
  cum <- fit$cum
  s <- fit$settings
  cap <- s$cap
  info_unit <- if (fit$outcome == "survival") "Cumulative number of events" else "Cumulative number of participants"
  xmax <- max(fit$ris * 1.08, max(cum$info) * 1.05)
  # boundary drawn through the design looks, mapped to the information scale
  des <- fit$design
  des$info <- des$t * fit$ris
  des$upper_c <- pmin(des$upper, cap)
  bnd <- rbind(des[, c("info", "upper_c")],
               if (max(cum$info) > fit$ris) data.frame(info = max(cum$info), upper_c = des$upper[nrow(des)]))
  fut <- des[!is.na(des$futility), c("info", "futility")]
  zc <- stats::qnorm(1 - s$alpha / s$side)
  ylim_hi <- max(cap * 0.75, max(cum$z, na.rm = TRUE) + 1, 5)
  ylim_hi <- min(ylim_hi, cap)
  ylim_lo <- if (s$side == 2) -max(4, -min(cum$z, na.rm = TRUE) + 1) else min(-2, min(cum$z, na.rm = TRUE) - 1)
  pts <- rbind(data.frame(info = 0, z = 0, study = ""), cum[, c("info", "z", "study")])
  ttl <- if (is.null(title)) status_label(fit$conclusion$status) else title
  favour <- c(if (isTRUE(s$lower_is_better)) "Favours intervention" else "Favours intervention",
              "Favours control")

  p <- ggplot2::ggplot() +
    ggplot2::geom_hline(yintercept = 0, colour = "#BBBBBB", linewidth = 0.3) +
    ggplot2::geom_hline(data = data.frame(y = c(zc, if (s$side == 2) -zc)),
                        ggplot2::aes(yintercept = y, colour = "Conventional |Z| = 1.96"),
                        linetype = "22", linewidth = 0.4) +
    ggplot2::geom_vline(xintercept = fit$ris, colour = .pal$ris, linewidth = 0.5) +
    ggplot2::geom_line(data = bnd, ggplot2::aes(info, upper_c, colour = "Monitoring boundary"),
                       linewidth = 0.8) +
    ggplot2::geom_point(data = bnd, ggplot2::aes(info, upper_c), colour = .pal$boundary, size = 1)
  if (s$side == 2) {
    p <- p + ggplot2::geom_line(data = bnd, ggplot2::aes(info, -upper_c), colour = .pal$boundary,
                                linewidth = 0.8) +
      ggplot2::geom_point(data = bnd, ggplot2::aes(info, -upper_c), colour = .pal$boundary, size = 1)
  }
  if (nrow(fut) > 0) {
    p <- p + ggplot2::geom_ribbon(data = fut, ggplot2::aes(info, ymin = if (s$side == 2) -futility else 0,
                                                           ymax = futility),
                                  fill = .pal$futility, alpha = 0.18) +
      ggplot2::geom_line(data = fut, ggplot2::aes(info, futility, colour = "Futility boundary"),
                         linewidth = 0.6, linetype = "42")
    if (s$side == 2) p <- p + ggplot2::geom_line(data = fut, ggplot2::aes(info, -futility),
                                                 colour = .pal$futility, linewidth = 0.6, linetype = "42")
  }
  keys <- c("Cumulative Z-curve", "Monitoring boundary",
            if (nrow(fut) > 0) "Futility boundary", "Conventional |Z| = 1.96")
  lts <- c("Cumulative Z-curve" = "solid", "Monitoring boundary" = "solid",
           "Futility boundary" = "42", "Conventional |Z| = 1.96" = "22")
  p <- p +
    ggplot2::geom_line(data = pts, ggplot2::aes(info, z, colour = "Cumulative Z-curve"), linewidth = 0.9) +
    ggplot2::geom_point(data = pts[-1, ], ggplot2::aes(info, z), shape = 21, fill = "white",
                        colour = .pal$z, size = 1.8, stroke = 0.8)
  cap_txt <- NULL
  if (label_trials && nrow(cum) <= 40) {
    K <- nrow(cum)
    lab <- data.frame(info = cum$info, z = cum$z, n = seq_len(K))
    # choose above/below for each label: keep it away from every reference line
    d <- 0.05 * (ylim_hi - ylim_lo)
    refs <- function(i) c(min(cum$upper[i], cap), if (s$side == 2) -min(cum$upper[i], cap),
                          zc, if (s$side == 2) -zc, 0,
                          if (!is.na(cum$futility[i])) c(cum$futility[i], -cum$futility[i]))
    lab$y <- vapply(seq_len(K), function(i) {
      up <- cum$z[i] + d; dn <- cum$z[i] - d
      if (min(abs(refs(i) - up)) >= min(abs(refs(i) - dn)) || dn < ylim_lo + d) up else dn
    }, numeric(1))
    near_ris <- abs(lab$info - fit$ris) < 0.025 * xmax
    lab$hj <- ifelse(near_ris, ifelse(lab$info < fit$ris, 1.3, -0.3), 0.5)
    keep <- if (K <= 15) rep(TRUE, K) else (lab$n %% 5 == 0 | lab$n == 1 | lab$n == K)
    p <- p + ggplot2::geom_text(data = lab[keep, ], ggplot2::aes(info, y, label = n, hjust = hj),
                                size = 2.2, colour = "#222222", check_overlap = TRUE)
    cap_txt <- if (K <= 15) {
      paste(strwrap(paste(sprintf("%d %s", lab$n, cum$study), collapse = "  \u00b7  "), width = 150),
            collapse = "\n")
    } else sprintf("Looks numbered in order of publication (every fifth labelled); %d trials, see Table 2.", K)
  }
  p <- p +
    ggplot2::annotate("text", x = fit$ris, y = ylim_hi, label = sprintf("RIS = %s", format(round(fit$ris), big.mark = ",")),
                      hjust = 1.05, vjust = 1, size = 2.6, colour = .pal$ris) +
    ggplot2::scale_colour_manual(values = c("Cumulative Z-curve" = .pal$z,
                                            "Monitoring boundary" = .pal$boundary,
                                            "Futility boundary" = .pal$futility,
                                            "Conventional |Z| = 1.96" = .pal$conv),
                                 breaks = keys) +
    ggplot2::guides(colour = ggplot2::guide_legend(override.aes = list(linetype = unname(lts[keys])))) +
    ggplot2::scale_x_continuous(labels = .k_label, expand = ggplot2::expansion(mult = c(0.01, 0.02))) +
    ggplot2::scale_y_continuous(breaks = function(l) {
      st <- if (diff(l) > 14) 4 else 2
      seq(st * ceiling(l[1] / st), st * floor(l[2] / st), by = st)
    }, sec.axis = ggplot2::sec_axis(
      ~ ., breaks = c(ylim_hi * 0.55, if (s$side == 2) ylim_lo * 0.55 else NULL),
      labels = c("Favours\nintervention", if (s$side == 2) "Favours\ncontrol" else NULL))) +
    ggplot2::coord_cartesian(xlim = c(0, xmax), ylim = c(ylim_lo, ylim_hi)) +
    ggplot2::labs(x = info_unit, y = "Cumulative Z-score",
                  title = ttl, caption = cap_txt,
                  subtitle = sprintf("%s-effects; alpha %g, power %g%%, %s; D\u00B2 %.0f%%",
                                     tools::toTitleCase(s$model), s$alpha, 100 * (1 - s$beta),
                                     .effect_text(fit), 100 * fit$d2_used)) +
    theme_tsa() +
    ggplot2::theme(axis.line.y.right = ggplot2::element_blank(),
                   axis.ticks.y.right = ggplot2::element_blank(),
                   axis.text.y.right = ggplot2::element_text(colour = "#555555", hjust = 0,
                                                             lineheight = 0.9))
  p
}

.effect_text <- function(fit) {
  switch(fit$outcome,
    binary = sprintf("RRR %.0f%%, control risk %.1f%%", 100 * fit$rrr, 100 * fit$pc),
    survival = sprintf("HR %.2f", fit$hr),
    continuous = sprintf("MD %.3g (SD %.3g)", fit$mean_diff, fit$sd))
}

.measure_label <- function(fit) {
  switch(fit$outcome, binary = if (toupper(fit$settings$measure) == "OR") "Odds ratio" else "Risk ratio",
         survival = "Hazard ratio", continuous = "Mean difference")
}

#' Forest plot of the included trials
#' @param fit a `tsa` object.
#' @return a ggplot object.
#' @export
plot_forest <- function(fit) {
  es <- fit$es
  ratio <- fit$outcome != "continuous"
  bt <- function(x) if (ratio) exp(x) else x
  z <- stats::qnorm(0.975)
  d <- data.frame(label = es$study, est = bt(es$yi), lo = bt(es$yi - z * sqrt(es$vi)),
                  hi = bt(es$yi + z * sqrt(es$vi)), w = 1 / es$vi, pooled = es$pooled,
                  stringsAsFactors = FALSE)
  w <- ifelse(d$pooled, d$w, NA)
  d$size <- 1 + 3 * sqrt(w / max(w, na.rm = TRUE))
  e <- fit$estimate
  tot <- data.frame(label = sprintf("Pooled, %s effects", fit$settings$model), est = e$est,
                    lo = e$naive_lo, hi = e$naive_hi, w = NA, pooled = TRUE, size = 4)
  adj <- data.frame(label = "TSA-adjusted CI", est = e$est, lo = e$tsa_lo, hi = e$tsa_hi,
                    w = NA, pooled = TRUE, size = 4)
  d$type <- "Trial"; tot$type <- "Pooled"; adj$type <- "TSA-adjusted"
  all <- rbind(d, tot, adj)
  all$y <- rev(seq_len(nrow(all)))
  all$y[all$type != "Trial"] <- all$y[all$type != "Trial"] - 0.5
  all$txt <- sprintf("%.2f [%.2f, %.2f]", all$est, all$lo, all$hi)
  all$txt[!all$pooled] <- "not estimable"
  ref <- if (ratio) 1 else 0
  rng <- range(c(all$lo, all$hi), na.rm = TRUE)
  if (ratio) rng <- c(max(rng[1], 0.05), min(rng[2], 20))
  p <- ggplot2::ggplot(all, ggplot2::aes(y = y)) +
    ggplot2::geom_vline(xintercept = ref, colour = "#888888", linewidth = 0.4) +
    ggplot2::geom_linerange(ggplot2::aes(xmin = pmax(lo, rng[1]), xmax = pmin(hi, rng[2]),
                                         colour = type), linewidth = 0.5,
                            na.rm = TRUE) +
    ggplot2::geom_point(data = all[all$type == "Trial", ], ggplot2::aes(x = est, size = size),
                        shape = 15, colour = "#333333", na.rm = TRUE) +
    ggplot2::geom_point(data = all[all$type != "Trial", ], ggplot2::aes(x = est, colour = type),
                        shape = 18, size = 3.5) +
    ggplot2::scale_size_identity() +
    ggplot2::scale_colour_manual(values = c(Trial = "#333333", Pooled = .pal$z,
                                            `TSA-adjusted` = .pal$boundary), guide = "none") +
    ggplot2::scale_y_continuous(breaks = all$y, labels = all$label,
                                sec.axis = ggplot2::dup_axis(labels = all$txt, name = NULL),
                                expand = ggplot2::expansion(add = 0.7)) +
    ggplot2::labs(x = paste0(.measure_label(fit), " (95% CI)\n", .favour_axis(fit)), y = NULL,
                  title = sprintf("%d trials; heterogeneity I\u00B2 = %.0f%%, \u03C4\u00B2 = %.3f",
                                  nrow(es), 100 * fit$final$I2, fit$final$tau2)) +
    theme_tsa() +
    ggplot2::theme(axis.line.y = ggplot2::element_blank(), axis.ticks.y = ggplot2::element_blank())
  if (ratio) p <- p + ggplot2::scale_x_log10(limits = rng, oob = scales::squish, breaks = .ratio_breaks(rng))
  p
}

#' Cumulative meta-analysis forest plot
#' @param fit a `tsa` object.
#' @return a ggplot object.
#' @export
plot_cumulative <- function(fit) {
  cum <- fit$cum
  ratio <- fit$outcome != "continuous"
  bt <- function(x) if (ratio) exp(x) else x
  d <- data.frame(label = sprintf("+ %s", cum$study), est = bt(cum$est), lo = bt(cum$naive_lo),
                  hi = bt(cum$naive_hi), t = cum$t, stringsAsFactors = FALSE)
  d$y <- rev(seq_len(nrow(d)))
  d$sig <- ifelse(cum$p_naive < fit$settings$alpha, "p < 0.05", "p >= 0.05")
  d$txt <- sprintf("%.2f [%.2f, %.2f]  %3.0f%% RIS", d$est, d$lo, d$hi, 100 * d$t)
  p <- ggplot2::ggplot(d, ggplot2::aes(y = y)) +
    ggplot2::geom_vline(xintercept = if (ratio) 1 else 0, colour = "#888888", linewidth = 0.4) +
    ggplot2::geom_linerange(ggplot2::aes(xmin = lo, xmax = hi, colour = sig), linewidth = 0.6) +
    ggplot2::geom_point(ggplot2::aes(x = est, colour = sig), shape = 15, size = 2) +
    ggplot2::scale_colour_manual(values = c("p < 0.05" = .pal$sig, "p >= 0.05" = "#999999"),
                                 labels = c("p < 0.05" = "Nominally significant (p < 0.05)", "p >= 0.05" = "Not significant")) +
    ggplot2::scale_y_continuous(breaks = d$y, labels = d$label,
                                sec.axis = ggplot2::dup_axis(labels = d$txt, name = NULL),
                                expand = ggplot2::expansion(add = 0.6)) +
    ggplot2::labs(x = paste0("Cumulative pooled ", tolower(.measure_label(fit)), " (95% CI)\n", .favour_axis(fit)), y = NULL,
                  title = "Cumulative meta-analysis in order of publication") +
    theme_tsa() +
    ggplot2::theme(axis.line.y = ggplot2::element_blank(), axis.ticks.y = ggplot2::element_blank())
  if (ratio) p <- p + ggplot2::scale_x_log10(breaks = .ratio_breaks(range(c(d$lo, d$hi), na.rm = TRUE)))
  p
}

#' Sensitivity heat map: conclusion by anticipated effect and D^2
#' @param sens output of [tsa_sensitivity()].
#' @param model which model to show ("random" or "fixed").
#' @return a ggplot object.
#' @export
plot_sensitivity <- function(sens, model = "random") {
  d <- sens[sens$model == model & !is.na(sens$ris), ]
  kind <- .sens_kind(sens, d)
  fmt_eff <- function(v) if (kind == "rrr") sprintf("%.0f%%", 100 * v) else format(signif(v, 3))
  d$effect_lab <- ifelse(d$effect == "low_bias",
                         sprintf("low-bias trials (%s)", vapply(d$effect_used, fmt_eff, "")),
                         vapply(suppressWarnings(as.numeric(d$effect)), fmt_eff, ""))
  d$d2_lab <- ifelse(d$d2 == "observed", sprintf("observed (%.0f%%)", 100 * d$d2_used),
                     sprintf("%.0f%%", 100 * suppressWarnings(as.numeric(d$d2))))
  d$status_lab <- status_label(d$status)
  d$txt <- sprintf("%.0f%%", 100 * d$t)
  cols <- c("Firm evidence of benefit" = "#009E73", "Firm evidence of harm" = "#CC79A7",
            "Futility: anticipated effect rejected" = "#E69F00", "RIS reached, no effect" = "#56B4E9",
            "Significant, but boundary not crossed" = "#D55E00", "Inconclusive" = "#C8C8C8")
  d$effect_lab <- factor(d$effect_lab, levels = unique(d$effect_lab))
  d$d2_lab <- factor(d$d2_lab, levels = unique(d$d2_lab))
  ggplot2::ggplot(d, ggplot2::aes(effect_lab, d2_lab, fill = status_lab)) +
    ggplot2::geom_tile(colour = "white", linewidth = 0.8) +
    ggplot2::geom_text(ggplot2::aes(label = txt), size = 2.4) +
    ggplot2::scale_fill_manual(values = cols, drop = TRUE) +
    ggplot2::labs(x = switch(kind, rrr = "Anticipated relative risk reduction",
                             hr = "Anticipated hazard ratio", "Anticipated effect"),
                  y = "Heterogeneity correction (D\u00B2)",
                  title = "Conclusion under alternative assumptions (cell: % of RIS accrued)") +
    theme_tsa() +
    ggplot2::theme(axis.line = ggplot2::element_blank(), axis.ticks = ggplot2::element_blank()) +
    ggplot2::guides(fill = ggplot2::guide_legend(ncol = 2))
}

.sens_kind <- function(sens, d) {
  k <- attr(sens, "kind")
  if (!is.null(k)) return(k)
  v <- suppressWarnings(as.numeric(d$effect))
  if (all(is.na(v) | v < 1)) if (any(v > 0.5, na.rm = TRUE)) "hr" else "rrr" else "md"
}

#' Save a ggplot in the formats requested
#' @param plot a ggplot.
#' @param file path without extension.
#' @param width,height inches.
#' @param formats any of "png", "pdf", "svg", "tiff".
#' @param dpi resolution for raster formats.
#' @return the written paths, invisibly.
#' @export
save_figure <- function(plot, file, width = 7.2, height = 4.2,
                        formats = c("png", "pdf"), dpi = 400) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  out <- character(0)
  for (f in formats) {
    if (f == "pdf" && !.cairo_ok()) {
      # base pdf() cannot draw Unicode symbols; without cairo (e.g. macOS
      # without XQuartz) write a vector SVG instead
      if (!requireNamespace("svglite", quietly = TRUE)) {
        message("PDF skipped: cairo is not available (install XQuartz on macOS) and svglite is not installed.")
        next
      }
      message("cairo is not available (on macOS install XQuartz): wrote SVG instead of PDF for ", basename(file))
      f <- "svg"
      if ("svg" %in% formats) next
    }
    path <- paste0(file, ".", f)
    dev <- switch(f,
      png = if (requireNamespace("ragg", quietly = TRUE)) ragg::agg_png else "png",
      pdf = grDevices::cairo_pdf,
      svg = if (requireNamespace("svglite", quietly = TRUE)) svglite::svglite else "svg",
      tiff = if (requireNamespace("ragg", quietly = TRUE)) ragg::agg_tiff else "tiff")
    ggplot2::ggsave(path, plot, width = width, height = height, dpi = dpi, device = dev,
                    bg = "white")
    out <- c(out, path)
  }
  invisible(out)
}

.cairo_cache <- new.env()
.cairo_ok <- function() {
  if (is.null(.cairo_cache$ok)) {
    tmp <- tempfile(fileext = ".pdf")
    .cairo_cache$ok <- isTRUE(capabilities("cairo")) && tryCatch({
      suppressWarnings(grDevices::cairo_pdf(tmp))
      grDevices::dev.off()
      file.exists(tmp)
    }, error = function(e) FALSE, warning = function(w) FALSE)
  }
  .cairo_cache$ok
}

.favour_axis <- function(fit) {
  if (isTRUE(fit$settings$lower_is_better)) "\u2190 Favours intervention      Favours control \u2192"
  else "\u2190 Favours control      Favours intervention \u2192"
}

.ratio_breaks <- function(rng) {
  b <- c(0.05, 0.1, 0.2, 0.3, 0.5, 0.7, 1, 1.5, 2, 3, 5, 10, 20)
  b[b >= rng[1] * 0.95 & b <= rng[2] * 1.05]
}
