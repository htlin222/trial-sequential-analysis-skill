# Instructions for AI coding agents

This repository is an agent skill for trial sequential analysis (TSA).
Read [SKILL.md](SKILL.md) before doing anything: it holds the workflow, the
questions to ask the user, and how to read the results.

- Run everything through `bin/tsa` (`tsa help`). Install once with `make install`.
- Never invent trial data or clinical claims. Every number in a manuscript must
  come from `results/results.json`.
- After changing R code, run `make test` (about 2 minutes) and keep it green.
- Figures follow `theme_tsa()`: Okabe-Ito colours, 7.2 in wide, 400 dpi.
