# How trial sequential analyses are published in oncology

This note summarises how TSA papers in oncology are designed, reported and
published, so that a new project starts from what reviewers and editors already
accept. It combines a PubMed census of oncology TSA papers with the core
methodological literature.

## 1. Census of oncology TSA papers (PubMed, 7 December 2026)

Query: `"trial sequential analysis"[Title/Abstract] AND (cancer OR oncology OR
tumor OR tumour OR carcinoma OR lymphoma OR myeloma OR leukemia OR leukaemia OR
neoplasm* OR chemotherapy OR radiotherapy)[Title]`. The query returned **299
records**. The full list is in [`data/oncology_tsa_pubmed.csv`](data/oncology_tsa_pubmed.csv),
with PMID, DOI, journal and title for each.

**Growth.** Before 2017 there were 2 or fewer papers a year. From 2018 there
were 22 to 46 a year: 28 in 2018, 29 in 2020, 30 in 2023, 34 in 2024, 36 in
2025 and 46 in 2026 (to 7 December).

**Where they appear.** Most are in broad-scope or open-access oncology
journals. The most frequent were Medicine (Baltimore) with 15, Frontiers in
Oncology 14, International Journal of Surgery 11, Frontiers in Pharmacology 10,
BMC Cancer 9, the Cochrane Database of Systematic Reviews 8 and Oncotarget 7.
A smaller set reached high-visibility journals, for example:

