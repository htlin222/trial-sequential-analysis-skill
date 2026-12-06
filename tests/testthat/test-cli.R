cli <- function() {
  p <- system.file("bin", "tsa", package = "tsaskill")
  if (!nzchar(p)) p <- normalizePath(file.path(testthat::test_path(), "..", "..", "bin", "tsa"), mustWork = FALSE)
  p
}

test_that("CLI: help, ris and validate", {
  skip_on_cran()
  tsa <- cli()
  skip_if_not(file.exists(tsa), "CLI script not found")
  rs <- file.path(R.home("bin"), "Rscript")
  h <- system2(rs, c(tsa, "help"), stdout = TRUE)
  expect_true(any(grepl("trial sequential analysis", h)))
  r <- system2(rs, c(tsa, "ris", "--outcome", "survival", "--hr", "0.8"), stdout = TRUE)
  expect_match(paste(r, collapse = ""), "631 events")
  dir <- file.path(tempdir(), "cli_proj")
  unlink(dir, recursive = TRUE)
  system2(rs, c(tsa, "init", dir), stdout = TRUE, stderr = TRUE)
  v <- system2(rs, c(tsa, "validate", dir), stdout = TRUE)
  expect_match(paste(v, collapse = ""), "OK: 9 trials")
  bad <- suppressWarnings(system2(rs, c(tsa, "validate", file.path(tempdir(), "missing")), stdout = TRUE, stderr = TRUE))
  expect_equal(attr(bad, "status"), 1L)
})
