test_that("aliases are mapped and data are sorted by year", {
  x <- data.frame(Trial = c("B", "A"), Year = c(2010, 2005), events_treatment = c(1, 2),
                  n_treatment = c(10, 10), events_control = c(3, 4), n_control = c(10, 10))
  d <- read_trials(x, "binary")
  expect_equal(d$study, c("A", "B"))
  expect_true(all(c("eI", "nI", "eC", "nC") %in% names(d)))
})

test_that("validation catches extraction errors", {
  ok <- data.frame(study = "A", year = 2010, eI = 1, nI = 10, eC = 2, nC = 10)
  expect_error(read_trials(transform(ok, eI = 11), "binary"), "exceed")
  expect_error(read_trials(ok[, -3], "binary"), "Missing required column")
  expect_error(read_trials(rbind(ok, ok), "binary"), "Duplicated")
  expect_error(read_trials(transform(ok, year = NA), "binary"), "year")
  expect_error(read_trials(transform(ok, eI = "x"), "binary"), "non-numeric")
  expect_error(read_trials("no-such-file.csv", "binary"), "not found")
})

test_that("hazard ratios get their SE from the confidence interval", {
  x <- data.frame(study = "A", year = 2010, hr = 0.8, lci = 0.64, uci = 1.0, events = 300)
  d <- read_trials(x, "survival")
  expect_equal(d$se_loghr, (log(1) - log(0.64)) / (2 * qnorm(0.975)))
  expect_error(read_trials(transform(x, hr = 1.2), "survival"), "outside")
  expect_error(read_trials(x[, c("study", "year", "hr", "events")], "survival"), "lci and uci")
})

test_that("risk of bias labels are normalised", {
  x <- data.frame(study = c("A", "B", "C"), year = 2001:2003, eI = 1, nI = 10, eC = 2, nC = 10,
                  rob = c("Low risk", "Some concerns", "HIGH"))
  expect_equal(read_trials(x, "binary")$rob, c("low", "some", "high"))
})

test_that("the bundled examples and template are valid", {
  for (o in c("binary", "survival", "continuous")) expect_s3_class(read_trials(ex(o), o), "data.frame")
  f <- tempfile(fileext = ".csv")
  write_extraction_template(f, "survival")
  expect_true(all(c("study", "year", "hr", "events") %in% names(read.csv(f))))
  expect_true(nrow(column_dictionary()) > 15)
})
