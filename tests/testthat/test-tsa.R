test_that("binary example: early nominal significance that does not persist", {
  f <- run_tsa(read_trials(ex("binary"), "binary"), list(anticipated = list(rrr = 0.2)))
  expect_s3_class(f, "tsa")
  expect_equal(f$conclusion$status, "ris_reached_no_effect")
  expect_equal(f$conclusion$first_naive, 2)
  expect_true(is.na(f$conclusion$first_benefit))
  expect_output(print(f), "Conclusion")
  f15 <- run_tsa(read_trials(ex("binary"), "binary"), list(anticipated = list(rrr = 0.15)))
  expect_equal(f15$conclusion$status, "inconclusive")
  expect_lt(f15$t_final, 1)
})

test_that("survival example reaches firm benefit", {
  f <- run_tsa(read_trials(ex("survival"), "survival"),
               list(outcome = "survival", anticipated = list(hr = 0.85)))
  expect_equal(f$conclusion$status, "benefit")
  expect_lt(f$estimate$tsa_hi, 1)
})

test_that("continuous example runs with observed SD", {
  f <- run_tsa(read_trials(ex("continuous"), "continuous"),
               list(outcome = "continuous", anticipated = list(mean_diff = 2)))
  expect_true(f$sd > 9 && f$sd < 11)
  expect_true(f$conclusion$status %in% c("inconclusive", "false_positive_risk", "ris_reached_no_effect", "futility"))
})

test_that("TSA-adjusted CI is wider than the naive CI before the RIS is reached", {
  f <- run_tsa(read_trials(ex("binary"), "binary"), list(anticipated = list(rrr = 0.1)))
  expect_lt(f$t_final, 1)
  expect_lt(f$estimate$tsa_lo, f$estimate$naive_lo)
  expect_gt(f$estimate$tsa_hi, f$estimate$naive_hi)
})

test_that("low-bias anticipated effect, fixed model and D2 settings", {
  d <- read_trials(ex("survival"), "survival")
  f <- run_tsa(d, list(outcome = "survival", anticipated = list(hr = "low_bias")))
  expect_lt(f$hr, 1)
  expect_match(f$effect_note, "low risk")
  g <- run_tsa(read_trials(ex("binary"), "binary"), list(model = "fixed", d2 = 0.3))
  expect_equal(g$d2_used, 0.3)
  h <- run_tsa(read_trials(ex("binary"), "binary"), list(model = "fixed"))
  expect_equal(h$d2_used, 0)
})

test_that("a single trial and harmful effects are handled", {
  one <- data.frame(study = "A", year = 2010, eI = 30, nI = 100, eC = 20, nC = 100)
  f <- run_tsa(one, list())
  expect_equal(nrow(f$cum), 1)
  harm <- data.frame(study = LETTERS[1:6], year = 2001:2006, eI = c(40, 60, 80, 90, 100, 120),
                     nI = 300, eC = c(20, 30, 40, 45, 50, 60), nC = 300)
  h <- run_tsa(harm, list(anticipated = list(rrr = 0.2)))
  expect_equal(h$conclusion$status, "harm")
})

test_that("Pocock spending and one-sided designs run", {
  d <- read_trials(ex("binary"), "binary")
  expect_s3_class(run_tsa(d, list(spending = "Pocock")), "tsa")
  expect_s3_class(run_tsa(d, list(side = 1, futility = FALSE)), "tsa")
})

test_that("sensitivity grid covers every scenario", {
  s <- tsa_sensitivity(read_trials(ex("binary"), "binary"), list(),
                       effects = list(0.15, 0.2, "low_bias"), d2 = list("observed", 0), models = "random")
  expect_equal(nrow(s), 6)
  expect_false(any(grepl("^error", s$status)))
  expect_equal(attr(s, "kind"), "rrr")
  expect_equal(status_label("benefit"), "Firm evidence of benefit")
})
