#' Create a new TSA project folder
#'
#' Writes `config.yml`, a data sheet (example data or an empty extraction
#' template), the reference library and citation style.
#'
#' @param dir folder to create.
#' @param outcome "binary", "continuous" or "survival".
#' @param example fill the data sheet with the bundled synthetic example.
#' @param overwrite overwrite existing files.
#' @return the folder, invisibly.
#' @export
tsa_init <- function(dir, outcome = c("binary", "survival", "continuous"),
                     example = TRUE, overwrite = FALSE) {
  outcome <- match.arg(outcome)
  dir.create(file.path(dir, "data"), recursive = TRUE, showWarnings = FALSE)
  put <- function(from, to) {
    if (file.exists(to) && !overwrite) return(invisible(FALSE))
    file.copy(from, to, overwrite = TRUE)
  }
  ex <- .inst("extdata", paste0("example_", outcome, ".csv"))
  if (example) put(ex, file.path(dir, "data", "trials.csv"))
  else if (!file.exists(file.path(dir, "data", "trials.csv")) || overwrite)
    write_extraction_template(file.path(dir, "data", "trials.csv"), outcome)
  put(.inst("templates", paste0("config_", outcome, ".yml")), file.path(dir, "config.yml"))
  message("Created TSA project in ", normalizePath(dir), "\n  next: edit config.yml and data/trials.csv, then run `tsa all ", dir, "`")
  invisible(dir)
}

.inst <- function(...) {
  p <- system.file(..., package = "tsaskill")
  if (!nzchar(p)) {
    # running from a source checkout (devtools::load_all or sourced files)
    root <- getOption("tsaskill.root", ".")
    p <- file.path(root, "inst", ...)
  }
  p
}

#' Read a pipeline configuration file
#' @param path path to `config.yml`.
#' @return a list; relative paths are resolved against the config's folder.
#' @export
read_config <- function(path) {
  if (!file.exists(path)) stop("Config file not found: ", path)
  cfg <- yaml::read_yaml(path)
  cfg$.dir <- normalizePath(dirname(path))
  cfg$data <- cfg$data %||% "data/trials.csv"
  cfg$output <- cfg$output %||% "results"
  cfg
}

.settings_from_config <- function(cfg) {
  keys <- names(tsa_defaults())
  s <- cfg[intersect(names(cfg), keys)]
  s
}

#' Run the full pipeline: data -> TSA -> figures -> tables -> manuscript
#'
#' @param config path to `config.yml` (see [tsa_init()]).
#' @param render render the manuscript with pandoc.
#' @param quiet suppress progress messages.
#' @return a list with the `tsa` fit, the sensitivity table and output paths.
#' @export
run_pipeline <- function(config, render = TRUE, quiet = FALSE) {
  say <- function(...) if (!quiet) message(...)
  cfg <- read_config(config)
  root <- cfg$.dir
  out <- file.path(root, cfg$output)
  figdir <- file.path(out, "figures")
  dir.create(figdir, recursive = TRUE, showWarnings = FALSE)
  s <- .settings_from_config(cfg)
  outcome <- s$outcome %||% "binary"

  say("[1/6] Reading and validating ", cfg$data)
  d <- read_trials(file.path(root, cfg$data), outcome)
  for (w in attr(d, "validation")) say("  note: ", w)

  say("[2/6] Meta-analysis and trial sequential analysis")
  fit <- run_tsa(d, s)
  if (!quiet) print(fit)

  say("[3/6] Sensitivity analyses")
  sc <- cfg$sensitivity %||% list()
  sens <- if (isFALSE(cfg$sensitivity)) NULL else
    tsa_sensitivity(d, s, effects = sc$effects, d2 = sc$d2 %||% list("observed", 0, 0.25, 0.5),
                    models = sc$models %||% c("random", "fixed"))

  say("[4/6] Figures")
  fg <- cfg$figures %||% list()
  fmts <- unlist(fg$formats %||% list("png", "pdf"))
  w <- fg$width %||% 7.2
  paths <- list(
    tsa = save_figure(plot_tsa(fit), file.path(figdir, "tsa"), w, fg$height %||% 4.6, fmts),
    forest = save_figure(plot_forest(fit), file.path(figdir, "forest"), w,
                         max(2.6, 0.9 + 0.24 * (nrow(fit$es) + 3)), fmts),
    cumulative = save_figure(plot_cumulative(fit), file.path(figdir, "cumulative"), w,
                             max(2.4, 0.9 + 0.24 * nrow(fit$cum)), fmts)
  )
  if (!is.null(sens)) paths$sensitivity <- save_figure(plot_sensitivity(sens, fit$settings$model),
                                                       file.path(figdir, "sensitivity"), w, 3.6, fmts)

  say("[5/6] Tables and machine-readable results")
  utils::write.csv(fit$cum, file.path(out, "cumulative_tsa.csv"), row.names = FALSE)
  utils::write.csv(fit$design, file.path(out, "boundaries.csv"), row.names = FALSE)
  if (!is.null(sens)) utils::write.csv(sens, file.path(out, "sensitivity.csv"), row.names = FALSE)
  xc <- tryCatch(rtsa_crosscheck(fit), error = function(e) NULL)
  if (!is.null(xc)) utils::write.csv(xc, file.path(out, "rtsa_crosscheck.csv"), row.names = FALSE)
  res <- list(
    settings = fit$settings, outcome = fit$outcome, k = nrow(fit$es),
    ris = fit$ris, info = fit$info, fraction = fit$t_final, d2_used = fit$d2_used,
    heterogeneity = fit$final[c("tau2", "I2", "D2", "Q", "p_Q")],
    estimate = fit$estimate, conclusion = fit$conclusion,
    anticipated = list(pc = fit$pc, rrr = fit$rrr, hr = fit$hr, mean_diff = fit$mean_diff, sd = fit$sd),
    rtsa_max_abs_diff = if (!is.null(xc)) max(abs(xc$diff_upper), na.rm = TRUE) else NA,
    generated = format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"), engine = .pkg_version()
  )
  jsonlite::write_json(res, file.path(out, "results.json"), auto_unbox = TRUE, digits = 8,
                       pretty = TRUE, na = "null")

  say("[6/6] Manuscript")
  ms <- write_manuscript(fit, sens, cfg, out)
  rendered <- if (render) render_manuscript(ms, unlist(cfg$manuscript$formats %||% list("docx", "html"))) else character(0)
  say("Done. Outputs in ", out)
  invisible(list(fit = fit, sensitivity = sens, figures = paths, manuscript = c(ms, rendered),
                 results = file.path(out, "results.json")))
}

