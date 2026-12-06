---
name: trial-sequential-analysis
description: Run a publication-ready trial sequential analysis (TSA) of a meta-analysis in R, end to end - PubMed search and BibTeX, extraction sheet, meta-analysis, Lan-DeMets monitoring and futility boundaries, required information size, sensitivity analyses, figures, and a Pandoc manuscript with citations. Use when someone asks for TSA, trial sequential analysis, required information size, monitoring boundaries, whether a meta-analysis is conclusive or a false positive, or wants to re-check a published meta-analysis (oncology or any field).
---

# Trial sequential analysis, from data to manuscript

This skill drives the `tsaskill` R package in this folder. Everything runs through
one command, `tsa`, and one project folder holding `config.yml` and
`data/trials.csv`. Outputs land in `<project>/results/`.

## 0. Setup (once per machine)

```bash
cd <this skill folder>
make install          # R package + dependencies (needs R >= 4.1; pandoc for docx/html)
bin/tsa doctor        # checks R packages, pandoc, LaTeX
```

If `make` is unavailable: `Rscript -e 'install.packages(c("ggplot2","yaml","jsonlite","scales","curl","xml2","RTSA","ragg","svglite","testthat"))'`
then `R CMD INSTALL .`. Without installing, `bin/tsa` still works from this
folder (it sources `R/`).

## 1. Decide the question with the user (ask, do not guess)

These choices change the result; confirm them before running, and write them
into `config.yml`:

| Setting | Ask | Default |
|---|---|---|
| `outcome` | binary (events/n), survival (HR + CI + events) or continuous (mean, SD, n)? | binary |
| `anticipated` | Minimal clinically relevant effect: RRR, HR or mean difference. Prefer a protocol value; `low_bias` uses low risk-of-bias trials | RRR 20% / HR 0.85 |
| `anticipated.pc` | Control event proportion (binary) | observed |
| `alpha`, `beta` | Type I error and power | 0.05, 80% |
| `d2` | Heterogeneity correction | observed D² |
| `model` | random or fixed | random (DL) |

State plainly when TSA settings are chosen post hoc: it must be reported.

## 2. Workflow

```bash
bin/tsa init myreview --outcome binary          # project with example data (add --empty for a blank sheet)
bin/tsa search myreview '<PubMed query>'         # optional: writes data/search_results.csv + search log
#   screen: fill include (TRUE/FALSE) and exclusion_reason in data/search_results.csv
#   extract: one row per trial in data/trials.csv (see docs/data-dictionary.md)
bin/tsa validate myreview                        # schema and plausibility checks
bin/tsa all myreview                             # analysis, figures, tables, manuscript (+docx/html)
```

For a query, `build_rct_query(population, intervention)` in R adds the Cochrane
RCT filter. Re-analysing a published meta-analysis ("low-hanging fruit"): type
the trial-level numbers from its forest plot into `data/trials.csv`, add each
trial's `pmid`, and set `anticipated` from the paper's own assumptions plus a
sensitivity range.

### Data extraction rules

- One row per trial; `study` unique, `year` = publication year (orders the looks); `order` breaks ties.
- Binary: `eI,nI,eC,nC`. Survival: `hr` with `lci,uci` (or `se_loghr`) and total `events`. Continuous: `mI,sdI,nI,mC,sdC,nC`.
- Add `rob` (low/some/high) to enable the low-bias anticipated effect, `pmid` for automatic trial references, and `source_note` (table/figure/page) for the audit trail.
- Never invent numbers. If a value is not reported, leave the trial out and say why, or derive it with a documented method (Tierney 2007 for HR; Guyot 2012 for Kaplan-Meier curves).

## 3. Read the results before reporting them

Open `results/results.json` and `results/figures/tsa.png`. The `conclusion.status` field is one of:

| status | meaning to report |
|---|---|
| `benefit` / `harm` | Z-curve beyond the monitoring boundary at the last look: firm evidence (random error only) |
| `futility` | Z-curve inside the futility wedge: the anticipated effect is rejected |
| `ris_reached_no_effect` | RIS reached without crossing: effect of that size unlikely |
| `false_positive_risk` | p < 0.05 but boundary not crossed: possible false positive |
| `inconclusive` | neither threshold crossed, RIS not reached: more trials needed |

Then check `results/sensitivity.csv` (and `figures/sensitivity.png`): if the
status changes across plausible anticipated effects, say so in the Discussion.
`results/rtsa_crosscheck.csv` compares the boundaries with the RTSA package;
differences above 0.001 at looks RTSA does not cap are a bug to report.

## 4. Manuscript

`results/manuscript.md` is a full draft (abstract, methods, results, tables,
figure legends, TSA reporting checklist, references via `references.bib` +
`trials.bib`, CSL style from `manuscript.csl` in config). Every number comes
from the analysis. Fill each `[AUTHOR: ...]` marker with the user, never with
invented clinical claims. Re-render after edits:

```bash
bin/tsa render myreview      # docx + html (pdf when a LaTeX engine exists)
```

## 5. Hand-over checklist

- [ ] `bin/tsa validate` passes; extraction double-checked against sources
- [ ] TSA settings stated and justified (pre-specified or post hoc)
- [ ] TSA figure, forest plot, cumulative forest, sensitivity heat map attached
- [ ] Conclusion wording matches `conclusion.status`
- [ ] Limitations: TSA controls random error only, not bias or heterogeneity sources
- [ ] All `[AUTHOR: ...]` markers resolved

## Reference

- R API: `run_tsa()`, `tsa_sensitivity()`, `plot_tsa()`, `required_information_size()`, `alpha_boundaries()`, `beta_boundaries()`, `pubmed_search()`, `bib_from_pmids()`, `run_pipeline()`.
- `docs/tutorial.md` - step-by-step tutorial; `docs/config.md` - every config key; `docs/methods.md` - the statistics; `docs/literature.md` - how oncology TSA papers are published.
