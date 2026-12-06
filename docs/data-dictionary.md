# Data dictionary: `data/trials.csv`

One row per randomised trial. Column names are matched case-insensitively, and
common aliases are accepted (`events_treatment`, `n_control`, `event.e`,
`hazard_ratio`, `ci_lower`, ...). Create an empty sheet with
`tsa init <dir> --empty --outcome <type>`, or in R with
`write_extraction_template("trials.csv", "survival")`.

| Column | Outcome | Required | Meaning |
|---|---|---|---|
| `study` | all | yes | Trial label shown in plots, e.g. 'KEYNOTE-189 2018' or 'Smith 2015' |
| `year` | all | yes | Publication year (orders the cumulative analysis) |
| `order` | all |  | Optional tie-breaker within a year (1, 2, ...) |
| `pmid` | all |  | PubMed ID (used to build references.bib automatically) |
| `doi` | all |  | DOI (alternative to pmid for the bibliography) |
| `rob` | all |  | Overall risk of bias: low, some, high (RoB 2); used for the low-bias sensitivity analysis |
| `subgroup` | all |  | Optional subgroup label |
| `eI` | binary | yes | Events in the intervention arm |
| `nI` | binary | yes | Participants in the intervention arm |
| `eC` | binary | yes | Events in the control arm |
| `nC` | binary | yes | Participants in the control arm |
| `mI` | continuous | yes | Mean in the intervention arm |
| `sdI` | continuous | yes | SD in the intervention arm |
| `mC` | continuous | yes | Mean in the control arm |
| `sdC` | continuous | yes | SD in the control arm |
| `hr` | survival | yes | Hazard ratio (intervention vs control) |
| `lci` | survival |  | Lower 95% CI of the hazard ratio |
| `uci` | survival |  | Upper 95% CI of the hazard ratio |
| `se_loghr` | survival |  | SE of log(HR); computed from the CI when missing |
| `events` | survival | yes | Total events in both arms (information for time-to-event TSA) |
| `source_note` | all |  | Where the numbers came from (table/figure/page), for the audit trail |

## Validation rules (`tsa validate`)

- Study labels are unique and every row has a publication year between 1900 and next year.
- Binary: events are between 0 and the arm size, and arm sizes are positive. Trials
  with zero events in both arms are kept for the information size but not pooled.
  A trial with a single zero cell gets a 0.5 continuity correction.
- Survival: the HR is positive and lies inside its own CI. `se_loghr` is derived
  from the 95% CI when it is missing. A CI that is asymmetric on the log scale
  (usually a rounding or transcription error) raises a note. Events are positive.
- Continuous: SDs and arm sizes are positive.
- Rows are sorted by `year`, then `order`. This order defines the cumulative looks.

## Extraction tips for oncology outcomes

- **OS/PFS:** extract the HR and 95% CI from the primary analysis (ITT), and the
  total number of events across both arms. With only Kaplan-Meier curves,
  reconstruct the data (Guyot 2012) and note this in `source_note`.
- **Response rate, toxicity (grade >= 3), febrile neutropenia:** binary events / n.
- **Patient-reported outcomes:** continuous mean, SD and n, all on the same
  scale and with the same direction. Set `lower_is_better` in `config.yml`.
- Prefer the most mature data cut, and record which one you used in `source_note`.
