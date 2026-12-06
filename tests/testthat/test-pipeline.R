for (o in c("binary", "survival", "continuous")) {
  test_that(paste("end-to-end pipeline:", o), {
    dir <- file.path(tempdir(), paste0("proj_", o))
    unlink(dir, recursive = TRUE)
    suppressMessages(tsa_init(dir, outcome = o))
    cfg <- yaml::read_yaml(file.path(dir, "config.yml"))
    cfg$offline <- TRUE
    yaml::write_yaml(cfg, file.path(dir, "config.yml"))
    res <- suppressMessages(run_pipeline(file.path(dir, "config.yml"), render = has_pandoc(), quiet = TRUE))
    out <- file.path(dir, "results")
    for (f in c("results.json", "cumulative_tsa.csv", "boundaries.csv", "sensitivity.csv",
                "manuscript.md", "references.bib", "trials.bib", "vancouver.csl",
                "figures/tsa.png", "figures/forest.png", "figures/cumulative.png",
                "figures/sensitivity.png")) {
      expect_true(file.exists(file.path(out, f)), info = f)
    }
    expect_true(file.exists(file.path(out, "figures/tsa.pdf")) || file.exists(file.path(out, "figures/tsa.svg")))
    js <- jsonlite::read_json(file.path(out, "results.json"))
    expect_equal(js$k, nrow(read.csv(file.path(dir, "data", "trials.csv"))))
    ms <- readLines(file.path(out, "manuscript.md"), encoding = "UTF-8")
    expect_false(any(grepl("\\{\\{", ms)))
    keys <- unique(unlist(regmatches(ms, gregexpr("@[a-z]+[0-9]{4}[a-z]?", ms))))
    bib <- readLines(file.path(out, "references.bib"), encoding = "UTF-8")
    for (k in keys) expect_true(any(grepl(paste0("{", sub("@", "", k), ","), bib, fixed = TRUE)), info = k)
    if (requireNamespace("RTSA", quietly = TRUE)) expect_lt(js$rtsa_max_abs_diff, 1e-3)
    if (has_pandoc()) {
      expect_true(file.exists(file.path(out, "manuscript.docx")))
      html <- paste(readLines(file.path(out, "manuscript.html"), warn = FALSE), collapse = "\n")
      expect_false(grepl("citeproc: citation .* not found", html))
      expect_match(html, "Wetterslev")
    }
  })
}

test_that("config errors are explicit", {
  expect_error(read_config("nope.yml"), "not found")
})
