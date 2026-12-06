#' Default settings for a trial sequential analysis
#'
#' @return a named list; see the configuration reference in `docs/config.md`.
#' @export
tsa_defaults <- function() {
  list(
    outcome = "binary",
    measure = "RR",
    model = "random",          # "random" (DerSimonian-Laird) or "fixed"
    tau_method = "DL",
    alpha = 0.05,
    beta = 0.2,
    side = 2,
    spending = "OBF",          # "OBF" or "Pocock"
    futility = TRUE,           # non-binding beta-spending futility boundaries
    lower_is_better = TRUE,    # binary/survival: RR/HR < 1 favours intervention
    anticipated = list(
      rrr = 0.2,               # binary: relative risk reduction, or "low_bias"
      pc = "observed",         # binary: control event proportion or "observed"
      hr = 0.8,                # survival
      mean_diff = NULL,        # continuous
      sd = "observed"          # continuous
    ),
    d2 = "observed",           # diversity: "observed" or a number in [0, 1)
    zero_adj = 0.5,
    cap = 8
  )
}

.merge <- function(a, b) {
  for (n in names(b)) {
    if (is.list(a[[n]]) && is.list(b[[n]])) a[[n]] <- .merge(a[[n]], b[[n]]) else a[n] <- list(b[[n]])
  }
  a
}

