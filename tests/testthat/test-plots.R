test_that("all figures build and save", {
  f <- run_tsa(read_trials(ex("binary"), "binary"), list())
  s <- tsa_sensitivity(read_trials(ex("binary"), "binary"), list(), models = "random")
  for (p in list(plot_tsa(f), plot_forest(f), plot_cumulative(f), plot_sensitivity(s))) {
    expect_s3_class(p, "ggplot")
    expect_silent(ggplot2::ggplot_build(p))
  }
  out <- save_figure(plot_tsa(f), file.path(tempdir(), "tsa_test"), formats = c("png", "pdf", "svg"))
  expect_true(all(file.exists(out)))
  expect_gt(file.size(out[1]), 10000)
})

test_that("survival and continuous figures build", {
  fs <- run_tsa(read_trials(ex("survival"), "survival"), list(outcome = "survival", anticipated = list(hr = 0.85)))
  fc <- run_tsa(read_trials(ex("continuous"), "continuous"), list(outcome = "continuous", anticipated = list(mean_diff = 2)))
  for (f in list(fs, fc)) for (p in list(plot_tsa(f), plot_forest(f), plot_cumulative(f)))
    expect_silent(ggplot2::ggplot_build(p))
})
