#' Study-level effect sizes
#'
#' @param data a validated trial data frame (see [read_trials()]).
#' @param outcome "binary", "continuous" or "survival".
#' @param measure for binary data "RR" (default) or "OR".
#' @param zero_adj continuity correction added to all four cells of a trial
#'   with a zero cell (trials with zero events in both arms are dropped from
#'   pooling, as in Cochrane practice, but kept for information size).
#' @return the data with columns `yi` (log RR, log OR, MD or log HR), `vi`
#'   (its variance), `info` (participants, or events for survival) and `pooled`
#'   (logical: does the trial contribute to the pooled estimate).
#' @export
effect_sizes <- function(data, outcome = c("binary", "continuous", "survival"),
                         measure = "RR", zero_adj = 0.5) {
  outcome <- match.arg(outcome)
  d <- data
  if (outcome == "binary") {
    eI <- d$eI; nI <- d$nI; eC <- d$eC; nC <- d$nC
    both0 <- eI == 0 & eC == 0
    both_all <- eI == nI & eC == nC
    adj <- (eI == 0 | eC == 0 | eI == nI | eC == nC) & !both0 & !both_all
    eI <- eI + adj * zero_adj; eC <- eC + adj * zero_adj
    nI <- nI + adj * 2 * zero_adj; nC <- nC + adj * 2 * zero_adj
    if (toupper(measure) == "OR") {
      d$yi <- log((eI / (nI - eI)) / (eC / (nC - eC)))
      d$vi <- 1 / eI + 1 / (nI - eI) + 1 / eC + 1 / (nC - eC)
    } else {
      d$yi <- log((eI / nI) / (eC / nC))
      d$vi <- 1 / eI - 1 / nI + 1 / eC - 1 / nC
    }
    d$pooled <- !(both0 | both_all)
    d$info <- d$nI + d$nC
  } else if (outcome == "continuous") {
    d$yi <- d$mI - d$mC
    d$vi <- d$sdI^2 / d$nI + d$sdC^2 / d$nC
    d$pooled <- TRUE
    d$info <- d$nI + d$nC
  } else {
    d$yi <- log(d$hr)
    d$vi <- d$se_loghr^2
    d$pooled <- TRUE
    d$info <- d$events
  }
  d
}

#' Inverse-variance meta-analysis (fixed effect and DerSimonian-Laird)
#'
#' @param yi,vi effect estimates and variances.
#' @param method "DL" (DerSimonian-Laird, default) or "REML".
#' @param hksj apply the Hartung-Knapp-Sidik-Jonkman adjustment to the
#'   random-effects standard error (reported separately; TSA uses the
#'   unadjusted statistic as in the Copenhagen Trial Unit software).
#' @return list with fixed and random estimates, standard errors, Z-values,
#'   tau2, I2, D2, Q and k.
#' @export
pool_iv <- function(yi, vi, method = c("DL", "REML"), hksj = FALSE) {
  method <- match.arg(method)
  ok <- is.finite(yi) & is.finite(vi) & vi > 0
  yi <- yi[ok]; vi <- vi[ok]
  k <- length(yi)
  if (k == 0) {
    return(list(k = 0, est_fixed = NA, se_fixed = NA, z_fixed = NA,
                est_random = NA, se_random = NA, z_random = NA,
                tau2 = NA, I2 = NA, D2 = NA, Q = NA, p_Q = NA))
  }
  w <- 1 / vi
  est_f <- sum(w * yi) / sum(w)
  se_f <- sqrt(1 / sum(w))
  Q <- sum(w * (yi - est_f)^2)
  tau2 <- 0
  if (k > 1) {
    if (method == "DL") {
      C <- sum(w) - sum(w^2) / sum(w)
      tau2 <- max(0, (Q - (k - 1)) / C)
    } else {
      tau2 <- .reml_tau2(yi, vi)
    }
  }
  wr <- 1 / (vi + tau2)
  est_r <- sum(wr * yi) / sum(wr)
  se_r <- sqrt(1 / sum(wr))
  if (hksj && k > 1) {
    q <- sum(wr * (yi - est_r)^2) / (k - 1)
    se_r <- se_r * sqrt(max(1, q))
  }
  I2 <- if (k > 1 && Q > 0) max(0, (Q - (k - 1)) / Q) else 0
  D2 <- if (tau2 > 0) 1 - se_f^2 / (1 / sum(wr)) else 0
  list(k = k, est_fixed = est_f, se_fixed = se_f, z_fixed = est_f / se_f,
       est_random = est_r, se_random = se_r, z_random = est_r / se_r,
       tau2 = tau2, I2 = I2, D2 = D2, Q = Q,
       p_Q = if (k > 1) stats::pchisq(Q, k - 1, lower.tail = FALSE) else NA)
}

.reml_tau2 <- function(yi, vi) {
  nll <- function(t2) {
    w <- 1 / (vi + t2)
    mu <- sum(w * yi) / sum(w)
    0.5 * (sum(log(vi + t2)) + log(sum(w)) + sum(w * (yi - mu)^2))
  }
  up <- max(10 * stats::var(yi), 1e-4)
  stats::optimize(nll, c(0, up))$minimum
}

#' Cumulative meta-analysis in chronological order
#'
#' @param es output of [effect_sizes()], ordered by `year` (and `order` if
#'   given).
#' @inheritParams pool_iv
#' @return data frame with one row per look: cumulative information, pooled
#'   estimates and Z-values.
#' @export
cumulative_meta <- function(es, method = "DL") {
  K <- nrow(es)
  rows <- lapply(seq_len(K), function(k) {
    s <- es[seq_len(k), , drop = FALSE]
    p <- pool_iv(s$yi[s$pooled], s$vi[s$pooled], method = method)
    data.frame(
      look = k, study = es$study[k], year = es$year[k],
      info = sum(s$info), k_pooled = p$k,
      est_fixed = p$est_fixed, se_fixed = p$se_fixed, z_fixed = p$z_fixed,
      est_random = p$est_random, se_random = p$se_random, z_random = p$z_random,
      tau2 = p$tau2, I2 = p$I2, D2 = p$D2,
      stringsAsFactors = FALSE
    )
  })
  do.call(rbind, rows)
}
