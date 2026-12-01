read_current <- function(name, empty) {
  path <- system.file(
    "extdata",
    "current",
    paste0(name, ".csv"),
    package = "nflversegames"
  )
  sources_load(empty, path)
}
