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

# `history` has the fixed files, so only the current seasons get sources and
# fixes. `core` is the output of core_parse() and `sources` a list of stored
# sources.
merge_games <- function(history, core, sources, fixes) {
  both <- intersect(history$season, core$season)
  if (length(both) > 0) {
    stop(
      "Seasons in the history and in the core: ",
      toString(both),
      call. = FALSE
    )
  }
  fixes_check_seasons(fixes, unique(history$season))

  games <- rbind(history, merge_current(core, sources, fixes))
  rownames(games) <- NULL
  games
}

merge_current <- function(core, sources, fixes) {
  games <- merge_fill(merge_sources(core, sources))

  # `pfr` follows a fixed date or team, but a fix of `pfr` itself wins
  is_pfr <- fixes$column == "pfr"
  games <- fixes_apply(games, fixes[!is_pfr, ])
  games$pfr <- pfr_guess(games$gameday, games$home_team)
  games <- fixes_apply(games, fixes[is_pfr, ])

  core_compute(games)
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
