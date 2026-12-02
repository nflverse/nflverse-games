gamebook_empty <- function() {
  data.frame(
    gsis = integer(),
    roof = character(),
    temp = integer(),
    wind = integer(),
    away_qb_id = character(),
    home_qb_id = character(),
    away_qb_name = character(),
    home_qb_name = character(),
    referee = character(),
    # the day of the last attempt, isn't part of the games
    fetched = character()
  )
}

# Adds the gamebooks of finished games to the stored values. `wait` are the
# seconds between two requests.
gamebook_update <- function(
  games,
  path = sources_path("gamebook"),
  today = Sys.Date(),
  wait = 2
) {
  out <- sources_load(gamebook_empty(), path)
  todo <- games[gamebook_todo(games, out, today), ]

  rosters <- lapply(
    stats::setNames(nm = unique(todo$season)),
    \(season) sources_try("rosters", gamebook_rosters(season))
  )
  for (i in seq_len(nrow(todo))) {
    if (i > 1) {
      Sys.sleep(wait)
    }
    game <- todo[i, ]
    roster <- rosters[[as.character(game$season)]]
    # in a list, because there may be no gamebook yet
    book <- sources_try("gamebook", list(gamebook_fetch(game$v1_api_id)))
    if (is.null(book)) {
      # the source is down or refuses, so don't ask for the other games
      break
    }
    fresh <- sources_try(
      "gamebook",
      gamebook_game(game, book[[1]], roster, today)
    )
    # from two days after the game on, the game is asked for once a day and not
    # in every run, see gamebook_todo()
    if (is.null(fresh) && today - as.Date(game$gameday) >= 2) {
      fresh <- gamebook_attempt(game$gsis, today)
    }
    out <- sources_merge(fresh, out)
  }
  csv_write(out, path)
}

gamebook_attempt <- function(gsis, today) {
  out <- gamebook_empty()[1, ]
  rownames(out) <- NULL
  out$gsis <- gsis
  out$fetched <- format(today)
  out
}

# Final games without stored values. Afterwards, they are read again once a day
# while something is missing, and once after three days, because gamebooks can
# be corrected. Both stop after two weeks. From two days after the game on,
# gamebook_update() also stores attempts without values, so that this applies.
gamebook_todo <- function(games, stored, today) {
  row <- match(games$gsis, stored$gsis)
  fetched <- as.Date(stored$fetched[row])
  gameday <- as.Date(games$gameday)
  age <- as.numeric(today - gameday)

  complete <- !is.na(stored$away_qb_id[row]) &
    !is.na(stored$home_qb_id[row]) &
    !is.na(stored$referee[row])
  incomplete <- !complete & fetched < today
  recheck <- age >= 3 & fetched < gameday + 3
  again <- age <= 14 & (incomplete | recheck)

  final <- !is.na(games$result) & !is.na(games$gsis)
  final & (is.na(row) | again %in% TRUE)
}

# Values of one game, or NULL if there's no gamebook yet
gamebook_game <- function(game, book, roster, today) {
  if (is.null(book)) {
    return(NULL)
  }
  # in Australia, the local date is a day later
  days <- abs(as.Date(book$gameday) - as.Date(game$gameday))
  if (!days %in% 0:1) {
    stop("Wrong date in ", game$game_id, ".", call. = FALSE)
  }

  # fixed roofs come from the venue table and aren't stored
  fixed <- !is.na(game$roof)
  known <- book$roof %in% c("open", "closed")
  roof <- if (!fixed && known) book$roof else NA_character_
  # some gamebooks have the weather outside of a closed roof
  outside <- roof %in% "open" || game$roof %in% "outdoors"

  away <- gamebook_qb(game, "away", book, roster)
  home <- gamebook_qb(game, "home", book, roster)
  missing <- c(
    "roof" = !fixed && !known,
    "away QB" = is.na(away$id),
    "home QB" = is.na(home$id),
    "referee" = is.na(book$referee)
  )
  if (any(missing)) {
    warning(
      "Gamebook of ",
      game$game_id,
      " without ",
      toString(names(missing)[missing]),
      ".",
      call. = FALSE
    )
  }

  data.frame(
    gsis = game$gsis,
    roof = roof,
    temp = if (outside) book$temp else NA_integer_,
    wind = if (outside) book$wind else NA_integer_,
    away_qb_id = away$id,
    home_qb_id = home$id,
    away_qb_name = away$name,
    home_qb_name = home$name,
    referee = gamebook_referee(book$referee),
    fetched = format(today)
  )
}

# The gamebook has number and name, e.g. 10 and "J.Daniels". Numbers can be
# given twice, and the roster of the week may not be there yet.
gamebook_qb <- function(game, side, book, roster) {
  number <- book[[paste0(side, "_qb_number")]]
  last_name <- sub("^[^.]*[.] *", "", book[[paste0(side, "_qb_name")]])
  team <- game[[paste0(side, "_team")]]

  roster <- roster[
    roster$team %in%
      team &
      roster$week <= game$week &
      roster$jersey_number %in% number &
      startsWith(tolower(roster$last_name), tolower(last_name)) %in% TRUE &
      !is.na(roster$gsis_id),
  ]
  roster <- roster[roster$week %in% max(roster$week, 0), ]
  if (NROW(roster) != 1) {
    return(list(id = NA_character_, name = NA_character_))
  }
  list(id = roster$gsis_id, name = roster$full_name)
}

# Names of referees that Lee spells in another way
gamebook_referee <- function(name) {
  names <- c("Ronald Torbert" = "Ron Torbert")
  if (name %in% names(names)) names[[name]] else name
}

# Only these two functions call live sources, so that tests can replace them
gamebook_fetch <- function(v1_api_id) {
  text <- nflapi::nflapi_gamebook(v1_api_id)
  if (is.null(text)) NULL else nflapi::nflapi_gamebook_parse(text)
}

gamebook_rosters <- function(season) {
  as.data.frame(nflreadr::load_rosters_weekly(season))
}
