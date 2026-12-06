test_that("BibTeX conversion escapes and keys records", {
  recs <- data.frame(pmid = c("1", "2"), doi = c("10.1/x", NA), first_author = c("Müller", "Müller"),
                     year = c(2020L, 2020L), journal = "J Test", title = c("A & B trial.", "Second"),
                     abstract = "", volume = "1", issue = "2", pages = "10-20",
                     authors = "Müller, Anna", stringsAsFactors = FALSE)
  b <- records_to_bibtex(recs)
  expect_equal(unname(attr(b, "keys")), c("muller2020", "muller2020a"))
  expect_match(b[1], "A \\\\& B trial}", fixed = FALSE)
  expect_match(b[1], "pages = \\{10--20\\}")
})

test_that("RCT query builder combines blocks", {
  q <- build_rct_query(c("breast cancer"), c("trastuzumab", "pertuzumab"))
  expect_match(q, "\"trastuzumab\"\\[tiab\\] OR \"pertuzumab\"\\[tiab\\]")
  expect_match(q, "randomized controlled trial\\[pt\\]")
})

test_that("live PubMed search (network)", {
  skip_on_cran()
  skip_if(Sys.getenv("TSA_TEST_NETWORK") != "true", "set TSA_TEST_NETWORK=true to run")
  r <- pubmed_search("trial sequential analysis[ti] AND myeloma", max = 5)
  expect_gt(attr(r, "search_log")$hits, 0)
  expect_true(all(c("pmid", "title", "include") %in% names(r)))
})

test_that("PRISMA counts come from the screened search file", {
  f <- tempfile(fileext = ".csv")
  write.csv(data.frame(pmid = c(1, 2, 2, 3, 4), include = c(TRUE, FALSE, FALSE, NA, "yes"),
                       exclusion_reason = c("", "not RCT", "not RCT", "", "")), f, row.names = FALSE)
  pc <- prisma_counts(f)
  expect_equal(pc$records, 5)
  expect_equal(pc$duplicates, 1)
  expect_equal(pc$included, 2)
  expect_equal(pc$unscreened, 1)
  expect_null(prisma_counts(tempfile()))
})
