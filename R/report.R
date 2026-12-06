#' Fill a template with {{placeholders}}
#' @param template text with `{{name}}` fields.
#' @param values named list.
#' @return filled text; unknown fields are left as they are and reported.
#' @export
fill_template <- function(template, values) {
  for (n in names(values)) {
    v <- values[[n]]
    if (length(v) != 1 || is.na(v)) v <- ""
    template <- gsub(paste0("{{", n, "}}"), as.character(v), template, fixed = TRUE)
  }
  left <- regmatches(template, gregexpr("\\{\\{[A-Za-z0-9_]+\\}\\}", template))[[1]]
  if (length(left)) warning("Unfilled template fields: ", paste(unique(left), collapse = ", "))
  template
}

.fmt_n <- function(x) format(round(x), big.mark = ",", scientific = FALSE, trim = TRUE)
.fmt_p <- function(p) if (is.na(p)) "NA" else if (p < 0.001) "<0.001" else sprintf("%.3f", p)
.pct <- function(x, d = 0) sprintf(paste0("%.", d, "f%%"), 100 * x)

#' Values used to fill the manuscript template
#' @param fit a `tsa` object.
#' @param sens sensitivity table from [tsa_sensitivity()] or `NULL`.
#' @param cfg the pipeline configuration (title, authors, PICO, search log).
#' @return named list of strings.
#' @export
manuscript_values <- function(fit, sens = NULL, cfg = list()) {
  s <- fit$settings
  e <- fit$estimate
  ms <- switch(fit$outcome, binary = toupper(s$measure), survival = "HR", continuous = "MD")
  unit <- if (fit$outcome == "survival") "events" else "participants"
  info_word <- if (fit$outcome == "survival") "events" else "participants"
  ntot <- if (fit$outcome == "survival") sum(fit$data$events) else sum(fit$data$nI + fit$data$nC)
  eff <- switch(fit$outcome,
    binary = sprintf("a relative risk reduction of %s%s and a control-group event proportion of %s",
                     .pct(fit$rrr), if (!is.null(fit$effect_note)) paste0(" (", fit$effect_note, ")") else "",
                     .pct(fit$pc, 1)),
    survival = sprintf("a hazard ratio of %.2f%s", fit$hr,
                       if (!is.null(fit$effect_note)) paste0(" (", fit$effect_note, ")") else ""),
    continuous = sprintf("a mean difference of %.3g with a standard deviation of %.3g", fit$mean_diff, fit$sd))
  d2src <- if (identical(s$d2, "observed")) "estimated from the data (model-variance based diversity)" else "set a priori"
  sens_txt <- if (!is.null(sens) && nrow(sens)) {
    r <- sens[sens$model == s$model & !is.na(sens$ris), ]
    tab <- table(status_label(r$status))
    paste0("Across ", nrow(r), " sensitivity scenarios (", s$model, "-effects model), the conclusion was: ",
           paste(sprintf("%s in %d", names(tab), as.integer(tab)), collapse = "; "), " (Supplementary Table S2).")
  } else "Sensitivity analyses were not run."
  zc <- stats::qnorm(1 - s$alpha / s$side)
  cc <- fit$conclusion
  naive_sentence <- if (grepl("would have declared significance", cc$text, fixed = TRUE)) "" else if (!is.na(cc$first_naive)) {
    sprintf("The conventional cumulative meta-analysis first reached nominal significance after %s (look %d, %s of the RIS).",
            fit$cum$study[cc$first_naive], cc$first_naive, .pct(fit$cum$t[cc$first_naive]))
  } else "The conventional cumulative meta-analysis never reached nominal significance."
  log <- cfg$search
  list(
    title = cfg$title %||% "Trial sequential analysis",
    short_title = cfg$short_title %||% "Trial sequential analysis",
    authors_yaml = .authors_yaml(cfg$authors),
    date = format(Sys.Date()),
    population = cfg$pico$population %||% "patients with the condition of interest",
    intervention = cfg$pico$intervention %||% "the intervention",
    comparator = cfg$pico$comparator %||% "control",
    outcome_name = cfg$pico$outcome %||% "the primary outcome",
    registration = cfg$registration %||% "not registered",
    search_db = .nz(log$database, "PubMed"),
    search_date = .nz(log$date, "[AUTHOR: date of last search]"),
    search_query = .nz(log$query, "[AUTHOR: paste the full search strategy]"),
    search_hits = if (!is.null(log$hits) && !is.na(suppressWarnings(as.numeric(log$hits)))) .fmt_n(as.numeric(log$hits)) else "[AUTHOR: number of]",
    k = nrow(fit$es), n_total = .fmt_n(ntot), unit = unit, info_word = info_word,
    year_range = paste(range(fit$data$year), collapse = "\u2013"),
    measure = ms, model = s$model, model_cap = tools::toTitleCase(s$model),
    tau_method = if (s$tau_method == "DL") "DerSimonian\u2013Laird" else "restricted maximum likelihood",
    est = sprintf("%.2f", e$est), naive_lo = sprintf("%.2f", e$naive_lo),
    naive_hi = sprintf("%.2f", e$naive_hi), p = .fmt_p(e$p_naive),
    tsa_lo = sprintf("%.2f", e$tsa_lo), tsa_hi = sprintf("%.2f", e$tsa_hi),
    I2 = .pct(fit$final$I2), tau2 = sprintf("%.3f", fit$final$tau2), D2 = .pct(fit$final$D2),
    d2_used = .pct(fit$d2_used), d2_source = d2src,
    alpha = s$alpha, power = .pct(1 - s$beta), side = if (s$side == 2) "two-sided" else "one-sided",
    spending = if (s$spending == "OBF") "O'Brien\u2013Fleming" else "Pocock",
    anticipated = eff,
    ris = .fmt_n(fit$ris), info = .fmt_n(fit$info), t_pct = .pct(fit$t_final),
    z = sprintf("%.2f", abs(e$z)), boundary = sprintf("%.2f", e$boundary), z_conv = sprintf("%.2f", zc),
    futility_text = if (isTRUE(s$futility)) "Non-binding futility boundaries were constructed with the corresponding beta-spending function." else "Futility boundaries were not constructed.",
    conclusion = cc$text,
    conclusion_short = .status_sentence(cc$status, fit),
    naive_sentence = naive_sentence,
    sensitivity_text = sens_txt,
    prisma = .prisma_text(cfg),
    tsa_engine = sprintf("tsaskill %s (R %s)", .pkg_version(), paste(R.version$major, R.version$minor, sep = "."))
  )
}

