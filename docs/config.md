# `config.yml` reference

`tsa init` writes a commented `config.yml`. Relative paths are resolved against
the folder that contains it.

| Key | Values | Default | Notes |
|---|---|---|---|
| `title`, `short_title` | text | - | Manuscript title |
| `authors` | list of `{name, affiliation, orcid}` | - | YAML author block for pandoc |
| `registration` | text | - | e.g. PROSPERO CRD42... |
| `pico.population/intervention/comparator/outcome` | text | - | Used throughout the manuscript |
| `data` | path | `data/trials.csv` | Trial-level sheet ([data dictionary](data-dictionary.md)) |
| `output` | path | `results` | Everything is written here |
| `outcome` | `binary`, `survival`, `continuous` | `binary` | |
| `measure` | `RR`, `OR` (binary) | `RR` | |
| `model` | `random`, `fixed` | `random` | The Z-curve uses this model |
| `tau_method` | `DL`, `REML` | `DL` | Between-trial variance estimator |
| `alpha` | 0-1 | 0.05 | Overall type I error |
| `beta` | 0-1 | 0.20 | Type II error (power = 1 - beta) |
| `side` | 1, 2 | 2 | Two-sided: benefit and harm boundaries |
| `spending` | `OBF`, `Pocock` | `OBF` | Lan-DeMets spending function |
| `futility` | true/false | true | Non-binding beta-spending futility wedge |
| `lower_is_better` | true/false | true | Direction that favours the intervention (sets the sign of the Z-curve) |
| `anticipated.rrr` | 0-1 or `low_bias` | 0.20 | Binary: anticipated relative risk reduction |
| `anticipated.pc` | 0-1 or `observed` | `observed` | Binary: control-group event proportion |
| `anticipated.hr` | >0 or `low_bias` | 0.85 | Survival |
| `anticipated.mean_diff` | number or `low_bias` | - | Continuous: minimal important difference |
| `anticipated.sd` | number or `observed` | `observed` | Continuous: pooled SD |
| `d2` | `observed` or 0-0.95 | `observed` | Heterogeneity correction of the RIS |
| `sensitivity.effects` | list | outcome-specific | Anticipated effects to try (`low_bias` allowed) |
| `sensitivity.d2` | list | `[observed, 0, 0.25, 0.5]` | |
| `sensitivity.models` | list | `[random, fixed]` | Set `sensitivity: false` to skip |
| `search.database/query/date/hits` | - | - | Search log; `tsa search` fills it in |
| `figures.formats` | `png`, `pdf`, `svg`, `tiff` | `[png, pdf]` | 400 dpi raster. PDF needs cairo; on macOS without XQuartz an SVG is written instead |
| `figures.width`, `figures.height` | inches | 7.2, 4.6 | 7.2 in = full page width |
| `manuscript.formats` | `docx`, `html`, `pdf` | `[docx, html]` | pdf needs a LaTeX engine |
| `manuscript.csl` | `vancouver`, `ama`, `jco`, `lancet`, or a `.csl` file name in the project | `vancouver` | Citation style |
| `manuscript.template` | path | bundled | Your own template with `{{fields}}` |
| `offline` | true/false | false | true: never contact PubMed (trial references are left empty) |

## Template fields

A custom manuscript template can use any field that `manuscript_values()`
returns: `{{est}}`, `{{naive_lo}}`, `{{tsa_lo}}`, `{{ris}}`, `{{t_pct}}`,
`{{conclusion}}`, `{{table_cumulative}}`, ... Run
`names(tsaskill::manuscript_values(fit))` in R to list them all.
