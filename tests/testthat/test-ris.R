test_that("binary RIS follows the closed form", {
  z <- qnorm(0.975) + qnorm(0.8)
  pc <- 0.3; pe <- 0.24; pb <- 0.27
  expect_equal(required_information_size("binary", pc = 0.3, rrr = 0.2),
               4 * z^2 * pb * (1 - pb) / (pc - pe)^2)
})

test_that("diversity inflates the RIS by 1 / (1 - D2)", {
  a <- required_information_size("binary", pc = 0.3, rrr = 0.2)
  b <- required_information_size("binary", pc = 0.3, rrr = 0.2, d2 = 0.25)
  expect_equal(b, a / 0.75)
})

test_that("survival RIS is a number of events (Schoenfeld)", {
  z <- qnorm(0.975) + qnorm(0.8)
  expect_equal(required_information_size("survival", hr = 0.8), 4 * z^2 / log(0.8)^2)
  expect_equal(round(required_information_size("survival", hr = 0.8)), 631)
})

test_that("continuous RIS", {
  z <- qnorm(0.975) + qnorm(0.9)
  expect_equal(required_information_size("continuous", beta = 0.1, mean_diff = 5, sd = 10),
               4 * z^2 * 100 / 25)
})

test_that("bad inputs are rejected with clear messages", {
  expect_error(required_information_size("binary", pc = 0.3), "needs pc and rrr")
  expect_error(required_information_size("binary", pc = 1.2, rrr = 0.2), "proportion")
  expect_error(required_information_size("binary", pc = 0.3, rrr = 0.2, d2 = 1), "d2")
  expect_error(required_information_size("survival", hr = 1), "not 1")
})
