# Extracted from test-search.R:7

# setup ------------------------------------------------------------------------
library(testthat)
test_env <- simulate_test_env(package = "tsaskill", path = "..")
attach(test_env, warn.conflicts = FALSE)

# test -------------------------------------------------------------------------
recs <- data.frame(pmid = c("1", "2"), doi = c("10.1/x", NA), first_author = c("M<c3><bc>ller", "M<c3><bc>ller"),
                     year = c(2020L, 2020L), journal = "J Test", title = c("A & B trial.", "Second"),
                     abstract = "", volume = "1", issue = "2", pages = "10-20",
                     authors = "M<c3><bc>ller, Anna", stringsAsFactors = FALSE)
b <- records_to_bibtex(recs)
expect_equal(unname(attr(b, "keys")), c("muller2020", "muller2020a"))