`%||%` <- function(a, b) if (is.null(a)) b else a

.nz <- function(x, default) if (is.null(x) || length(x) == 0 || is.na(x[1]) || !nzchar(as.character(x[1]))) default else x

.status_sentence <- function(status, fit) {
  switch(status,
    benefit = "Trial sequential analysis indicates firm evidence of benefit with respect to random error",
    harm = "Trial sequential analysis indicates firm evidence of harm with respect to random error",
    futility = "Trial sequential analysis indicates that an effect of the anticipated size can be rejected",
    ris_reached_no_effect = "The required information size has been reached, and an intervention effect of the anticipated size is unlikely",
    false_positive_risk = "The nominally significant result is not supported by trial sequential analysis and may be a false positive",
    inconclusive = "The evidence is inconclusive, and further adequately powered trials are needed",
    status_label(status))
}

.pkg_version <- function() tryCatch(as.character(utils::packageVersion("tsaskill")), error = function(e) "dev")

.authors_yaml <- function(a) {
  if (is.null(a) || !length(a)) return("author:\n  - name: Author Name\n    affiliation: Institution")
  lines <- "author:"
  for (x in a) {
    lines <- c(lines, paste0("  - name: ", x$name %||% x))
    if (!is.null(x$affiliation)) lines <- c(lines, paste0("    affiliation: ", x$affiliation))
    if (!is.null(x$orcid)) lines <- c(lines, paste0("    orcid: ", x$orcid))
  }
  paste(lines, collapse = "\n")
}

