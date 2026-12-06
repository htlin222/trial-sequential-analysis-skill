# Rebuild examples/ (committed outputs) and docs/figures (README images).
# Run from the repository root: Rscript scripts/build_examples.R
suppressPackageStartupMessages(library(tsaskill))
dir.create("docs/figures", recursive = TRUE, showWarnings = FALSE)
for (o in c("binary", "survival", "continuous")) {
  dir <- file.path("examples", paste0("oncology-", o))
  unlink(dir, recursive = TRUE)
  tsa_init(dir, outcome = o, example = TRUE)
  cfg <- yaml::read_yaml(file.path(dir, "config.yml"))
  cfg$offline <- TRUE
  cfg$figures$formats <- list("png", "pdf")
  cfg$manuscript$formats <- list("docx")
  yaml::write_yaml(cfg, file.path(dir, "config.yml"))
  run_pipeline(file.path(dir, "config.yml"), render = TRUE, quiet = TRUE)
  message("built ", dir)
}
b <- "examples/oncology-binary/results/figures"
for (f in c("tsa", "forest", "cumulative", "sensitivity"))
  file.copy(file.path(b, paste0(f, ".png")), file.path("docs/figures", paste0(f, ".png")), overwrite = TRUE)
file.copy("examples/oncology-survival/results/figures/tsa.png", "docs/figures/tsa_survival.png", overwrite = TRUE)
