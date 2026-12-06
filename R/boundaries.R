#' Alpha- and beta-spending boundaries for trial sequential analysis
#'
#' Group-sequential boundaries are computed with the Lan-DeMets alpha-spending
#' approach and exact recursive numerical integration of the joint
#' distribution of the cumulative Z-statistics (Armitage, McPherson & Rowe;
#' Jennison & Turnbull, ch. 19). The cumulative score S_k = Z_k * sqrt(t_k) is a
#' Brownian motion with drift theta in information time t, so its increments
#' are independent N(theta * dt, dt).
#'
#' @name boundaries
NULL

#' Spending functions
#'
#' @param t information fraction(s) in (0, 1].
#' @param err total error to spend (alpha for efficacy, beta for futility).
#' @param type one of "OBF" (Lan-DeMets O'Brien-Fleming type) or "Pocock"
#'   (Lan-DeMets Pocock type).
#' @param side 1 or 2; the error is split equally between the two tails when
#'   `side = 2`.
#' @return cumulative error spent at `t`.
#' @export
spend <- function(t, err, type = c("OBF", "Pocock"), side = 2) {
  type <- match.arg(type)
  t <- pmin(pmax(t, 0), 1)
  out <- switch(type,
    OBF = {
      # per-tail Lan-DeMets O'Brien-Fleming function (as in gsDesign::sfLDOF
      # and RTSA "esOF"): a(t) = 2 - 2 * Phi(z_{1 - a/2} / sqrt(t)), a = err/side
      a <- err / side
      z <- stats::qnorm(1 - a / 2)
      side * 2 * (1 - stats::pnorm(z / sqrt(t)))
    },
    Pocock = err * log(1 + (exp(1) - 1) * t)
  )
  out[t <= 0] <- 0
  out
}

# Gauss-Legendre style integration on an equally spaced grid (Simpson weights).
.simpson_w <- function(n, h) {
  if (n %% 2 == 0) n <- n + 1
  w <- rep(c(2, 4), length.out = n)
  w[1] <- 1
  w[n] <- 1
  w * h / 3
}

.grid <- function(a, b, n = 401) {
  if (n %% 2 == 0) n <- n + 1
  x <- seq(a, b, length.out = n)
  list(x = x, w = .simpson_w(n, (b - a) / (n - 1)))
}

# Propagate the (sub)density of S over a grid to a new look.
.propagate <- function(g_prev, f_prev, x_new, dt, theta) {
  sd <- sqrt(dt)
  k <- outer(x_new, g_prev$x, function(x, s) stats::dnorm((x - s - theta * dt) / sd) / sd)
  as.vector(k %*% (f_prev * g_prev$w))
}

# P(S_k >= c | continuing) and P(S_k <= -c | continuing) from previous density.
.tail_probs <- function(g_prev, f_prev, up, lo, dt, theta) {
  sd <- sqrt(dt)
  m <- g_prev$x + theta * dt
  pu <- sum(f_prev * g_prev$w * stats::pnorm((m - up) / sd))
  pl <- sum(f_prev * g_prev$w * stats::pnorm((lo - m) / sd))
  c(up = pu, lo = pl)
}

#' Efficacy (alpha-spending) boundaries at given information fractions
#'
#' @param t increasing information fractions (> 0). Values above 1 are allowed
#'   (information beyond the required information size); the alpha spent is
#'   then the full alpha.
#' @param alpha overall type I error.
#' @param side 2 (symmetric benefit/harm boundaries) or 1 (benefit only).
#' @param type spending function, see [spend()].
#' @param cap largest absolute boundary value reported (default 8; boundaries
#'   at very small information fractions are effectively infinite).
#' @param n_grid grid points for the numerical integration.
#' @return numeric vector of Z-scale boundaries (upper; the lower boundary is
#'   its negative when `side = 2`).
#' @export
alpha_boundaries <- function(t, alpha = 0.05, side = 2, type = "OBF",
                             cap = 8, n_grid = 401) {
  stopifnot(all(t > 0), !is.unsorted(t, strictly = TRUE))
  a_cum <- spend(pmin(t, 1), alpha, type, side = side)
  a_inc <- diff(c(0, a_cum))
  K <- length(t)
  u <- numeric(K)
  g <- NULL
  f <- NULL
  t_prev <- 0
  for (k in seq_len(K)) {
    dt <- t[k] - t_prev
    if (k == 1) {
      target <- a_inc[1] / side
      u[1] <- if (target <= 1e-15) cap else min(stats::qnorm(1 - target), cap)
    } else {
      fun <- function(z) {
        c_s <- z * sqrt(t[k])
        p <- .tail_probs(g, f, c_s, if (side == 2) -c_s else -Inf, dt, 0)
        sum(p) - a_inc[k]
      }
      if (a_inc[k] <= 1e-15 || fun(cap) > 0) {
        u[k] <- cap
      } else {
        u[k] <- stats::uniroot(fun, c(0, cap), tol = 1e-10)$root
      }
    }
    # density of S on the continuation region at look k
    hi <- u[k] * sqrt(t[k])
    lo <- if (side == 2) -hi else -max(8, hi) * sqrt(t[k]) - 4 * sqrt(t[k])
    g_new <- .grid(lo, hi, n_grid)
    f_new <- if (k == 1) {
      stats::dnorm(g_new$x / sqrt(dt)) / sqrt(dt)
    } else {
      .propagate(g, f, g_new$x, dt, 0)
    }
    g <- g_new
    f <- f_new
    t_prev <- t[k]
  }
  u
}

