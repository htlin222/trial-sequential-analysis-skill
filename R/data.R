.required_cols <- list(
  binary = c("study", "year", "eI", "nI", "eC", "nC"),
  continuous = c("study", "year", "mI", "sdI", "nI", "mC", "sdC", "nC"),
  survival = c("study", "year", "hr", "events")
)

#' Column dictionary for the extraction sheet
#'
#' @return a data frame describing every column the pipeline understands.
#' @export
column_dictionary <- function() {
  data.frame(
    column = c("study", "year", "order", "pmid", "doi", "rob", "subgroup",
               "eI", "nI", "eC", "nC",
               "mI", "sdI", "mC", "sdC",
               "hr", "lci", "uci", "se_loghr", "events", "source_note"),
    outcome = c(rep("all", 7), rep("binary", 4), rep("continuous", 4),
                rep("survival", 5), "all"),
    required = c(TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE,
                 TRUE, TRUE, TRUE, TRUE,
                 TRUE, TRUE, TRUE, TRUE,
                 TRUE, FALSE, FALSE, FALSE, TRUE, FALSE),
    description = c(
      "Trial label shown in plots, e.g. 'KEYNOTE-189 2018' or 'Smith 2015'",
      "Publication year (orders the cumulative analysis)",
      "Optional tie-breaker within a year (1, 2, ...)",
      "PubMed ID (used to build references.bib automatically)",
      "DOI (alternative to pmid for the bibliography)",
      "Overall risk of bias: low, some, high (RoB 2); used for the low-bias sensitivity analysis",
      "Optional subgroup label",
      "Events in the intervention arm", "Participants in the intervention arm",
      "Events in the control arm", "Participants in the control arm",
      "Mean in the intervention arm", "SD in the intervention arm",
      "Mean in the control arm", "SD in the control arm",
      "Hazard ratio (intervention vs control)",
      "Lower 95% CI of the hazard ratio", "Upper 95% CI of the hazard ratio",
      "SE of log(HR); computed from the CI when missing",
      "Total events in both arms (information for time-to-event TSA)",
      "Where the numbers came from (table/figure/page), for the audit trail"),
    stringsAsFactors = FALSE
  )
}

#' Write an empty extraction template
#'
#' @param path CSV path to write.
#' @param outcome "binary", "continuous" or "survival".
#' @return the path, invisibly.
#' @export
write_extraction_template <- function(path, outcome = c("binary", "continuous", "survival")) {
  outcome <- match.arg(outcome)
  dict <- column_dictionary()
  cols <- dict$column[dict$outcome %in% c("all", outcome)]
  cols <- unique(c(.required_cols[[outcome]], cols))
  tmpl <- as.data.frame(matrix(character(0), ncol = length(cols),
                               dimnames = list(NULL, cols)))
  utils::write.csv(tmpl, path, row.names = FALSE)
  invisible(path)
}

#' Read and validate a trial-level data set
#'
#' Accepts a CSV path or a data frame. Column names are matched
#' case-insensitively; common aliases (events_treatment, n_control, ...) are
#' mapped. Hazard-ratio rows without `se_loghr` get it from the 95% CI.
#'
#' @param x path to a CSV file or a data frame.
#' @param outcome "binary", "continuous" or "survival".
#' @return a data frame sorted chronologically, with an attribute
#'   `validation` holding a character vector of warnings.
#' @export
read_trials <- function(x, outcome = c("binary", "continuous", "survival")) {
  outcome <- match.arg(outcome)
  d <- if (is.character(x)) {
    if (!file.exists(x)) stop("Data file not found: ", x)
    utils::read.csv(x, stringsAsFactors = FALSE, check.names = FALSE,
                    strip.white = TRUE, na.strings = c("", "NA", "NR", "-"))
  } else {
    as.data.frame(x, stringsAsFactors = FALSE)
  }
  d <- .normalise_names(d)
  validate_trials(d, outcome)
}

.aliases <- c(
  trial = "study", author = "study", studlab = "study", name = "study",
  events_intervention = "eI", events_treatment = "eI", ei = "eI", event_e = "eI", event.e = "eI",
  n_intervention = "nI", n_treatment = "nI", ni = "nI", n_e = "nI", n.e = "nI",
  events_control = "eC", ec = "eC", event_c = "eC", event.c = "eC",
  n_control = "nC", nc = "nC", n_c = "nC", n.c = "nC",
  mean_intervention = "mI", mi = "mI", mean.e = "mI",
  sd_intervention = "sdI", sdi = "sdI", sd.e = "sdI",
  mean_control = "mC", mc = "mC", mean.c = "mC",
  sd_control = "sdC", sdc = "sdC", sd.c = "sdC",
  hazard_ratio = "hr", lower = "lci", upper = "uci", lcl = "lci", ucl = "uci",
  ci_lower = "lci", ci_upper = "uci", se = "se_loghr", seloghr = "se_loghr",
  n_events = "events", total_events = "events",
  risk_of_bias = "rob"
)

.normalise_names <- function(d) {
  nm <- names(d)
  low <- tolower(trimws(nm))
  canon <- c("study", "year", "order", "pmid", "doi", "rob", "subgroup",
             "eI", "nI", "eC", "nC", "mI", "sdI", "mC", "sdC",
             "hr", "lci", "uci", "se_loghr", "events", "source_note")
  out <- nm
  for (i in seq_along(low)) {
    hit <- canon[tolower(canon) == low[i]]
    if (length(hit)) {
      out[i] <- hit
    } else if (!is.na(.aliases[low[i]])) {
      out[i] <- .aliases[[low[i]]]
    }
  }
  names(d) <- out
  d
}

