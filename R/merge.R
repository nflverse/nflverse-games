# The columns of the games data, with the types of Lee's file
games_columns <- c(
  game_id = "character",
  season = "integer",
  game_type = "character",
  week = "integer",
  gameday = "character",
  weekday = "character",
  gametime = "character",
  away_team = "character",
  away_score = "integer",
  home_team = "character",
  home_score = "integer",
  location = "character",
  result = "integer",
  total = "integer",
  overtime = "integer",
  old_game_id = "character",
  gsis = "integer",
  pfr = "character",
  espn = "character",
  ftn = "integer",
  away_rest = "integer",
  home_rest = "integer",
  away_moneyline = "integer",
  home_moneyline = "integer",
  spread_line = "numeric",
  away_spread_odds = "integer",
  home_spread_odds = "integer",
  total_line = "numeric",
  under_odds = "integer",
  over_odds = "integer",
  div_game = "integer",
  roof = "character",
  surface = "character",
  temp = "integer",
  wind = "integer",
  away_qb_id = "character",
  home_qb_id = "character",
  away_qb_name = "character",
  home_qb_name = "character",
  away_coach = "character",
  home_coach = "character",
  referee = "character",
  stadium_id = "character",
  stadium = "character"
)

# `core` is the output of core_parse() and `sources` a list of stored sources
merge_games <- function(history, core, sources, fixes) {
  both <- intersect(history$season, core$season)
  if (length(both) > 0) {
    stop(
      "Seasons in the history and in the core: ",
      toString(both),
      call. = FALSE
    )
  }

  core <- merge_sources(core, sources)
  core <- merge_fill(core)
  games <- rbind(history[names(games_columns)], core)

  # `pfr` follows a fixed date or team, but a fix of `pfr` itself wins
  is_pfr <- fixes$column == "pfr"
  games <- fixes_apply(games, fixes[!is_pfr, ])
  is_core <- games$season %in% core$season
  games$pfr[is_core] <- pfr_guess(
    games$gameday[is_core],
    games$home_team[is_core]
  )
  games <- fixes_apply(games, fixes[is_pfr, ])

  merge_rest(core_compute(games), history)
}

# Adds the columns of the sources by `gsis`. A value of the core stays if the
# source has none.
merge_sources <- function(core, sources) {
  for (source in sources) {
    row <- match(core$gsis, source$gsis)
    for (col in setdiff(names(source), "gsis")) {
      value <- source[[col]][row]
      if (col %in% names(core)) {
        value <- ifelse(is.na(value), core[[col]], value)
      }
      core[[col]] <- value
    }
  }
  core
}

# Columns without source are NA, and internal columns are dropped
merge_fill <- function(core) {
  for (col in setdiff(names(games_columns), names(core))) {
    core[[col]] <- rep(
      as.vector(NA, mode = games_columns[[col]]),
      nrow(core)
    )
  }
  core[names(games_columns)]
}

# In these seasons, Lee's file has rest days of the dates before rescheduling
merge_rest_wrong <- c(2019L, 2021L)

# Rest days in Lee's file that don't follow from the dates stay as they are,
# unless they are known to be wrong or a fix changed them.
merge_rest <- function(games, history) {
  row <- match(history$game_id, games$game_id)
  before <- core_rest(history)
  for (side in c("away", "home")) {
    col <- paste0(side, "_rest")
    keep <- mapply(identical, games[[col]][row], before[[side]]) &
      !history$season %in% merge_rest_wrong
    games[[col]][row[keep]] <- history[[col]][keep]
  }
  games
}
