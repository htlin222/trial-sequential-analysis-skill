.eutils <- "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/"

.http_get <- function(url, query = list()) {
  if (!requireNamespace("curl", quietly = TRUE)) stop("Package 'curl' is needed for PubMed access.")
  q <- paste(names(query), vapply(query, function(v) utils::URLencode(as.character(v), reserved = TRUE), ""),
             sep = "=", collapse = "&")
  full <- if (nzchar(q)) paste0(url, "?", q) else url
  h <- curl::new_handle(useragent = "tsaskill (R; https://github.com/htlin222/trial-sequential-analysis-skill)")
  for (i in 1:3) {
    r <- tryCatch(curl::curl_fetch_memory(full, handle = h), error = function(e) e)
    if (!inherits(r, "error") && r$status_code == 200) return(rawToChar(r$content))
    Sys.sleep(1.5 * i)
  }
  stop("PubMed request failed: ", if (inherits(r, "error")) conditionMessage(r) else r$status_code)
}

#' Search PubMed and return candidate records for screening
#'
#' Runs an E-utilities search, fetches the records, and returns one row per
#' article with PMID, DOI, title, journal, year and abstract, plus empty
#' `include` and `exclusion_reason` columns for title/abstract screening. The
#' query and date are recorded for the PRISMA search log.
#'
#' @param query PubMed query string. Use [build_rct_query()] for a sensitive
#'   RCT filter.
#' @param max maximum records to fetch.
#' @param api_key optional NCBI API key (env var `NCBI_API_KEY` by default).
#' @return a data frame with attribute `search_log`.
#' @export
pubmed_search <- function(query, max = 500, api_key = Sys.getenv("NCBI_API_KEY")) {
  base <- list(db = "pubmed", term = query, retmax = max, retmode = "json")
  if (nzchar(api_key)) base$api_key <- api_key
  js <- jsonlite::fromJSON(.http_get(paste0(.eutils, "esearch.fcgi"), base))
  ids <- unlist(js$esearchresult$idlist)
  count <- as.integer(js$esearchresult$count)
  recs <- if (length(ids)) pubmed_fetch(ids, api_key = api_key) else .empty_records()
  recs$include <- NA
  recs$exclusion_reason <- NA_character_
  attr(recs, "search_log") <- list(database = "PubMed", query = query,
                                   date = format(Sys.Date()), hits = count,
                                   retrieved = nrow(recs))
  recs
}

.empty_records <- function() {
  data.frame(pmid = character(0), doi = character(0), first_author = character(0),
             year = integer(0), journal = character(0), title = character(0),
             abstract = character(0), volume = character(0), issue = character(0),
             pages = character(0), authors = character(0), stringsAsFactors = FALSE)
}

#' Fetch PubMed records by PMID
#' @param pmids character vector of PMIDs.
#' @inheritParams pubmed_search
#' @return a data frame of bibliographic fields.
#' @export
pubmed_fetch <- function(pmids, api_key = Sys.getenv("NCBI_API_KEY")) {
  if (!requireNamespace("xml2", quietly = TRUE)) stop("Package 'xml2' is needed for PubMed access.")
  pmids <- unique(as.character(pmids[!is.na(pmids) & nzchar(pmids)]))
  out <- list()
  for (chunk in split(pmids, ceiling(seq_along(pmids) / 100))) {
    q <- list(db = "pubmed", retmode = "xml", id = paste(chunk, collapse = ","))
    if (nzchar(api_key)) q$api_key <- api_key
    x <- xml2::read_xml(.http_get(paste0(.eutils, "efetch.fcgi"), q))
    arts <- xml2::xml_find_all(x, "//PubmedArticle")
    out[[length(out) + 1]] <- do.call(rbind, lapply(arts, .parse_article))
    Sys.sleep(0.35)
  }
  if (!length(out)) return(.empty_records())
  do.call(rbind, out)
}

.parse_article <- function(a) {
  tx <- function(path) {
    n <- xml2::xml_find_first(a, path)
    if (inherits(n, "xml_missing")) NA_character_ else xml2::xml_text(n)
  }
  au <- xml2::xml_find_all(a, ".//AuthorList/Author")
  authors <- vapply(au, function(n) {
    ln <- xml2::xml_text(xml2::xml_find_first(n, "LastName"))
    ini <- xml2::xml_text(xml2::xml_find_first(n, "ForeName"))
    col <- xml2::xml_text(xml2::xml_find_first(n, "CollectiveName"))
    if (!is.na(ln)) paste0(ln, ", ", ifelse(is.na(ini), "", ini)) else col
  }, "")
  year <- tx(".//JournalIssue/PubDate/Year")
  if (is.na(year)) year <- substr(tx(".//JournalIssue/PubDate/MedlineDate"), 1, 4)
  abs <- xml2::xml_find_all(a, ".//Abstract/AbstractText")
  data.frame(
    pmid = tx(".//MedlineCitation/PMID"),
    doi = tx(".//ArticleIdList/ArticleId[@IdType='doi']"),
    first_author = if (length(authors)) sub(",.*", "", authors[1]) else NA_character_,
    year = suppressWarnings(as.integer(year)),
    journal = tx(".//Journal/ISOAbbreviation"),
    title = tx(".//ArticleTitle"),
    abstract = paste(xml2::xml_text(abs), collapse = " "),
    volume = tx(".//JournalIssue/Volume"),
    issue = tx(".//JournalIssue/Issue"),
    pages = tx(".//Pagination/MedlinePgn"),
    authors = paste(authors, collapse = " and "),
    stringsAsFactors = FALSE
  )
}

