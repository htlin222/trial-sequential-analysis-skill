# Extracted from test-meta.R:57

# setup ------------------------------------------------------------------------
library(testthat)
test_env <- simulate_test_env(package = "tsaskill", path = "..")
attach(test_env, warn.conflicts = FALSE)

# prequel ----------------------------------------------------------------------
d <- data.frame(study = c("A", "B", "C", "D"), year = 2001:2004,
                eI = c(10, 20, 0, 15), nI = c(100, 120, 50, 90),
                eC = c(20, 25, 3, 18), nC = c(100, 118, 50, 92))

# test -------------------------------------------------------------------------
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
expect_equal(-f$cum$z_fixed, r$results$results_df$z_fixed[1:k], tolerance = 1e-6)
expect_equal(-f$cum$z_random, r$results$results_df$z_random[1:k], tolerance = 1e-6)