#' Non-binding futility (beta-spending) boundaries
#'
#' Futility boundaries are computed under the alternative hypothesis with a
#' drift `theta`; `theta` is found so that the futility and efficacy boundaries
#' meet at the last look (t = 1), which also gives the inflation factor for the
#' required information size of a sequential design.
#'
#' @inheritParams alpha_boundaries
#' @param beta overall type II error.
#' @param upper efficacy boundaries from [alpha_boundaries()] at the same `t`.
#' @return list with `lower` (futility boundary on the Z scale, `NA` where it is
#'   below zero, i.e. no futility region yet), `theta` (drift at t = 1) and
#'   `inflation` (theta^2 / (z_{1-alpha/side} + z_{1-beta})^2).
#' @export
beta_boundaries <- function(t, upper, alpha = 0.05, beta = 0.2, side = 2,
                            type = "OBF", n_grid = 401) {
  stopifnot(length(t) == length(upper), max(t) >= 1 - 1e-8)
  b_cum <- spend(pmin(t, 1), beta, type, side = 1)
  b_inc <- diff(c(0, b_cum))
  K <- length(t)
  run <- function(theta) {
    l <- numeric(K)
    g <- NULL
    f <- NULL
    t_prev <- 0
    for (k in seq_len(K)) {
      dt <- t[k] - t_prev
      hi <- upper[k] * sqrt(t[k])
      if (k == 1) {
        l[1] <- stats::qnorm(b_inc[1], mean = theta * sqrt(t[1]))
      } else {
        fun <- function(z) {
          p <- .tail_probs(g, f, Inf, z * sqrt(t[k]), dt, theta)
          p[["lo"]] - b_inc[k]
        }
        lo_r <- -10
        hi_r <- if (t[k] >= 1 - 1e-8) upper[k] + 6 else upper[k]
        l[k] <- if (b_inc[k] <= 1e-15 || fun(lo_r) > 0) {
          lo_r
        } else if (fun(hi_r) < 0) {
          hi_r
        } else {
          stats::uniroot(fun, c(lo_r, hi_r), tol = 1e-10)$root
        }
      }
      lo_s <- max(l[k], -10) * sqrt(t[k])
      if (lo_s >= hi) lo_s <- hi - 1e-6
      g_new <- .grid(lo_s, hi, n_grid)
      f_new <- if (k == 1) {
        stats::dnorm((g_new$x - theta * dt) / sqrt(dt)) / sqrt(dt)
      } else {
        .propagate(g, f, g_new$x, dt, theta)
      }
      g <- g_new
      f <- f_new
      t_prev <- t[k]
    }
    l
  }
  delta0 <- stats::qnorm(1 - alpha / side) + stats::qnorm(1 - beta)
  k_last <- which.max(t >= 1 - 1e-8)
  target <- function(theta) run(theta)[k_last] - upper[k_last]
  theta <- tryCatch(
    stats::uniroot(target, c(delta0 * 0.8, delta0 * 2), tol = 1e-8)$root,
    error = function(e) delta0
  )
  l <- run(theta)
  l[l <= 0] <- NA_real_
  l[seq_along(l) > k_last] <- NA_real_
  list(lower = l, theta = theta, inflation = (theta / delta0)^2)
}

#' Required information size (RIS)
#'
#' Classical fixed-sample information size, optionally inflated for
#' heterogeneity with diversity D^2 (Wetterslev et al. 2009): RIS_adj = RIS /
#' (1 - D^2).
#'
#' @param outcome "binary" (risk ratio; participants), "continuous" (mean
#'   difference; participants) or "survival" (hazard ratio; events).
#' @param alpha,beta type I and type II error.
#' @param side 1 or 2 (two-sided).
#' @param pc control-group event proportion (binary).
#' @param rrr anticipated relative risk reduction (binary) e.g. 0.2.
#' @param mean_diff,sd anticipated mean difference and its standard deviation
#'   (continuous).
#' @param hr anticipated hazard ratio (survival); RIS is then a number of
#'   events (Schoenfeld).
#' @param d2 diversity D^2 in [0, 1).
#' @return a single number: participants (binary, continuous) or events
#'   (survival).
#' @export
required_information_size <- function(outcome = c("binary", "continuous", "survival"),
                                      alpha = 0.05, beta = 0.2, side = 2,
                                      pc = NULL, rrr = NULL,
                                      mean_diff = NULL, sd = NULL,
                                      hr = NULL, d2 = 0) {
  outcome <- match.arg(outcome)
  if (d2 < 0 || d2 >= 1) stop("d2 must be in [0, 1)")
  z <- stats::qnorm(1 - alpha / side) + stats::qnorm(1 - beta)
  n <- switch(outcome,
    binary = {
      if (is.null(pc) || is.null(rrr)) stop("binary RIS needs pc and rrr")
      if (pc <= 0 || pc >= 1) stop("pc must be a proportion in (0, 1)")
      if (rrr <= 0 || rrr >= 1) stop("rrr must be in (0, 1)")
      pe <- pc * (1 - rrr)
      pbar <- (pc + pe) / 2
      4 * z^2 * pbar * (1 - pbar) / (pc - pe)^2
    },
    continuous = {
      if (is.null(mean_diff) || is.null(sd)) stop("continuous RIS needs mean_diff and sd")
      4 * z^2 * sd^2 / mean_diff^2
    },
    survival = {
      if (is.null(hr)) stop("survival RIS needs hr")
      if (hr <= 0 || hr == 1) stop("hr must be positive and not 1")
      4 * z^2 / log(hr)^2
    }
  )
  n / (1 - d2)
}
