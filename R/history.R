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

# Writes both files of a season and drops its fixes. `core` and `sources` are the
# ones of merge_games(), `published` the games published last and `gamebook` the
# stored gamebooks.
history_freeze <- function(
  season,
  core,
  sources,
  published,
  gamebook,
  today = Sys.Date(),
  dir = file.path("inst", "extdata", "history"),
  fixes_path = file.path("inst", "fixes.dcf")
) {
  if (!identical(as.integer(season), history_next(dir))) {
    stop("Season ", season, " isn't the next one to freeze.", call. = FALSE)
  }
  fixes <- fixes_load(fixes_path)
  original <- merge_current(core, sources, fixes[0, ])
  fixed <- merge_current(core, sources, fixes)

  validate_games(fixed)
  if (!setequal(fixed$season, season)) {
    stop("There are games of other seasons.", call. = FALSE)
  }
  missing <- history_missing(fixed, gamebook, today)
  if (length(missing) > 0) {
    stop(
      "Season ",
      season,
      " isn't complete. Missing: ",
      toString(missing),
      ".",
      call. = FALSE
    )
  }
  published <- published[published$season == season, ]
  rownames(published) <- NULL
  if (!identical(fixed, published)) {
    stop("The games differ from the published ones.", call. = FALSE)
  }

  history_save(original, file.path(dir, paste0(season, ".csv")))
  history_save(fixed, file.path(dir, paste0("fixed_", season, ".csv")))
  lines <- readLines(fixes_path, encoding = "UTF-8")
  writeLines(fixes_drop_season(lines, season), fixes_path, useBytes = TRUE)
  invisible(fixed)
}

history_next <- function(dir = history_dir()) max(history_seasons(dir)) + 1L

# What the games of a season need before it can be frozen. The API only has
# playoff games whose teams are known, so without the Super Bowl a season can
# look complete between two rounds.
history_missing <- function(games, gamebook, today) {
  cols <- c("result", "roof", "away_qb_id", "home_qb_id", "referee")
  missing <- cols[colSums(is.na(games[cols])) > 0]

  sb <- games[games$game_type %in% "SB", ]
  if (nrow(sb) != 1) {
    return(c("the Super Bowl", missing))
  }
  if (!sb$gsis %in% gamebook$gsis) {
    return(c("the gamebook of the Super Bowl", missing))
  }
  # gamebooks can be corrected
  early <- today < as.Date(sb$gameday) + 3
  if (early || gamebook_todo(sb, gamebook, today)) {
    missing <- c("the final check of the Super Bowl's gamebook", missing)
  }
  missing
}

history_save <- function(games, path) {
  # the csv file must give the same games again
  tmp <- tempfile("save_", tmpdir = dirname(path))
  on.exit(unlink(tmp))
  utils::write.csv(
    games,
    tmp,
    row.names = FALSE,
    eol = "\n",
    fileEncoding = "UTF-8"
  )
  if (!identical(csv_read(tmp, games_columns), games)) {
    stop("The csv file doesn't equal the games.", call. = FALSE)
  }
  file.rename(tmp, path)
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
