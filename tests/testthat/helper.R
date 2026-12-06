ex <- function(o) system.file("extdata", paste0("example_", o, ".csv"), package = "tsaskill")
has_pandoc <- function() nzchar(Sys.which("pandoc"))
