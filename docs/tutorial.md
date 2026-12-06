# Tutorial: from a research question to a submitted manuscript

This walk-through uses the bundled **synthetic** oncology example: a
prophylactic agent against severe oral mucositis during chemotherapy, with nine
made-up trials. You will build every figure and the manuscript, then swap in
your own data. It takes about 15 minutes.

> The example trials are invented for teaching. Never cite them.

## 0. Get a working environment

The fastest way is to open the repository in **GitHub Codespaces**: on the
repository page, choose *Code → Codespaces → Create codespace on main*. R,
pandoc, LaTeX and every package are installed automatically, and `tsa` is on
the PATH.

To work locally instead:

```bash
git clone https://github.com/htlin222/trial-sequential-analysis-skill
cd trial-sequential-analysis-skill
make install        # installs R packages and the tsaskill package
bin/tsa doctor
```

## 1. Create a project

```bash
bin/tsa init mucositis --outcome binary
```

```
mucositis/
├── config.yml          # question, TSA settings, outputs
└── data/trials.csv     # one row per trial (here: the synthetic example)
```

Open `config.yml`. The settings that decide the answer are under `anticipated`.
Here they are a 20% relative risk reduction, the observed control event
proportion and the observed heterogeneity correction (`d2`).

## 2. Search and screen (for a real project)

```bash
bin/tsa search mucositis '("oral mucositis"[tiab]) AND (cryotherapy[tiab] OR "ice chips"[tiab]) AND randomized controlled trial[pt]'
```

This writes `data/search_results.csv` with PMID, DOI, title, abstract and empty
`include` and `exclusion_reason` columns. The query, date and hit count go into
`config.yml`, and the manuscript's Methods and supplementary search table use
them. When you fill in `include` (TRUE/FALSE) and `exclusion_reason`, the
manuscript also gets PRISMA flow numbers.

In R, `build_rct_query(population = c("oral mucositis"), intervention = c("cryotherapy", "ice chips"))`
adds the Cochrane highly sensitive RCT filter.

## 3. Extract and validate

Fill in `data/trials.csv` (see the [data dictionary](data-dictionary.md)). Add
`pmid` so that trial references are fetched automatically, `rob` for the
low-bias sensitivity analysis, and `source_note` for your audit trail.

```bash
bin/tsa validate mucositis
# OK: 9 trials (2008-2021), outcome binary
```

## 4. Run everything

```bash
bin/tsa all mucositis
```

```
[1/6] Reading and validating data/trials.csv
[2/6] Meta-analysis and trial sequential analysis
Trial sequential analysis (binary, random-effects)
  Trials: 9   Information: 2,523 of RIS 1,926 (131%)
  Pooled RR 0.90; naive 95% CI 0.79 to 1.03 (p = 0.133); TSA-adjusted CI 0.79 to 1.03
  ...
[6/6] Manuscript
Done. Outputs in mucositis/results
```

## 5. Read the TSA figure

![TSA plot of the synthetic example](figures/tsa.png)

Read the figure from left to right, like a story:

1. **Trials 2 to 6 (2009-2015):** the blue cumulative Z-curve is above the dashed
   line at 1.96. A meta-analysis published then would have reported "p < 0.05,
   the agent works".
2. **Red monitoring boundaries:** with so little information (10-50% of the
   RIS), the boundary demands Z of 3 to 6. The curve never reaches it, so the
   early significance was not firm.
3. **Trials 7 to 9:** larger, better-quality trials pull the curve down. It
   passes the vertical line (the RIS, 1,926 participants) without crossing a
   boundary.
4. **Conclusion:** `ris_reached_no_effect`. A 20% relative risk reduction is
   unlikely, and the 2015 "positive" meta-analysis was a false positive.

The amber wedge is the futility region. Inside it, continuing would be unlikely
to show the anticipated effect.

## 6. Check how much the conclusion depends on the assumptions

![Sensitivity heat map](figures/sensitivity.png)

Each cell is one scenario, and the number is the share of the RIS accrued. The
"no effect" conclusion holds when the anticipated RRR is 20% or more. If the
clinically relevant effect is only 10-15%, the evidence is inconclusive.
State this in the Discussion. Reviewers ask for it.

## 7. The manuscript

`results/manuscript.md` (and `.docx` / `.html`) is a complete draft. It
contains a structured abstract, Methods with every TSA parameter, Results with
Tables 1-2, figure legends, a sensitivity table, a TSA reporting checklist and
references (Vancouver by default; set `manuscript.csl` to `ama`, `jco` or
`lancet`). Every number comes from `results/results.json`. Text that needs your
clinical judgement is marked `[AUTHOR: ...]`.

After editing the data, re-run `bin/tsa all`. Edit the manuscript text only
when the numbers are final, or keep your prose in a custom template
(`manuscript.template` in `config.yml`).

## 8. Re-analysing a published meta-analysis

Many oncology meta-analyses report "significant" results based on a few small
trials. To re-check one:

1. Copy the trial-level numbers from its forest plot into `data/trials.csv`,
   with each trial's `year` and `pmid`.
2. Set `anticipated` to the effect the original authors considered clinically
   relevant. If they did not state one, use the low-bias estimate and a range
   in `sensitivity.effects`.
3. Run `bin/tsa all`. If the status is `false_positive_risk` or
   `inconclusive`, you may have a letter to the editor or the start of a
   meta-epidemiological study (see [literature.md](literature.md)).

## 9. Using the R API directly

```r
library(tsaskill)
d   <- read_trials("mucositis/data/trials.csv", "binary")
fit <- run_tsa(d, list(anticipated = list(rrr = 0.2), d2 = "observed"))
fit                                   # printed summary
plot_tsa(fit)                         # ggplot object, customise freely
sens <- tsa_sensitivity(d, list(), effects = list(0.1, 0.2, 0.3))
required_information_size("survival", hr = 0.8, d2 = 0.25)   # events
alpha_boundaries(c(0.25, 0.5, 0.75, 1))                      # 4.33 2.96 2.36 2.01
```

## 10. Survival and continuous outcomes

```bash
bin/tsa demo demo-os --outcome survival        # HR + CI + events; information = events
bin/tsa demo demo-fatigue --outcome continuous # mean, SD, n per arm
```

For time-to-event outcomes, the RIS is a number of **events**, so enter the
total events of both arms in each trial.
