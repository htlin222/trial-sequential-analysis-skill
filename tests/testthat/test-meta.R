d <- data.frame(study = c("A", "B", "C", "D"), year = 2001:2004,
                eI = c(10, 20, 0, 15), nI = c(100, 120, 50, 90),
                eC = c(20, 25, 3, 18), nC = c(100, 118, 50, 92))

test_that("effect sizes and continuity correction", {
  es <- effect_sizes(validate_trials(d, "binary"), "binary")
  expect_equal(es$yi[1], log((10 / 100) / (20 / 100)))
  expect_equal(es$vi[1], 1 / 10 - 1 / 100 + 1 / 20 - 1 / 100)
  expect_equal(es$yi[3], log((0.5 / 51) / (3.5 / 51)))
  expect_true(all(es$pooled))
  d2 <- d; d2$eI[3] <- 0; d2$eC[3] <- 0
  es2 <- effect_sizes(validate_trials(d2, "binary"), "binary")
  expect_false(es2$pooled[3])
})

test_that("inverse-variance pooling matches the meta package", {
  skip_if_not_installed("meta")
  es <- effect_sizes(validate_trials(d, "binary"), "binary")
  p <- pool_iv(es$yi, es$vi)
  m <- meta::metabin(eI, nI, eC, nC, data = d, sm = "RR", method = "Inverse",
                     method.tau = "DL", incr = 0.5, method.incr = "only0")
  expect_equal(p$est_fixed, m$TE.common, tolerance = 1e-4)
  expect_equal(p$est_random, m$TE.random, tolerance = 1e-4)
  expect_equal(p$tau2, m$tau2, tolerance = 1e-4)
  expect_equal(p$I2, m$I2, tolerance = 1e-4)
})

test_that("REML and HKSJ options run and D2 >= I2-like bounds", {
  es <- effect_sizes(validate_trials(d, "binary"), "binary")
  r <- pool_iv(es$yi, es$vi, method = "REML", hksj = TRUE)
  expect_true(is.finite(r$z_random))
  expect_gte(r$tau2, 0)
  expect_true(r$D2 >= 0 && r$D2 < 1)
})

test_that("cumulative meta-analysis has one row per trial and growing information", {
  es <- effect_sizes(validate_trials(d, "binary"), "binary")
  cm <- cumulative_meta(es)
  expect_equal(nrow(cm), 4)
  expect_true(all(diff(cm$info) > 0))
  expect_equal(cm$z_fixed[1], es$yi[1] / sqrt(es$vi[1]))
})

test_that("cumulative Z and RIS agree with RTSA on its perioOxy data", {
  skip_if_not_installed("RTSA")
  env <- new.env()
  utils::data("perioOxy", package = "RTSA", envir = env)
  po <- env$perioOxy
  r <- suppressWarnings(RTSA::RTSA(type = "analysis", data = po, outcome = "RR", mc = 0.8,
                                   side = 2, alpha = 0.05, beta = 0.2, es_alpha = "esOF",
                                   weights = "IV", re_method = "DL", random_adj = "D2"))
  dd <- data.frame(study = po$study, year = 2000 + seq_len(nrow(po)),
                   eI = po$eI, nI = po$nI, eC = po$eC, nC = po$nC)
  f <- run_tsa(dd, list(anticipated = list(rrr = 0.2), futility = FALSE))
  k <- nrow(dd)
  expect_equal(f$cum$z_fixed, r$results$results_df$z_fixed[1:k], tolerance = 1e-6)
  expect_equal(f$cum$z_random, r$results$results_df$z_random[1:k], tolerance = 1e-6)
  expect_equal(f$ris * (1 - f$d2_used), r$results$RIS, tolerance = 1e-3)
})