#' Run a trial sequential analysis
#'
#' @param data trial data (path or data frame) for [read_trials()].
#' @param settings list overriding [tsa_defaults()].
#' @return an object of class `tsa` (a list) with the cumulative analysis,
#'   boundaries, required information size, conclusion and the settings used.
#' @examples
#' d <- read_trials(system.file("extdata", "example_binary.csv",
#'                              package = "tsaskill"), "binary")
#' fit <- run_tsa(d, list(outcome = "binary", anticipated = list(rrr = 0.25)))
#' fit$conclusion$text
#' @export
run_tsa <- function(data, settings = list()) {
  s <- .merge(tsa_defaults(), settings)
  outcome <- match.arg(s$outcome, c("binary", "continuous", "survival"))
  d <- if (is.data.frame(data) && !is.null(attr(data, "validation"))) data else read_trials(data, outcome)
  es <- effect_sizes(d, outcome, measure = s$measure, zero_adj = s$zero_adj)
  if (sum(es$pooled) < 1) stop("No trial contributes to the pooled estimate.")
  cum <- cumulative_meta(es, method = s$tau_method)
  final <- pool_iv(es$yi[es$pooled], es$vi[es$pooled], method = s$tau_method)
  sign <- if (isTRUE(s$lower_is_better)) -1 else 1

  # anticipated intervention effect ---------------------------------------
  a <- s$anticipated
  eff_note <- NULL
  low_bias_est <- NA_real_
  if ("rob" %in% names(es)) {
    lb <- es[es$rob %in% "low" & es$pooled, ]
    if (nrow(lb) >= 1) {
      plb <- pool_iv(lb$yi, lb$vi, method = s$tau_method)
      low_bias_est <- if (s$model == "fixed") plb$est_fixed else plb$est_random
    }
  }
  pc <- NULL; rrr <- NULL; hr <- NULL; md <- NULL; sdv <- NULL
  if (outcome == "binary") {
    pc <- if (identical(a$pc, "observed")) sum(d$eC) / sum(d$nC) else as.numeric(a$pc)
    if (identical(a$rrr, "low_bias")) {
      if (is.na(low_bias_est)) stop("anticipated rrr = 'low_bias' needs a 'rob' column with low-risk trials.")
      rrr <- 1 - exp(low_bias_est)
      eff_note <- "anticipated RRR taken from the pooled estimate of low risk-of-bias trials"
      if (rrr <= 0) stop("Low risk-of-bias trials do not show benefit (RRR <= 0); set rrr explicitly.")
    } else {
      rrr <- as.numeric(a$rrr)
    }
    if (pc <= 0) stop("Control event proportion is zero; set anticipated$pc.")
  } else if (outcome == "survival") {
    hr <- if (identical(a$hr, "low_bias")) exp(low_bias_est) else as.numeric(a$hr)
    if (identical(a$hr, "low_bias")) eff_note <- "anticipated HR taken from low risk-of-bias trials"
  } else {
    md <- if (identical(a$mean_diff, "low_bias")) abs(low_bias_est) else abs(as.numeric(a$mean_diff))
    if (length(md) == 0 || is.na(md)) stop("continuous outcome needs anticipated$mean_diff")
    sdv <- if (is.null(a$sd) || identical(a$sd, "observed")) {
      sqrt((sum((d$nI - 1) * d$sdI^2) + sum((d$nC - 1) * d$sdC^2)) / (sum(d$nI + d$nC) - 2 * nrow(d)))
    } else as.numeric(a$sd)
  }
  d2 <- if (identical(s$d2, "observed")) {
    if (s$model == "fixed") 0 else final$D2
  } else as.numeric(s$d2)
  if (is.na(d2)) d2 <- 0
  d2 <- min(d2, 0.95)
  ris <- required_information_size(outcome, alpha = s$alpha, beta = s$beta,
                                   side = s$side, pc = pc, rrr = rrr,
                                   mean_diff = md, sd = sdv, hr = hr, d2 = d2)

  # looks and boundaries --------------------------------------------------
  t <- cum$info / ris
  z <- sign * (if (s$model == "fixed") cum$z_fixed else cum$z_random)
  est <- if (s$model == "fixed") cum$est_fixed else cum$est_random
  se <- if (s$model == "fixed") cum$se_fixed else cum$se_random
  keep <- is.finite(z) & t > 0
  tt <- unique(c(t[keep & t < 1], 1))
  tt <- tt[order(tt)]
  # merge looks that are numerically identical (no new information)
  tt <- tt[c(TRUE, diff(tt) > 1e-9)]
  ub <- alpha_boundaries(tt, alpha = s$alpha, side = s$side, type = s$spending, cap = s$cap)
  fb <- if (isTRUE(s$futility)) {
    beta_boundaries(tt, ub, alpha = s$alpha, beta = s$beta, side = s$side, type = s$spending)
  } else list(lower = rep(NA_real_, length(tt)), theta = NA, inflation = 1)
  map <- function(v) sapply(t, function(x) if (x >= 1) v[length(v)] else v[which.min(abs(tt - x))])
  cum$t <- t
  cum$z <- z
  cum$upper <- map(ub)
  cum$futility <- map(fb$lower)
  cum$est <- est
  cum$se <- se
  cum$naive_lo <- est - stats::qnorm(1 - s$alpha / 2) * se
  cum$naive_hi <- est + stats::qnorm(1 - s$alpha / 2) * se
  cum$p_naive <- 2 * stats::pnorm(-abs(z))

  # conclusion -------------------------------------------------------------
  conclusion <- .conclude(cum, s)
  last <- cum[nrow(cum), ]
  adj_z <- last$upper
  adj <- c(est = last$est, lo = last$est - adj_z * last$se, hi = last$est + adj_z * last$se)
  ratio <- outcome != "continuous"
  bt <- function(x) if (ratio) exp(x) else x

  structure(list(
    settings = s, outcome = outcome, data = d, es = es, cum = cum,
    design = data.frame(t = tt, upper = ub, futility = fb$lower),
    final = final, ris = ris, d2_used = d2, pc = pc, rrr = rrr, hr = hr,
    mean_diff = md, sd = sdv, effect_note = eff_note, low_bias_est = low_bias_est,
    inflation = fb$inflation,
    info = last$info, t_final = last$t,
    estimate = list(est = bt(adj[["est"]]),
                    naive_lo = bt(last$naive_lo), naive_hi = bt(last$naive_hi),
                    tsa_lo = bt(adj[["lo"]]), tsa_hi = bt(adj[["hi"]]),
                    p_naive = last$p_naive, z = last$z, boundary = last$upper),
    conclusion = conclusion,
    warnings = attr(d, "validation")
  ), class = "tsa")
}

