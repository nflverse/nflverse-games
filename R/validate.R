# The last step before the games can be published. Reports all problems at once
# and returns the games unchanged. `previous` are the games published last.
# The number of games isn't checked, because the NFL can extend a season, games
# can be cancelled, and a new schedule can come in parts. `previous` finds games
# that got lost.
validate_games <- function(games, previous = NULL) {
  types <- vapply(games, \(x) class(x)[1], "")
  if (!identical(types, nflversegames_columns)) {
    stop("Invalid games: wrong columns or types.", call. = FALSE)
  }

  problems <- c(
    validate_values(games),
    if (!is.null(previous)) validate_previous(games, previous)
  )
  if (length(problems) > 0) {
    stop(
      "Invalid games:\n",
      paste0("* ", problems, collapse = "\n"),
      call. = FALSE
    )
  }
  games
}

# One line per problem, with the first few games
validate_report <- function(problems, games) {
  problems <- Filter(any, lapply(problems, `%in%`, TRUE))
  vapply(
    names(problems),
    function(name) {
      ids <- games$game_id[problems[[name]]]
      more <- if (length(ids) > 5) paste(" and", length(ids) - 5, "more")
      paste0(name, ": ", toString(utils::head(ids, 5)), more)
    },
    ""
  )
}

validate_values <- function(games) {
  problems <- list()

  for (col in c("game_id", "gsis", "old_game_id", "pfr", "espn", "ftn")) {
    x <- games[[col]]
    problems[[paste("duplicated", col)]] <- !is.na(x) & duplicated(x)
  }
  required <- c(
    "game_id",
    "season",
    "game_type",
    "week",
    "away_team",
    "home_team",
    "location",
    "div_game"
  )
  for (col in required) {
    problems[[paste("missing", col)]] <- is.na(games[[col]])
  }
  for (col in names(fixes_patterns)) {
    x <- games[[col]]
    bad <- !is.na(x) & !grepl(fixes_patterns[[col]], x)
    problems[[paste("invalid", col)]] <- bad
  }

  id <- sprintf(
    "%d_%02d_%s_%s",
    games$season,
    games$week,
    games$away_team,
    games$home_team
  )
  problems[["game_id doesn't match season, week and teams"]] <-
    games$game_id != id

  # each team plays once a week
  n <- nrow(games)
  team <- c(games$away_team, games$home_team)
  twice <- duplicated(paste(games$season, games$week, team))
  problems[["team plays twice in a week"]] <-
    twice[seq_len(n)] | twice[n + seq_len(n)]

  played <- is.na(games[c("away_score", "home_score", "result", "total")])
  problems[["incomplete result"]] <- !rowSums(played) %in% c(0, 4)
  problems[["result doesn't match the score"]] <-
    games$result != games$home_score - games$away_score |
    games$total != games$home_score + games$away_score
  problems[["overtime without result or the other way round"]] <-
    is.na(games$overtime) != is.na(games$result)

  # frozen seasons aren't computed again
  day <- games$gameday
  day[!fixes_is_date(day)] <- NA
  rest <- core_rest(replace(games, "gameday", list(day)))
  differs <- \(x, y) !mapply(identical, x, y)
  problems[["weekday doesn't match gameday"]] <-
    differs(games$weekday, core_weekday(day))
  problems[["rest days don't match the dates"]] <-
    !games$game_id %in% validate_rest_skip &
    (differs(games$away_rest, rest$away) | differs(games$home_rest, rest$home))

  validate_report(problems, games)
}

# After the canceled game 2022_17_BUF_CIN, which isn't in the data
validate_rest_skip <- c("2022_18_NE_BUF", "2022_18_BAL_CIN")

# `gsis` finds games that moved to another week, and `game_id` games that had no
# gsis yet
validate_previous <- function(games, previous) {
  by_gsis <- match(previous$gsis, games$gsis, incomparables = NA)
  by_id <- match(previous$game_id, games$game_id)
  row <- ifelse(is.na(by_gsis), by_id, by_gsis)

  problems <- list(
    "lost game" = is.na(row),
    "lost result" = !is.na(row) &
      !is.na(previous$result) &
      is.na(games$result[row])
  )
  for (col in c("gsis", "old_game_id", "espn", "ftn")) {
    problems[[paste("lost", col)]] <- !is.na(row) &
      !is.na(previous[[col]]) &
      is.na(games[[col]][row])
  }
  validate_report(problems, previous)
}
