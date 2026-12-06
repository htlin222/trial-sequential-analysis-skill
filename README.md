<p align="center">
  <img src="assets/banner.png" alt="Trial Sequential Analysis (TSA) in R: from PubMed to a publication-ready manuscript" width="100%">
</p>

<h1 align="center">Trial Sequential Analysis (TSA) in R: from data to manuscript</h1>

<p align="center">
  <a href="https://github.com/htlin222/trial-sequential-analysis-skill/actions/workflows/ci.yml"><img alt="R-CMD-check" src="https://github.com/htlin222/trial-sequential-analysis-skill/actions/workflows/ci.yml/badge.svg"></a>
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-blue.svg"></a>
  <img alt="R >= 4.1" src="https://img.shields.io/badge/R-%E2%89%A5%204.1-276DC3?logo=r&logoColor=white">
  <img alt="Tests: 229 passing" src="https://img.shields.io/badge/tests-229%20passing-brightgreen">
  <img alt="Validated against RTSA" src="https://img.shields.io/badge/validated%20against-RTSA%20%7C%20meta-8A2BE2">
  <a href="SKILL.md"><img alt="AI agent skill" src="https://img.shields.io/badge/AI%20agent-skill-orange"></a>
  <a href="https://codespaces.new/htlin222/trial-sequential-analysis-skill?quickstart=1"><img alt="Open in GitHub Codespaces" src="https://github.com/codespaces/badge.svg" height="20"></a>
</p>

<p align="center">
  <b>Is your meta-analysis conclusive, or a false positive?</b><br>
  This repository is an R package, a one-command CLI and an <b>AI agent skill</b> for
  <b>trial sequential analysis</b>. It goes from a PubMed search and a validated
  extraction sheet to Lan-DeMets monitoring boundaries, the required information
  size, publication-ready figures and a Pandoc manuscript with citations.
</p>

---

## Why

Each time a meta-analysis is updated, it runs another significance test on the
accumulating trials. Repeated testing on sparse data produces "significant"
results that later disappear. **Trial sequential analysis (TSA)** adapts the
group-sequential monitoring of a single randomised trial to the cumulative
meta-analysis. It estimates the **required information size (RIS)**, draws
**O'Brien-Fleming alpha-spending boundaries** and a **futility region**, and
answers a question reviewers and guideline panels care about: *do we need more
trials?*

TSA has become common in oncology. More than 280 oncology TSA papers are indexed
in PubMed, and there are more each year ([census](docs/literature.md)). However, most
tools are point-and-click (the Copenhagen Trial Unit Java program), and in a
2023 sample only 13% of published TSAs could be fully reproduced. This project
makes TSA **scripted, reproducible and fast**, and lets an AI agent run it
end to end.

## Features

