#' Sensitivity analysis over the TSA assumptions
#'
#' Re-runs the analysis over a grid of anticipated effects, heterogeneity
#' corrections and models. Reviewers routinely ask how the conclusion depends
#' on the anticipated effect, so a manuscript should report this table.
#'
#' @param data trial data accepted by [run_tsa()].
#' @param settings base settings.
#' @param effects anticipated effects: RRR for binary (e.g. 0.1, 0.15, ...),
#'   HR for survival, mean difference for continuous. `"low_bias"` may be
#'   included when a `rob` column exists.
#' @param d2 diversity values; `"observed"` keeps the data-derived value.
#' @param models "random" and/or "fixed".
#' @return a data frame, one row per scenario.
#' @export
tsa_sensitivity <- function(data, settings = list(),
                            effects = NULL, d2 = list("observed", 0, 0.25, 0.5),
                            models = c("random", "fixed")) {
  s <- .merge(tsa_defaults(), settings)
  key <- switch(s$outcome, binary = "rrr", survival = "hr", continuous = "mean_diff")
  if (is.null(effects)) {
    effects <- switch(s$outcome,
      binary = list(0.10, 0.15, 0.20, 0.25, 0.30, 0.35),
      survival = list(0.70, 0.75, 0.80, 0.85, 0.90),
      continuous = list(s$anticipated$mean_diff)
    )
    has_rob <- (is.data.frame(data) && "rob" %in% names(data)) ||
      (is.character(data) && "rob" %in% tolower(names(utils::read.csv(data, nrows = 1))))
    if (has_rob) effects <- c(effects, list("low_bias"))
  }
  grid <- expand.grid(e = seq_along(effects), d = seq_along(d2), m = models,
                      stringsAsFactors = FALSE)
  rows <- lapply(seq_len(nrow(grid)), function(i) {
    g <- grid[i, ]
    st <- s
    st$anticipated[[key]] <- effects[[g$e]]
    st$d2 <- d2[[g$d]]
    st$model <- g$m
    f <- tryCatch(run_tsa(data, st), error = function(e) e)
    if (inherits(f, "error")) {
      return(data.frame(model = g$m, effect = as.character(effects[[g$e]]),
                        effect_used = NA, d2 = as.character(d2[[g$d]]), d2_used = NA,
                        ris = NA, info = NA, t = NA, z = NA, boundary = NA,
                        status = paste("error:", conditionMessage(f)), stringsAsFactors = FALSE))
    }
    used <- switch(s$outcome, binary = f$rrr, survival = f$hr, continuous = f$mean_diff)
    data.frame(model = g$m, effect = as.character(effects[[g$e]]),
               effect_used = round(used, 3), d2 = as.character(d2[[g$d]]),
               d2_used = round(f$d2_used, 3), ris = round(f$ris), info = round(f$info),
               t = round(f$t_final, 3), z = round(f$estimate$z, 3),
               boundary = round(f$estimate$boundary, 3), status = f$conclusion$status,
               stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  # the fixed-effect model has D2 = 0 whatever the setting: drop duplicate scenarios
  out <- out[!duplicated(out[, c("model", "effect", "d2_used")]) | is.na(out$d2_used), ]
  rownames(out) <- NULL
  attr(out, "kind") <- if (key == "mean_diff") "md" else key
  out
}

#' Plain-language labels for conclusion codes
#' @param status codes returned by [run_tsa()].
#' @export
status_label <- function(status) {
  lab <- c(benefit = "Firm evidence of benefit",
           harm = "Firm evidence of harm",
           futility = "Futility: anticipated effect rejected",
           ris_reached_no_effect = "RIS reached, no effect",
           false_positive_risk = "Significant, but boundary not crossed",
           inconclusive = "Inconclusive")
  out <- unname(lab[status])
  out[is.na(out)] <- status[is.na(out)]
  out
}