| Year | Journal | Topic | DOI |
|---|---|---|---|
| 2011 | Lancet Oncology | Antihypertensive drugs and cancer risk (network MA + TSA, 324,168 participants) | [10.1016/S1470-2045(10)70260-6](<https://doi.org/10.1016/S1470-2045(10)70260-6>) |
| 2011 | Cochrane | Transarterial (chemo)embolisation for unresectable HCC | [10.1002/14651858.CD004787.pub2](https://doi.org/10.1002/14651858.CD004787.pub2) |
| 2019 | JAMA Network Open | Chemoradiotherapy regimens in nasopharyngeal carcinoma | [10.1001/jamanetworkopen.2019.13619](https://doi.org/10.1001/jamanetworkopen.2019.13619) |
| 2021 | JAMA Network Open | Sodium thiosulfate and platinum ototoxicity | [10.1001/jamanetworkopen.2021.18895](https://doi.org/10.1001/jamanetworkopen.2021.18895) |
| 2019 | Crit Rev Oncol Hematol | Moderate hypofractionation in prostate cancer | [10.1016/j.critrevonc.2019.04.012](https://doi.org/10.1016/j.critrevonc.2019.04.012) |
| 2025 | Ann Surg Oncol | Neoadjuvant chemotherapy vs upfront surgery, locally advanced colon cancer | [10.1245/s10434-025-17640-y](https://doi.org/10.1245/s10434-025-17640-y) |
| 2025 | Cancer Treat Rev | Topical oestrogen during adjuvant endocrine therapy | [10.1016/j.ctrv.2025.102880](https://doi.org/10.1016/j.ctrv.2025.102880) |
| 2026 | Br J Surg | Prophylactic central neck dissection in papillary thyroid cancer | [10.1093/bjs/znag168](https://doi.org/10.1093/bjs/znag168) |
| 2026 | Am J Clin Oncol | Chemotherapy added to first-line EGFR-TKI in EGFR-mutant NSCLC | [10.1097/COC.0000000000001393](https://doi.org/10.1097/COC.0000000000001393) |

**What they report.** These shares come from simple keyword matching of titles
and abstracts, so they are approximate. GRADE was mentioned in 28%.
Survival-type terms (overall survival, hazard ratio, progression-free) appeared
in 33%. Network meta-analysis appeared in 2%. Meta-epidemiological designs
were rare (about 1%).

## 2. Designs that get published

1. **Updated meta-analysis + TSA on a live clinical question.** This is the
   most common design. Examples are supportive care (oral cryotherapy for
   mucositis, [10.3390/curroncol28040250](https://doi.org/10.3390/curroncol28040250)),
   adding chemotherapy to targeted therapy, and surgical extent. TSA is the
   section that tells the reader whether more trials are needed.
2. **TSA of safety outcomes.** Examples are fatal adverse events and immune
   checkpoint inhibitor toxicity
   ([10.1016/j.clon.2024.06.056](https://doi.org/10.1016/j.clon.2024.06.056)).
   Event rates are low, so a positive conventional meta-analysis is often
   under-powered, and TSA shows this.
3. **Meta-epidemiological re-analysis.** This design takes every "apparently
   conclusive" meta-analysis in a field and re-tests it with TSA. It was done for
   neonatology ([Brok et al. 2009](https://doi.org/10.1093/ije/dyn188)). In oncology it was done for multiple myeloma, where
   Miladinovic et al. showed that conclusions depend on the anticipated effect
   and power ([Miladinovic et al. 2013](https://doi.org/10.1016/j.cct.2012.12.006)).
   Other cancers remain open. This design needs no new data collection beyond
   the forest plots of published meta-analyses.
4. **Reporting and reproducibility studies of TSA itself.** In METSA, half of
   the reviews did not pre-specify TSA, and 41% of dichotomous analyses did not
   report the control event proportion ([Riberholt et al. 2024](https://doi.org/10.1186/s12874-024-02318-y)). Among 98 reviews published in 2023,
   only 13% of TSAs could be fully reproduced ([Xing et al. 2025](https://doi.org/10.1186/s13063-025-08799-6)). An oncology-specific
   version of either study has not been published.
5. **TSA as the GRADE imprecision judgement.** TSA and GRADE often disagree on
   imprecision ([Castellini et al. 2018](https://doi.org/10.1186/s13643-018-0770-1)). Reporting both is increasingly expected.

## 3. What reviewers check (build these in from day one)

- **Pre-specification.** Put alpha, beta, the anticipated effect, the control
  event proportion, the heterogeneity correction and the model in the PROSPERO
  protocol. Post hoc settings must be labelled as such.
- **A defensible anticipated effect.** Use the minimal clinically important
  difference, or the effect in low risk-of-bias trials. Do not use the observed
  pooled effect as the only scenario, because it makes the RIS circular. Give a
  sensitivity range: this pipeline's `sensitivity` block and heat map.
- **Every TSA parameter reported.** This pipeline writes a TSA reporting
  checklist into the manuscript, covering the METSA items.
- **Software and reproducibility.** Name the software and share the data.
  `results/results.json`, the CSVs and this repository make the analysis
  re-runnable.
- **Correct interpretation.** TSA controls random error only. Bias,
  small-study effects and clinical heterogeneity still need risk-of-bias
  assessment, funnel plots and subgroup analyses ([Wetterslev et al. 2017](https://doi.org/10.1186/s12874-017-0315-7)).
- **Time-to-event outcomes.** For OS and PFS, the information is the number of
  events, not participants. Extract HRs as Tierney et al. describe
  ([Tierney et al. 2007](https://doi.org/10.1186/1745-6215-8-16)), or reconstruct the data from Kaplan–Meier curves
  ([Guyot et al. 2012](https://doi.org/10.1186/1471-2288-12-9)).
- **Scrutiny of positive conclusions.** In oncology meta-analyses in
  high-impact journals, industry funding was associated with favourable
  conclusions ([Haslam et al. 2023](https://doi.org/10.1001/jamanetworkopen.2023.18877)). A TSA framed as "is the evidence conclusive, and
  are further trials needed?" answers that scrutiny directly.

## 4. Fast, low-risk publication ideas

| Idea | Data needed | Typical venue |
|---|---|---|
| Re-test the "apparently conclusive" meta-analyses of one tumour type (AML, lymphoma, NSCLC immunotherapy...) | Forest-plot numbers from published MAs | J Clin Epidemiol, BMC Med Res Methodol, Res Synth Methods, Crit Rev Oncol Hematol |
| Reporting quality of TSA in oncology meta-analyses (METSA items) | The 299-record census in `docs/data/` as a sampling frame | Systematic Reviews, BMJ Open, J Clin Epidemiol |
| Letter to the editor: TSA of a recent high-profile oncology MA | That paper's forest plot | The journal that published it |
| Your own updated MA with pre-registered TSA | New extraction | Oncology specialty journals |
| TSA of rare but serious harms (fatal AEs, cardiotoxicity) | AE tables of RCTs | Oncology or drug-safety journals |

Venues are suggestions based on where comparable work has appeared. Check each
journal's current scope and article types before submitting.

## Core methods references

- TSA introduced: [Wetterslev et al. 2008](https://doi.org/10.1016/j.jclinepi.2007.03.013)
- Spurious results without TSA: [Brok et al. 2008](https://doi.org/10.1016/j.jclinepi.2007.10.007), [Thorlund et al. 2009](https://doi.org/10.1093/ije/dyn179), [Brok et al. 2009](https://doi.org/10.1093/ije/dyn188)
- Diversity D² and heterogeneity-adjusted RIS: [Wetterslev et al. 2009](https://doi.org/10.1186/1471-2288-9-86)
- Review, history and criticism: [Wetterslev et al. 2017](https://doi.org/10.1186/s12874-017-0315-7)
- Alpha spending: [Lan & DeMets 1983](https://doi.org/10.1093/biomet/70.3.659); O'Brien & Fleming 1979 (Biometrics 35:549-556); [Pogue & Yusuf 1997](<https://doi.org/10.1016/s0197-2456(97)00051-2>)
- Software: [TSA user manual, Thorlund et al. 2017](https://ctu.dk/tsa/); [RTSA R package](https://CRAN.R-project.org/package=RTSA)

Full BibTeX entries are in [`inst/templates/references.bib`](../inst/templates/references.bib).
