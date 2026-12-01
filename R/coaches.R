coaches_empty <- function() {
  data.frame(
    gsis = integer(),
    away_coach = character(),
    home_coach = character(),
    # the day of the last update, isn't part of the games
    fetched = character()
  )
}

# ESPN only has the current head coaches. All games that haven't started get
# them, once a day. From kickoff on, they don't change anymore.
coaches_update <- function(
  games,
  path = sources_path("coaches"),
  now = Sys.time(),
  seed = coaches_seed()
) {
  last <- sources_load(coaches_empty(), path)
  last <- rbind(last, seed[!seed$gsis %in% last$gsis, ])
  today <- format(now, "%Y-%m-%d", tz = "UTC")
  if (today %in% last$fetched) {
    return(last)
  }

  current <- sources_try("coaches", coaches_fetch())
  if (NROW(current) == 0) {
    return(last)
  }
  # two coaches of a team need a look, and nflverse.espn warns about them
  twice <- current$team[duplicated(current$team)]
  current <- current[!current$team %in% twice, ]

  started <- (sources_age(games, now) >= 0) %in% TRUE
  unseen <- started & !is.na(games$gsis) & !games$gsis %in% last$gsis
  if (any(unseen)) {
    warning(
      "Games that started without coaches: ",
      toString(games$game_id[unseen]),
      call. = FALSE
    )
  }

  open <- games[!started & !is.na(games$gsis), ]
  fresh <- data.frame(
    gsis = open$gsis,
    away_coach = current$coach[match(open$away_team, current$team)],
    home_coach = current$coach[match(open$home_team, current$team)],
    fetched = rep(today, nrow(open))
  )
  coaches_report(fresh, last)
  sources_save(sources_merge(fresh, last), path)
}

# Every change of a coach needs a look, because ESPN can be late or wrong
coaches_report <- function(fresh, last) {
  row <- match(fresh$gsis, last$gsis)
  old <- c(last$away_coach[row], last$home_coach[row])
  new <- c(fresh$away_coach, fresh$home_coach)
  changed <- (old != new) %in% TRUE
  if (any(changed)) {
    warning(
      "Coaches changed: ",
      toString(unique(paste(old, ">", new)[changed])),
      ". Check in which game.",
      call. = FALSE
    )
  }
}

# The games of 2026 that were played before the first update. Every team had the
# same coach in all of them.
coaches_seed <- function() {
  csv_read(
    system.file("extdata", "coaches_2026.csv", package = "nflversegames"),
    vapply(coaches_empty(), class, "")
  )
}

# Only this function calls nflverse.espn, so that tests can replace it
coaches_fetch <- function() as.data.frame(nflverse.espn::espn_coaches())