#' Write manuscript.md, references.bib, trials.bib and the CSL style
#' @param fit,sens,cfg see [run_pipeline()].
#' @param out output folder.
#' @return path of `manuscript.md`.
#' @export
write_manuscript <- function(fit, sens, cfg, out) {
  vals <- manuscript_values(fit, sens, cfg)
  tabs <- manuscript_tables(fit, sens)
  vals$table_characteristics <- tabs$characteristics
  vals$table_cumulative <- tabs$cumulative
  vals$table_sensitivity <- tabs$sensitivity
  tmpl_path <- if (!is.null(cfg$manuscript$template)) file.path(cfg$.dir, cfg$manuscript$template) else
    .inst("templates", "manuscript.md")
  tmpl <- paste(readLines(tmpl_path, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  csl <- cfg$manuscript$csl %||% "vancouver"
  tmpl <- sub("csl: vancouver.csl", paste0("csl: ", csl, ".csl"), tmpl, fixed = TRUE)
  txt <- fill_template(tmpl, vals)
  file.copy(.inst("templates", "references.bib"), file.path(out, "references.bib"), overwrite = TRUE)
  csl_src <- .inst("csl", paste0(csl, ".csl"))
  if (!file.exists(csl_src)) csl_src <- file.path(cfg$.dir, paste0(csl, ".csl"))
  file.copy(csl_src, file.path(out, paste0(csl, ".csl")), overwrite = TRUE)
  .write_trials_bib(fit$data, file.path(out, "trials.bib"), offline = isTRUE(cfg$offline))
  path <- file.path(out, "manuscript.md")
  .write_utf8(txt, path)
  path
}

.write_trials_bib <- function(d, path, offline = FALSE) {
  if (!offline && "pmid" %in% names(d) && any(!is.na(d$pmid))) {
    ok <- tryCatch({
      bib_from_pmids(d$pmid[!is.na(d$pmid)], path)
      TRUE
    }, error = function(e) { message("  trials.bib: PubMed unavailable (", conditionMessage(e), ")"); FALSE })
    if (ok) return(invisible(path))
  }
  .write_utf8("% Trial references: add a 'pmid' column to data/trials.csv to fill this file automatically.", path)
  invisible(path)
}

#' Cross-check the efficacy boundaries against the RTSA package
#'
#' Recomputes the alpha-spending boundaries at the same information fractions
#' with `RTSA::boundaries()` (when installed) and returns both.
#' @param fit a `tsa` object.
#' @return data frame with `t`, `upper` (this package), `upper_rtsa` and their
#'   difference, or `NULL` when RTSA is not installed.
#' @export
rtsa_crosscheck <- function(fit) {
  if (!requireNamespace("RTSA", quietly = TRUE)) return(NULL)
  des <- fit$design
  es <- if (fit$settings$spending == "OBF") "esOF" else "esPoc"
  r <- RTSA::boundaries(timing = des$t, alpha = fit$settings$alpha, beta = fit$settings$beta,
                        side = fit$settings$side, futility = "none", es_alpha = es)
  ru <- r$alpha_ubound
  # RTSA reports 20 where a look carries too little information and does not
  # treat that look as an interim analysis, which changes the next boundary
  # slightly; compare only looks preceded by comparable looks.
  ok <- ru < 19.99 & c(TRUE, utils::head(ru, -1) < 19.99)
  data.frame(t = des$t, upper = des$upper, upper_rtsa = ru,
             diff_upper = ifelse(ok & des$upper < fit$settings$cap, des$upper - ru, NA))
}