#' Markdown tables for the manuscript
#' @param fit a `tsa` object.
#' @param sens sensitivity table or `NULL`.
#' @return list of markdown strings: `characteristics`, `cumulative`,
#'   `sensitivity`.
#' @export
manuscript_tables <- function(fit, sens = NULL) {
  md <- function(df, widths = NULL) {
    hdr <- paste0("| ", paste(names(df), collapse = " | "), " |")
    # pandoc sizes pipe-table columns by the dash counts when a row is wider
    # than 72 characters, so make them proportional to the content
    if (is.null(widths)) widths <- vapply(seq_along(df), function(j)
      max(8L, max(nchar(names(df)[j]), nchar(as.character(df[[j]])), na.rm = TRUE) + 5L), 1L)
    dash <- vapply(widths, function(w) strrep("-", max(3, w)), "")
    al <- paste0("|", paste(ifelse(vapply(df, is.numeric, TRUE), paste0(dash, ":"), paste0(":", dash)),
                            collapse = "|"), "|")
    rows <- apply(df, 1, function(r) paste0("| ", paste(gsub("\\|", "\\\\|", r), collapse = " | "), " |"))
    paste(c(hdr, al, rows), collapse = "\n")
  }
  d <- fit$data
  ch <- switch(fit$outcome,
    binary = data.frame(Trial = d$study, Year = d$year,
                        Intervention = sprintf("%d/%d", d$eI, d$nI),
                        Control = sprintf("%d/%d", d$eC, d$nC), stringsAsFactors = FALSE),
    continuous = data.frame(Trial = d$study, Year = d$year,
                            Intervention = sprintf("%.3g (%.3g), n=%d", d$mI, d$sdI, d$nI),
                            Control = sprintf("%.3g (%.3g), n=%d", d$mC, d$sdC, d$nC)),
    survival = data.frame(Trial = d$study, Year = d$year,
                          `HR (95% CI)` = sprintf("%.2f (%.2f\u2013%.2f)", d$hr,
                                                   exp(log(d$hr) - 1.96 * d$se_loghr),
                                                   exp(log(d$hr) + 1.96 * d$se_loghr)),
                          Events = d$events, check.names = FALSE))
  if ("rob" %in% names(d)) ch$`Risk of bias` <- d$rob
  c1 <- fit$cum
  ratio <- fit$outcome != "continuous"
  bt <- function(x) if (ratio) exp(x) else x
  cu <- data.frame(Look = c1$look, `Trial added` = c1$study,
                   Info = .fmt_n(c1$info), `% RIS` = sprintf("%.0f", 100 * c1$t),
                   `Pooled (95% CI)` = sprintf("%.2f (%.2f\u2013%.2f)", bt(c1$est), bt(c1$naive_lo), bt(c1$naive_hi)),
                   Z = sprintf("%.2f", c1$z),
                   Boundary = ifelse(c1$upper >= fit$settings$cap - 1e-9, sprintf("\u2265%g", fit$settings$cap), sprintf("%.2f", c1$upper)),
                   Futility = ifelse(is.na(c1$futility), "\u2013", sprintf("%.2f", c1$futility)),
                   check.names = FALSE, stringsAsFactors = FALSE)
  se <- if (!is.null(sens)) {
    x <- sens
    pct <- identical(attr(x, "kind"), "rrr")
    f <- function(v) if (pct) sprintf("%.0f%%", 100 * v) else format(signif(v, 3))
    eff <- ifelse(x$effect == "low_bias",
                  paste("low-bias", vapply(x$effect_used, f, "")),
                  vapply(suppressWarnings(as.numeric(x$effect)), f, ""))
    tab <- data.frame(Model = ifelse(x$model == "random", "RE", "FE"), Effect = eff,
                      D2 = sprintf("%.0f%%", 100 * x$d2_used),
                      RIS = .fmt_n(x$ris), `%RIS` = sprintf("%.0f", 100 * x$t),
                      Z = sprintf("%.2f", x$z), Bound = sprintf("%.2f", x$boundary),
                      Conclusion = .status_short(x$status), check.names = FALSE, stringsAsFactors = FALSE)
    names(tab)[3] <- "D\u00b2"
    paste0(md(tab), "\n\nRE, random effects; FE, fixed effect; Effect, anticipated intervention effect ",
           "(low-bias: estimated from trials at low risk of bias); %RIS, share of the required information ",
           "size accrued; Bound, monitoring boundary at the final look.")
  } else ""
  list(characteristics = md(ch), cumulative = md(cu), sensitivity = se)
}