.conclude <- function(cum, s) {
  zc <- stats::qnorm(1 - s$alpha / s$side)
  K <- nrow(cum)
  first <- function(cond) { w <- which(cond); if (length(w)) w[1] else NA_integer_ }
  i_naive <- first(abs(cum$z) >= zc)
  i_benefit <- first(cum$z >= cum$upper)
  i_harm <- if (s$side == 2) first(cum$z <= -cum$upper) else NA_integer_
  i_fut <- first(!is.na(cum$futility) & abs(cum$z) < cum$futility & cum$t < 1)
  i_ris <- first(cum$t >= 1)
  last <- cum[K, ]
  fut_now <- !is.na(last$futility) && abs(last$z) < last$futility && last$t < 1
  status <- if (last$z >= last$upper) "benefit" else if (s$side == 2 && last$z <= -last$upper) "harm" else
    if (fut_now) "futility" else if (last$t >= 1) "ris_reached_no_effect" else
      if (abs(last$z) >= zc) "false_positive_risk" else "inconclusive"
  pct <- sprintf("%.0f%%", 100 * last$t)
  at <- function(i) sprintf("look %d (%s, %.0f%% of the RIS)", i, cum$study[i], 100 * cum$t[i])
  text <- switch(status,
    benefit = sprintf("The cumulative Z-curve crossed the trial sequential monitoring boundary for benefit at %s and remained above it at the final look: the evidence for benefit is firm with respect to random error.", at(i_benefit)),
    harm = sprintf("The cumulative Z-curve crossed the trial sequential monitoring boundary for harm at %s and remained beyond it at the final look.", at(i_harm)),
    futility = sprintf("The cumulative Z-curve lies in the futility region at the final look (first entered at %s): an intervention effect of the anticipated size can be rejected.", at(i_fut)),
    ris_reached_no_effect = sprintf("The required information size was reached (%s accrued) without the cumulative Z-curve lying beyond a monitoring boundary: an intervention effect of the anticipated size is unlikely.", pct),
    false_positive_risk = sprintf("The conventional meta-analysis is statistically significant (|Z| = %.2f), but the cumulative Z-curve has not crossed the monitoring boundary (%.2f) and only %s of the required information size has accrued: the result may be a false positive due to random error.", abs(last$z), last$upper, pct),
    inconclusive = sprintf("Neither the conventional significance threshold nor a monitoring boundary is crossed at the final look, and %s of the required information size has accrued: the evidence is inconclusive and further trials are needed.", pct)
  )
  if (status != "benefit" && !is.na(i_benefit)) {
    text <- paste(text, sprintf("The Z-curve had crossed the benefit boundary at %s but later fell back below it, so the earlier signal did not persist.", at(i_benefit)))
  }
  if (status %in% c("inconclusive", "ris_reached_no_effect", "futility") && !is.na(i_naive)) {
    text <- paste(text, sprintf("A conventional meta-analysis would have declared significance at %s.", at(i_naive)))
  }
  list(status = status, text = text, first_naive = i_naive, first_benefit = i_benefit,
       first_harm = i_harm, first_futility = i_fut, first_ris = i_ris)
}

#' @export
print.tsa <- function(x, ...) {
  e <- x$estimate
  lab <- if (x$outcome == "continuous") "MD" else if (x$outcome == "survival") "HR" else x$settings$measure
  cat("Trial sequential analysis (", x$outcome, ", ", x$settings$model, "-effects)\n", sep = "")
  cat(sprintf("  Trials: %d   Information: %s of RIS %s (%.0f%%)\n", nrow(x$cum),
              format(round(x$info), big.mark = ","), format(round(x$ris), big.mark = ","), 100 * x$t_final))
  cat(sprintf("  Pooled %s %.2f; naive 95%% CI %.2f to %.2f (p = %.3g); TSA-adjusted CI %.2f to %.2f\n",
              lab, e$est, e$naive_lo, e$naive_hi, e$p_naive, e$tsa_lo, e$tsa_hi))
  cat(sprintf("  D2 used: %.0f%%   Final |Z| %.2f vs boundary %.2f\n", 100 * x$d2_used, abs(e$z), e$boundary))
  cat("  Conclusion: ", x$conclusion$text, "\n", sep = "")
  invisible(x)
}
