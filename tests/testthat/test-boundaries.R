test_that("spending functions spend exactly alpha at t = 1", {
  expect_equal(spend(1, 0.05, "OBF", side = 2), 0.05)
  expect_equal(spend(1, 0.05, "Pocock", side = 2), 0.05)
  expect_equal(spend(0, 0.05), 0)
  expect_true(all(diff(spend(seq(0.1, 1, 0.1), 0.05)) > 0))
})

test_that("Lan-DeMets O'Brien-Fleming boundaries match published values", {
  # Four equally spaced looks, two-sided alpha 0.05 (Jennison & Turnbull; gsDesign sfLDOF)
  u <- alpha_boundaries(c(0.25, 0.5, 0.75, 1))
  expect_equal(u, c(4.3326, 2.9631, 2.3590, 2.0141), tolerance = 1e-4)
  expect_true(all(diff(u) < 0))
})

test_that("a single look at full information gives the fixed-sample critical value", {
  expect_equal(alpha_boundaries(1), qnorm(0.975), tolerance = 1e-8)
  expect_equal(alpha_boundaries(1, alpha = 0.01), qnorm(0.995), tolerance = 1e-8)
})

test_that("boundaries agree with RTSA at irregular information fractions", {
  skip_if_not_installed("RTSA")
  for (t in list(c(0.25, 0.5, 0.75, 1), c(0.1, 0.35, 0.6, 0.8, 1), c(0.18, 0.22, 0.24, 1),
                 c(0.05, 0.4, 0.95, 1))) {
    mine <- alpha_boundaries(t)
    r <- RTSA::boundaries(timing = t, alpha = 0.05, beta = 0.2, side = 2,
                          futility = "none", es_alpha = "esOF")$alpha_ubound
    ok <- r < 19.99 & mine < 8
    expect_equal(mine[ok], r[ok], tolerance = 1e-4)
    p_mine <- alpha_boundaries(t, type = "Pocock")
    p_r <- RTSA::boundaries(timing = t, alpha = 0.05, side = 2, es_alpha = "esPoc")$alpha_ubound
    expect_equal(p_mine, p_r, tolerance = 1e-4)
  }
})

test_that("futility boundaries meet the efficacy boundary at t = 1 and agree with RTSA", {
  t <- c(0.25, 0.5, 0.75, 1)
  u <- alpha_boundaries(t)
  b <- beta_boundaries(t, u)
  expect_equal(b$lower[4], u[4], tolerance = 1e-4)
  expect_true(is.na(b$lower[1]))
  expect_gt(b$inflation, 1)
  skip_if_not_installed("RTSA")
  r <- RTSA::boundaries(timing = t, alpha = 0.05, beta = 0.2, side = 2,
                        futility = "non-binding", es_alpha = "esOF", es_beta = "esOF")
  expect_equal(b$lower[2:4], r$beta_ubound[2:4], tolerance = 0.06)
  expect_equal(b$inflation, r$root, tolerance = 0.01)
})

test_that("simulation: the boundaries hold the type I error under the null", {
  set.seed(42)
  t <- c(0.2, 0.4, 0.6, 0.8, 1)
  u <- alpha_boundaries(t)
  nsim <- 20000
  inc <- matrix(rnorm(nsim * 5), nsim) * rep(sqrt(diff(c(0, t))), each = nsim)
  S <- t(apply(inc, 1, cumsum))
  Z <- S / rep(sqrt(t), each = nsim)
  crossed <- apply(abs(Z) >= rep(u, each = nsim), 1, any)
  naive <- apply(abs(Z) >= qnorm(0.975), 1, any)
  expect_lt(abs(mean(crossed) - 0.05), 0.006)
  expect_gt(mean(naive), 0.10)
})
