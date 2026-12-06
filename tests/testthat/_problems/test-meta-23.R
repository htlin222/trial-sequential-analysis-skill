# Extracted from test-meta.R:23

# setup ------------------------------------------------------------------------
library(testthat)
test_env <- simulate_test_env(package = "tsaskill", path = "..")
attach(test_env, warn.conflicts = FALSE)

# prequel ----------------------------------------------------------------------
d <- data.frame(study = c("A", "B", "C", "D"), year = 2001:2004,
                eI = c(10, 20, 0, 15), nI = c(100, 120, 50, 90),
                eC = c(20, 25, 3, 18), nC = c(100, 118, 50, 92))

# test -------------------------------------------------------------------------
skip_if_not_installed("meta")
es <- effect_sizes(validate_trials(d, "binary"), "binary")
p <- pool_iv(es$yi, es$vi)
m <- meta::metabin(eI, nI, eC, nC, data = d, sm = "RR", method = "Inverse",
                     method.tau = "DL", incr = 0.5, method.incr = "only0")
expect_equal(p$est_fixed, m$TE.common, tolerance = 1e-8)
expect_equal(p$est_random, m$TE.random, tolerance = 1e-8)