| Stage | What you get |
|---|---|
| **Search** | `tsa search` runs PubMed E-utilities, writes a screening sheet and a search log. A Cochrane RCT filter helper is included. |
| **Data** | Extraction template, alias-tolerant reader and strict validation (events ≤ n, HR inside its CI, duplicates, years). SE is derived from the CI. |
| **Meta-analysis** | Inverse-variance fixed and random effects (DerSimonian-Laird or REML), I², τ², diversity D², cumulative meta-analysis. |
| **TSA** | Lan-DeMets alpha spending (O'Brien-Fleming or Pocock) by **exact recursive numerical integration** at every look. Non-binding beta-spending futility, heterogeneity-adjusted RIS, TSA-adjusted CI. Supports binary (RR/OR), time-to-event (HR, information = events) and continuous (MD) outcomes. |
| **Sensitivity** | Grid over anticipated effects (including the low risk-of-bias estimate), D² and model, shown as a heat map. |
| **Figures** | TSA plot, forest plot, cumulative forest plot and sensitivity heat map. Colour-blind-safe, 400 dpi, PNG/PDF/SVG/TIFF. |
| **Manuscript** | PRISMA-structured `manuscript.md` with every number filled in, Tables 1-2, a TSA reporting checklist, BibTeX fetched by PMID and a CSL style (Vancouver, AMA, JCO, Lancet). Pandoc produces `.docx`, `.html` and `.pdf`. |
| **Reproducibility** | `results.json`, CSVs of every look and boundary, a cross-check against **RTSA**, 229 unit and end-to-end tests, and CI on Linux, macOS and Windows. |
| **Agent skill** | `SKILL.md` tells Claude, Codex or any coding agent which questions to ask, which commands to run and how to word the conclusion. |

## Example: a "significant" result that does not hold up

![TSA plot: the cumulative Z-curve exceeds 1.96 early but never crosses the O'Brien-Fleming monitoring boundary](docs/figures/tsa.png)

*Synthetic teaching data (nine invented trials).* A meta-analysis published
after trial 2, 3, 4, 5 or 6 would have reported p < 0.05. The **red monitoring
boundaries** show that, with 10-50% of the required information, a Z of 3 to 6
was needed. Later, larger trials pull the curve back, and it passes the RIS
without crossing a boundary. The verdict is that a 20% relative risk reduction
is unlikely, and the early signal was a false positive.

| Forest plot | Sensitivity of the conclusion |
|---|---|
| ![Forest plot with TSA-adjusted confidence interval](docs/figures/forest.png) | ![Heat map of TSA conclusions across anticipated effects and heterogeneity corrections](docs/figures/sensitivity.png) |

The full outputs, including the manuscript (`.docx`), are in
[`examples/`](examples). They cover binary, survival (HR) and continuous
outcomes.

## Quick start

### 1. In the browser: GitHub Codespaces (no installation)

[![Open in GitHub Codespaces](https://github.com/codespaces/badge.svg)](https://codespaces.new/htlin222/trial-sequential-analysis-skill?quickstart=1)

The dev container installs R, pandoc and every package, builds a demo, and
puts `tsa` on the PATH. When the terminal says *Ready*:

```bash
tsa demo my-first-tsa        # end-to-end synthetic example
```

### 2. On your computer

Requirements: R ≥ 4.1 and [pandoc](https://pandoc.org/installing.html) (for docx and html). A LaTeX engine is optional (for PDF).

```bash
git clone https://github.com/htlin222/trial-sequential-analysis-skill
cd trial-sequential-analysis-skill
make install                 # R dependencies + the tsaskill package
bin/tsa doctor               # check the toolchain
bin/tsa demo                 # build ./tsa-demo end to end
```

Or install only the R package:

```r
# install.packages("remotes")
remotes::install_github("htlin222/trial-sequential-analysis-skill")
```

### 3. Your own review in five commands

```bash
bin/tsa init myreview --outcome survival      # binary | survival | continuous
bin/tsa search myreview '"breast neoplasms"[mh] AND pertuzumab AND randomized controlled trial[pt]'
#   screen data/search_results.csv, extract one row per trial into data/trials.csv
bin/tsa validate myreview
bin/tsa all myreview                          # analysis, figures, tables, manuscript.docx
```

The settings that decide the answer live in `myreview/config.yml`: the
anticipated effect, the control event rate, alpha, power and D². See the
[configuration reference](docs/config.md).

## Use it as an AI agent skill

`SKILL.md` follows the agent-skill format (YAML front matter plus instructions),
so the same folder works as a skill for Claude and as instructions for other
coding agents.

<details open>
<summary><b>Claude Code</b></summary>

```bash
git clone https://github.com/htlin222/trial-sequential-analysis-skill ~/.claude/skills/trial-sequential-analysis
cd ~/.claude/skills/trial-sequential-analysis && make install
```

Then ask: *"Run a trial sequential analysis of these trials and draft the manuscript."*
Claude reads `SKILL.md`, asks for the anticipated effect and settings, and runs `bin/tsa`.
</details>

<details>
<summary><b>Claude.ai and the Claude desktop app (upload a skill)</b></summary>

```bash
make skill        # writes trial-sequential-analysis.skill (a zip with SKILL.md at the top level)
```

Upload the file in Claude's skills settings, where your plan and
organisation allow custom skills. The skill needs a code-execution
environment with R. In a sandbox without R, Claude installs `r-base` first.
</details>

<details>
<summary><b>OpenAI Codex, Cursor, Gemini CLI, Aider and other agents</b></summary>

Clone the repository into your project (or add it as a git submodule).
[`AGENTS.md`](AGENTS.md) points the agent to `SKILL.md`. For tools that read a
rules file, add one line: `For trial sequential analysis, follow trial-sequential-analysis-skill/SKILL.md`.
</details>

<details>
<summary><b>Example prompts</b></summary>

- "Is the meta-analysis in this PDF conclusive? Re-run it with trial sequential analysis."
- "Search PubMed for RCTs of G-CSF prophylaxis and febrile neutropenia, then set up a TSA project."
- "Make the TSA figure for these 12 trials with an anticipated HR of 0.80 and a D² of 25%."
- "Write the methods paragraph for the TSA we just ran, Vancouver style."
</details>

## Outputs

```
myreview/results/
├── manuscript.md / .docx / .html      # full draft with citations
├── references.bib  trials.bib  *.csl
├── figures/  tsa  forest  cumulative  sensitivity   (.png, .pdf)
├── results.json                       # every number in the manuscript
├── cumulative_tsa.csv  boundaries.csv  sensitivity.csv
└── rtsa_crosscheck.csv                # boundaries vs the RTSA package
```

## R API

```r
library(tsaskill)
d   <- read_trials("data/trials.csv", "binary")
fit <- run_tsa(d, list(anticipated = list(rrr = 0.20), d2 = "observed"))
fit                                         # conclusion in plain English
plot_tsa(fit)                               # ggplot2 object
tsa_sensitivity(d, list(), effects = list(0.15, 0.2, 0.25, "low_bias"))
required_information_size("survival", hr = 0.80, d2 = 0.25)   # events
alpha_boundaries(c(0.25, 0.5, 0.75, 1))     # 4.333 2.963 2.359 2.014
run_pipeline("config.yml")                  # everything
```

## Validation

The boundaries agree with published O'Brien-Fleming values and with
`RTSA::boundaries()` to 1e-4. The cumulative Z-values and the RIS agree with
`RTSA::RTSA()` on its own data set. The pooled estimates agree with
`meta::metabin()`. A 20,000-run simulation confirms the type I error stays at
5%. Details and the known futility-boundary difference are in
[docs/methods.md](docs/methods.md).

## Documentation

- [Tutorial](docs/tutorial.md): from a question to a manuscript, reading the TSA plot step by step
- [Configuration reference](docs/config.md)
- [Data dictionary and extraction rules](docs/data-dictionary.md)
- [Statistical methods and validation](docs/methods.md)
- [How oncology TSA papers are published](docs/literature.md): a census of 299 PubMed records, designs that get accepted, and quick publication ideas

## FAQ

**How is this different from the Copenhagen TSA software or RTSA?** The
Copenhagen program is a desktop GUI. RTSA is an excellent R engine. This
project adds the whole workflow around the engine (search, validation, figures,
sensitivity analyses, manuscript, agent instructions) and cross-checks its own
boundary engine against RTSA on every run.

**Can I use hazard ratios?** Yes. Set `outcome: survival` and give the HR, its
95% CI and the total events per trial. The information axis is then events.

**What anticipated effect should I use?** Pre-specify it in your protocol: the
minimal clinically important difference, or the effect in trials at low risk of
bias (`low_bias`). Always report the sensitivity grid.

**Does TSA fix bias?** No. It controls random error from repeated testing.
Assess risk of bias, small-study effects and certainty of evidence (GRADE)
separately.

## Citing

Cite the methods papers ([Wetterslev 2008](https://doi.org/10.1016/j.jclinepi.2007.03.013),
[2009](https://doi.org/10.1186/1471-2288-9-86), [2017](https://doi.org/10.1186/s12874-017-0315-7))
and this software ([CITATION.cff](CITATION.cff)). The generated manuscript
already cites them.

## Contributing

Issues and pull requests are welcome. Run `make test` before you open a pull
request. Ideas: network-meta-analysis TSA, Bayesian sequential meta-analysis,
and a Shiny front end.

## License

MIT. The bundled CSL styles come from the
[Citation Style Language project](https://github.com/citation-style-language/styles)
(CC BY-SA 3.0). The example data are synthetic and must not be cited as evidence.

<sub>Keywords: trial sequential analysis, TSA, sequential meta-analysis, required information size, diversity-adjusted information size, Lan-DeMets alpha spending, O'Brien-Fleming boundaries, futility boundaries, cumulative meta-analysis, systematic review, PRISMA, GRADE imprecision, oncology meta-analysis, R package, RTSA, Claude skill, AI agent skill.</sub>
