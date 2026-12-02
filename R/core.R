# The core needs only the NFL API. No other source can block it.
core_fetch <- function(seasons, started = nflreadr::most_recent_season()) {
  games <- lapply(seasons, api_fetch_games)
  empty <- vapply(games, is.null, logical(1))
  # a season that hasn't started may not be scheduled yet
  failed <- seasons[empty & seasons <= started]
  if (length(failed) > 0) {
    stop(
      "Got no games from the API. Seasons: ",
      toString(failed),
      call. = FALSE
    )
  }
  if (all(empty)) {
    return(merge_fill(data.frame()))
  }
  do.call(rbind, lapply(games[!empty], core_parse))
}

# The seasons after the history. There are none between the freeze of a season
# and the new league year.
core_seasons <- function(
  frozen = history_seasons(),
  latest = nflreadr::most_recent_season(roster = TRUE)
) {
  first <- max(frozen) + 1L
  if (latest < first) integer() else first:latest
}

# Input are the games of one full season from api_fetch_games(), because the
# date of undated games needs all games of the season.
core_parse <- function(games) {
  teams <- do.call(rbind, strsplit(games$nflverse_id, "_", fixed = TRUE))
  kickoff <- core_kickoff(games$date, games$time)
  final <- startsWith(games$status, "FINAL") %in% TRUE
  venues <- venues_join(games$venue_id, games$venue)

  # undated games need the date of the others, see core_fill_gameday()
  out <- data.frame(
    game_id = games$nflverse_id,
    season = as.integer(games$season),
    game_type = ifelse(games$week_type == "CONF", "CON", games$week_type),
    week = as.integer(games$week),
    gameday = kickoff$gameday,
    weekday = NA_character_,
    gametime = kickoff$gametime,
    away_team = teams[, 3],
    away_score = core_if_final(games$away_score, final),
    home_team = teams[, 4],
    home_score = core_if_final(games$home_score, final),
    location = ifelse(games$neutral_site, "Neutral", "Home"),
    result = core_if_final(games$home_score - games$away_score, final),
    total = NA_integer_,
    overtime = core_if_final(games$overtime, final),
    old_game_id = games$elias,
    gsis = as.integer(games$gsis),
    away_rest = NA_integer_,
    home_rest = NA_integer_,
    div_game = as.integer(games$div_game),
    # the roof of a retractable stadium is unknown until the gamebook is parsed
    roof = ifelse(venues$roof == "retractable", NA_character_, venues$roof),
    surface = venues$surface,
    stadium_id = venues$stadium_id,
    stadium = gsub("\u00ae", "", games$venue, fixed = TRUE),
    v1_api_id = games$v1_api_id
  )

  out$gameday <- core_fill_gameday(out)
  out
}

# Everything that depends on other columns. Runs after the fixes, so that it
# follows a fixed date or score.
core_compute <- function(games) {
  games$weekday <- core_weekday(games$gameday)
  games$result <- games$home_score - games$away_score
  games$total <- games$home_score + games$away_score
  rest <- core_rest(games)
  games$away_rest <- rest$away
  games$home_rest <- rest$home

  # as in Lee's data
  i <- order(
    games$season,
    games$week,
    games$gameday,
    games$gametime,
    games$home_team
  )
  games <- games[i, ]
  rownames(games) <- NULL
  games
}

# The API has scores and overtime of unplayed and live games
core_if_final <- function(x, final) {
  ifelse(final, as.integer(x), NA_integer_)
}

# The API has UTC, where games at night are on the next day
core_kickoff <- function(date, time) {
  utc <- as.POSIXct(time, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  gameday <- format(utc, "%Y-%m-%d", tz = "America/New_York")
  list(
    gameday = ifelse(is.na(gameday), date, gameday),
    gametime = format(utc, "%H:%M", tz = "America/New_York")
  )
}

# Undated games of the regular season get the Sunday of their week. The time
# stays NA.
core_fill_gameday <- function(games) {
  reg <- games$game_type == "REG"
  undated <- is.na(games$gameday)
  if (!any(undated & reg)) {
    return(games$gameday)
  }

  # weeks run from Tuesday to Monday, so Sunday is the 6th day
  day <- as.Date(games$gameday)
  sunday <- day - (as.POSIXlt(day)$wday - 2) %% 7 + 5
  week_1 <- (sunday - 7 * (games$week - 1))[reg & !undated]
  if (length(week_1) == 0) {
    stop("No game of the season has a date.", call. = FALSE)
  }
  week_1 <- as.Date(names(which.max(table(week_1))))

  fill <- format(week_1 + 7 * (games$week - 1))
  ifelse(undated & reg, fill, games$gameday)
}

# not weekdays(), because that depends on the locale
core_weekday <- function(gameday) {
  days <- c(
    "Sunday",
    "Monday",
    "Tuesday",
    "Wednesday",
    "Thursday",
    "Friday",
    "Saturday"
  )
  days[as.POSIXlt(as.Date(gameday))$wday + 1]
}

# Days since the last game. Before the first game of a season it's one week per
# week of the season.
core_rest <- function(games) {
  n <- nrow(games)
  team <- c(games$away_team, games$home_team)
  season <- rep(games$season, 2)
  week <- rep(games$week, 2)
  day <- rep(as.integer(as.Date(games$gameday)), 2)

  i <- order(season, team, day, week)
  first <- !duplicated(paste(season, team)[i])
  rest <- c(NA_integer_, diff(day[i]))
  rest[first] <- 7L * week[i][first]
  # a game without a date has no rest days
  rest[is.na(day[i])] <- NA_integer_

  out <- integer(2 * n)
  out[i] <- as.integer(rest)
  list(away = out[seq_len(n)], home = out[n + seq_len(n)])
}