#' Render the manuscript with pandoc
#'
#' @param md_path manuscript markdown file (with YAML header pointing at the
#'   bibliography and CSL).
#' @param formats any of "docx", "html", "pdf".
#' @return paths of the rendered files (pdf skipped with a message when no
#'   LaTeX engine is available).
#' @export
render_manuscript <- function(md_path, formats = c("docx", "html")) {
  pandoc <- Sys.which("pandoc")
  if (!nzchar(pandoc)) {
    message("pandoc not found: manuscript left as Markdown (", md_path, ")")
    return(invisible(character(0)))
  }
  dir <- dirname(md_path)
  base <- tools::file_path_sans_ext(basename(md_path))
  out <- character(0)
  for (f in formats) {
    target <- file.path(dir, paste0(base, ".", f))
    args <- c(basename(md_path), "--citeproc", "-o", basename(target))
    if (f == "html") args <- c(args, "--standalone", "--embed-resources", "--mathml")
    if (f == "pdf") {
      eng <- c("xelatex", "pdflatex", "tectonic")[nzchar(Sys.which(c("xelatex", "pdflatex", "tectonic")))]
      if (!length(eng)) { message("No LaTeX engine: PDF skipped (docx/html still produced)."); next }
      args <- c(args, paste0("--pdf-engine=", eng[1]))
    }
    old <- setwd(dir)
    st <- tryCatch(system2(pandoc, args, stdout = TRUE, stderr = TRUE), error = function(e) e)
    setwd(old)
    if (inherits(st, "error") || !file.exists(target)) {
      message("pandoc failed for ", f, ": ", paste(st, collapse = "\n"))
    } else {
      out <- c(out, target)
    }
  }
  invisible(out)
}

#' PRISMA screening counts from the screened search results
#' @param path CSV written by `tsa search` with `include` and
#'   `exclusion_reason` filled in during screening.
#' @return list with records, screened, excluded, included and a table of
#'   exclusion reasons, or `NULL` when the file is missing or unscreened.
#' @export
prisma_counts <- function(path) {
  if (is.null(path) || !file.exists(path)) return(NULL)
  r <- utils::read.csv(path, stringsAsFactors = FALSE)
  if (!"include" %in% names(r) || all(is.na(r$include))) return(NULL)
  inc <- toupper(as.character(r$include)) %in% c("TRUE", "T", "YES", "Y", "1")
  dup <- if ("pmid" %in% names(r)) sum(duplicated(r$pmid)) else 0
  reasons <- if ("exclusion_reason" %in% names(r)) table(r$exclusion_reason[!inc & !is.na(r$exclusion_reason) & nzchar(r$exclusion_reason)]) else table(character(0))
  list(records = nrow(r), duplicates = dup, screened = nrow(r) - dup,
       unscreened = sum(is.na(r$include)), excluded = sum(!inc & !is.na(r$include)),
       included = sum(inc), reasons = sort(reasons, decreasing = TRUE))
}

.prisma_text <- function(cfg) {
  pc <- prisma_counts(file.path(cfg$.dir %||% ".", "data", "search_results.csv"))
  if (is.null(pc)) return("[AUTHOR: PRISMA flow numbers.]")
  why <- if (length(pc$reasons)) paste0(" (", paste(sprintf("%s, %d", names(pc$reasons), as.integer(pc$reasons)), collapse = "; "), ")") else ""
  sprintf("The search identified %s records; after removing %d duplicates, %s were screened, %s were excluded%s and %s were included%s.",
          .fmt_n(pc$records), pc$duplicates, .fmt_n(pc$screened), .fmt_n(pc$excluded), why,
          .fmt_n(pc$included), if (pc$unscreened > 0) sprintf(" (%d records not yet screened)", pc$unscreened) else "")
}

.status_short <- function(status) {
  lab <- c(benefit = "Benefit", harm = "Harm", futility = "Futility",
           ris_reached_no_effect = "RIS reached, no effect",
           false_positive_risk = "Possible false positive", inconclusive = "Inconclusive")
  out <- unname(lab[status])
  out[is.na(out)] <- status[is.na(out)]
  out
}
