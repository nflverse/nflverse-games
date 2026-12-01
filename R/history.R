# The frozen seasons, two csv files per season in inst/extdata/history:
# * {season}.csv has the games without manual fixes and is never edited. 1999-2025
#   are Lee's file, see data-raw/import_history.R. Nothing reads these files,
#   they are there for comparison.
# * fixed_{season}.csv has the games as they are published. Corrections of frozen
#   seasons are edits of this file.
history_dir <- function() {
  system.file("extdata", "history", package = "nflversegames")
}

history_files <- function(dir = history_dir()) {
  list.files(dir, pattern = "^fixed_[0-9]{4}[.]csv$", full.names = TRUE)
}

history_seasons <- function(dir = history_dir()) {
  as.integer(gsub("[^0-9]", "", basename(history_files(dir))))
}

# Values are untouched
history_load <- function(dir = history_dir()) {
  games <- lapply(history_files(dir), csv_read, types = games_columns)
  history_validate(do.call(rbind, games), history_seasons(dir))
}

history_validate <- function(games, seasons) {
  problems <- c(
    "missing seasons" = !setequal(games$season, seasons) ||
      !identical(seasons, seq(1999L, max(seasons))),
    "duplicated game_id" = anyDuplicated(games$game_id) > 0,
    "missing or duplicated gsis" = anyNA(games$gsis) ||
      anyDuplicated(games$gsis) > 0,
    "games that aren't final" = anyNA(games$result)
  )
  if (any(problems)) {
    stop(
      "Invalid history: ",
      toString(names(problems)[problems]),
      call. = FALSE
    )
  }
  games
}