#' Build a PubMed query restricted to randomised trials
#'
#' Combines population and intervention blocks with the Cochrane Highly
#' Sensitive Search Strategy (sensitivity- and precision-maximising version,
#' PubMed format).
#'
#' @param population,intervention character vectors of synonyms (OR-ed).
#' @param comparator optional synonyms for the comparator.
#' @return a single query string.
#' @export
build_rct_query <- function(population, intervention, comparator = NULL) {
  blk <- function(x) paste0("(", paste(sprintf("%s[tiab]", shQuote(x, type = "cmd")), collapse = " OR "), ")")
  rct <- paste0("(randomized controlled trial[pt] OR controlled clinical trial[pt] OR ",
                "randomized[tiab] OR placebo[tiab] OR drug therapy[sh] OR randomly[tiab] OR ",
                "trial[tiab] OR groups[tiab]) NOT (animals[mh] NOT humans[mh])")
  parts <- c(blk(population), blk(intervention), if (length(comparator)) blk(comparator), rct)
  paste(parts, collapse = " AND ")
}

.bib_key <- function(first_author, year, used) {
  base <- .ascii(first_author)
  base <- gsub("[^A-Za-z]", "", base)
  base <- tolower(ifelse(is.na(base) | base == "", "anon", base))
  k <- paste0(base, year)
  i <- 0
  while (k %in% used) { i <- i + 1; k <- paste0(base, year, letters[i]) }
  k
}

.bib_escape <- function(x) {
  x <- ifelse(is.na(x), "", x)
  x <- gsub("([&%$#_])", "\\\\\\1", x)
  x
}

#' Convert PubMed records to BibTeX
#'
#' @param recs output of [pubmed_fetch()] or [pubmed_search()].
#' @param keys optional citation keys (default: firstauthorYEAR).
#' @return character vector of BibTeX entries with attribute `keys` (named by
#'   PMID).
#' @export
records_to_bibtex <- function(recs, keys = NULL) {
  used <- character(0)
  ent <- character(nrow(recs))
  ks <- character(nrow(recs))
  for (i in seq_len(nrow(recs))) {
    r <- recs[i, ]
    k <- if (!is.null(keys)) keys[i] else .bib_key(r$first_author, r$year, used)
    used <- c(used, k)
    ks[i] <- k
    f <- c(author = r$authors, title = paste0("{", sub("\\.$", "", r$title), "}"), journal = r$journal,
           year = r$year, volume = r$volume, number = r$issue,
           pages = gsub("-", "--", r$pages), doi = r$doi, pmid = r$pmid)
    f <- f[!is.na(f) & nzchar(f)]
    body <- paste0("  ", names(f), " = {", .bib_escape(f), "}", collapse = ",\n")
    ent[i] <- sprintf("@article{%s,\n%s\n}", k, body)
  }
  attr(ent, "keys") <- stats::setNames(ks, recs$pmid)
  ent
}

#' Write a BibTeX file from PMIDs
#' @param pmids PMIDs.
#' @param path output .bib path.
#' @param append append to an existing file.
#' @return named character vector of citation keys (names are PMIDs).
#' @export
bib_from_pmids <- function(pmids, path, append = FALSE) {
  recs <- pubmed_fetch(pmids)
  b <- records_to_bibtex(recs)
  .write_utf8(paste(b, collapse = "\n\n"), path, append = append)
  attr(b, "keys")
}

.write_utf8 <- function(text, path, append = FALSE) {
  con <- file(path, open = if (append) "ab" else "wb")
  on.exit(close(con))
  writeLines(enc2utf8(paste(text, collapse = "\n")), con, useBytes = TRUE)
  invisible(path)
}

.ascii <- function(x) {
  x <- enc2utf8(as.character(x))
  from <- c("\u00e0","\u00e1","\u00e2","\u00e3","\u00e4","\u00e5","\u00e6","\u00e7","\u00e8","\u00e9",
            "\u00ea","\u00eb","\u00ec","\u00ed","\u00ee","\u00ef","\u00f1","\u00f2","\u00f3","\u00f4",
            "\u00f5","\u00f6","\u00f8","\u00f9","\u00fa","\u00fb","\u00fc","\u00fd","\u00ff","\u00df",
            "\u0107","\u010d","\u0111","\u0142","\u0144","\u0161","\u017a","\u017c","\u017e","\u0131")
  to <- c("a","a","a","a","a","a","ae","c","e","e","e","e","i","i","i","i","n","o","o","o",
          "o","o","o","u","u","u","u","y","y","ss","c","c","d","l","n","s","z","z","z","i")
  low <- tolower(x)
  for (i in seq_along(from)) low <- gsub(from[i], to[i], low, fixed = TRUE)
  low
}
