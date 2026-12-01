# The frozen seasons, one csv file per season in inst/extdata/history. 1999-2025
# are Lee's file, see data-raw/import_history.R. The files are never edited, so
# that every fix can be reverted.
history_dir <- function() {
  system.file("extdata", "history", package = "nflversegames")
}

history_files <- function(dir = history_dir()) {
  list.files(dir, pattern = "^[0-9]{4}[.]csv$", full.names = TRUE)
}

history_seasons <- function(dir = history_dir()) {
  as.integer(sub("[.]csv$", "", basename(history_files(dir))))
}

# Values are untouched
history_load <- function(dir = history_dir()) {
  # the two columns of Lee's file that are dropped
  types <- c(games_columns, nfl_detail_id = "character", pff = "integer")

  files <- history_files(dir)
  games <- do.call(rbind, lapply(files, csv_read, types = types))
  seasons <- history_seasons(dir)
  history_validate(games[names(games_columns)], seasons)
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