#' @rdname read_trials
#' @param d a data frame with canonical column names.
#' @export
validate_trials <- function(d, outcome = c("binary", "continuous", "survival")) {
  outcome <- match.arg(outcome)
  warn <- character(0)
  if (outcome == "survival" && !"se_loghr" %in% names(d)) d$se_loghr <- NA_real_
  miss <- setdiff(.required_cols[[outcome]], names(d))
  if (length(miss)) {
    stop("Missing required column(s) for ", outcome, " outcome: ",
         paste(miss, collapse = ", "),
         ". See column_dictionary() or write_extraction_template().")
  }
  if (nrow(d) == 0) stop("The data set has no rows.")
  num <- intersect(c("year", "order", "eI", "nI", "eC", "nC", "mI", "sdI",
                     "mC", "sdC", "hr", "lci", "uci", "se_loghr", "events"),
                   names(d))
  for (v in num) {
    x <- suppressWarnings(as.numeric(d[[v]]))
    bad <- !is.na(d[[v]]) & is.na(x)
    if (any(bad)) stop("Column '", v, "' has non-numeric values in rows: ",
                       paste(which(bad), collapse = ", "))
    d[[v]] <- x
  }
  d$study <- as.character(d$study)
  if (any(is.na(d$study) | d$study == "")) stop("Every row needs a study label.")
  if (any(duplicated(d$study))) {
    stop("Duplicated study labels: ", paste(unique(d$study[duplicated(d$study)]), collapse = ", "),
         ". Make labels unique (e.g. add the year or a letter).")
  }
  if (any(is.na(d$year))) stop("Every row needs a publication year.")
  bad_year <- d$year < 1900 | d$year > as.numeric(format(Sys.Date(), "%Y")) + 1
  if (any(bad_year)) stop("Implausible year in rows: ", paste(which(bad_year), collapse = ", "))
  req <- setdiff(.required_cols[[outcome]], c("study", "year"))
  if (outcome == "survival") req <- c("events")
  for (v in req) {
    if (any(is.na(d[[v]]))) stop("Missing values in required column '", v, "' (rows ",
                                 paste(which(is.na(d[[v]])), collapse = ", "), ").")
  }
  if (outcome == "binary") {
    if (any(d$eI < 0 | d$eC < 0 | d$nI <= 0 | d$nC <= 0)) stop("Counts must be non-negative and arm sizes positive.")
    if (any(d$eI > d$nI | d$eC > d$nC)) stop("Events exceed participants in rows: ",
                                             paste(which(d$eI > d$nI | d$eC > d$nC), collapse = ", "))
    if (any(d$eI %% 1 != 0 | d$eC %% 1 != 0 | d$nI %% 1 != 0 | d$nC %% 1 != 0)) {
      warn <- c(warn, "Non-integer counts found; check the extraction.")
    }
    z <- d$eI == 0 & d$eC == 0
    if (any(z)) warn <- c(warn, paste0("Zero events in both arms (kept for information, not pooled): ",
                                       paste(d$study[z], collapse = ", ")))
  }
  if (outcome == "continuous") {
    if (any(d$sdI <= 0 | d$sdC <= 0, na.rm = TRUE)) stop("Standard deviations must be positive.")
    if (any(d$nI <= 0 | d$nC <= 0)) stop("Arm sizes must be positive.")
  }
  if (outcome == "survival") {
    if (any(is.na(d$hr))) stop("Missing hazard ratios.")
    if (any(d$hr <= 0)) stop("Hazard ratios must be positive.")
    need <- is.na(d$se_loghr)
    if (any(need)) {
      if (!all(c("lci", "uci") %in% names(d)) || any(is.na(d$lci[need]) | is.na(d$uci[need]))) {
        stop("Rows without se_loghr need lci and uci (95% CI of the HR): ",
             paste(d$study[need], collapse = ", "))
      }
      d$se_loghr[need] <- (log(d$uci[need]) - log(d$lci[need])) / (2 * stats::qnorm(0.975))
    }
    if (all(c("lci", "uci") %in% names(d))) {
      chk <- !is.na(d$lci) & !is.na(d$uci) & (d$lci > d$hr | d$uci < d$hr)
      if (any(chk)) stop("HR outside its own CI in: ", paste(d$study[chk], collapse = ", "))
      mid <- !is.na(d$lci) & !is.na(d$uci)
      asym <- abs(log(d$hr[mid]) - (log(d$lci[mid]) + log(d$uci[mid])) / 2) > 0.1
      if (any(asym)) warn <- c(warn, paste0("CI not symmetric on the log scale (check rounding): ",
                                            paste(d$study[mid][asym], collapse = ", ")))
    }
    if (any(d$events <= 0)) stop("Event counts must be positive.")
  }
  if ("rob" %in% names(d)) {
    r <- tolower(trimws(as.character(d$rob)))
    r[r %in% c("low risk", "low", "l")] <- "low"
    r[r %in% c("some concerns", "some", "unclear", "moderate", "u", "s")] <- "some"
    r[r %in% c("high risk", "high", "h")] <- "high"
    d$rob <- r
  }
  ord <- if ("order" %in% names(d)) order(d$year, d$order) else order(d$year)
  d <- d[ord, , drop = FALSE]
  rownames(d) <- NULL
  attr(d, "validation") <- warn
  d
}
