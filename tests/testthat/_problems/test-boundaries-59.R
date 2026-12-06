# Extracted from test-boundaries.R:59

# setup ------------------------------------------------------------------------
library(testthat)
test_env <- simulate_test_env(package = "tsaskill", path = "..")
attach(test_env, warn.conflicts = FALSE)

# test -------------------------------------------------------------------------
set.seed(42)
t <- c(0.2, 0.4, 0.6, 0.8, 1)
u <- alpha_boundaries(t)
nsim <- 20000
inc <- matrix(rnorm(nsim * 5), nsim) * rep(sqrt(diff(c(0, t))), each = nsim)
S <- t(apply(inc, 1, cumsum))
Z <- S / rep(sqrt(t), each = nsim)
crossed <- apply(abs(Z) >= rep(u, each = nsim), 1, any)
naive <- apply(abs(Z) >= qnorm(0.975), 1, any)
expect_equal(mean(crossed), 0.05, tolerance = 0.006)
