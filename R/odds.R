odds_empty <- function() {
  data.frame(
    gsis = integer(),
    away_moneyline = integer(),
    home_moneyline = integer(),
    spread_line = numeric(),
    away_spread_odds = integer(),
    home_spread_odds = integer(),
    total_line = numeric(),
    under_odds = integer(),
    over_odds = integer(),
    # not part of the games
    is_closing = logical(),
    updated = character()
  )
}

# Updates the odds of the games of the next two weeks, and replaces them once by
# the closing lines. `espn` are the stored ESPN IDs. Odds that are younger than
# `minutes` aren't requested again.
odds_update <- function(
  games,
  espn,
  path = sources_path("odds"),
  now = Sys.time(),
  minutes = 15
) {
  last <- sources_load(odds_empty(), path)
  ids <- espn$espn[match(games$gsis, espn$gsis)]
  todo <- !is.na(ids) & odds_todo(games, last, now, minutes)
  if (!any(todo)) {
    return(last)
  }

  fresh <- sources_try("odds", odds_fetch(ids[todo]))
  if (NROW(fresh) == 0) {
    return(last)
  }
  row <- match(fresh$espn, ids)
  fresh$gsis <- games$gsis[row]
  # after kickoff, everything else can be a live line
  started <- (sources_age(games[row, ], now) >= 0) %in% TRUE
  fresh <- fresh[fresh$is_closing | !started, ]
  fresh$updated <- rep(
    format(now, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    nrow(fresh)
  )
  sources_save(sources_merge(fresh, last), path)
}

odds_todo <- function(games, last, now, minutes) {
  row <- match(games$gsis, last$gsis)
  age <- sources_age(games, now)
  updated <- as.POSIXct(
    last$updated[row],
    format = "%Y-%m-%dT%H:%M:%SZ",
    tz = "UTC"
  )
  is_old <- as.numeric(now) - as.numeric(updated) >= 60 * minutes

  two_weeks <- 14 * 24
  # closing lines can come late, but not years later
  in_time <- age >= -two_weeks & (age <= two_weeks | is.na(row))
  is_final <- last$is_closing[row] %in% TRUE
  in_time %in% TRUE & !is_final & (is.na(row) | is_old)
}

# Only this function calls nflverse.espn, so that tests can replace it
odds_fetch <- function(espn) as.data.frame(nflverse.espn::espn_odds(espn))
