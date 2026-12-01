# one game per season
history_fixture <- function(seasons = 1999:2001) {
  games <- merge_fill(data.frame(
    game_id = paste0(seasons, "_01_AA_BB"),
    season = seasons,
    result = 3L,
    gsis = seq_along(seasons),
    spread_line = -2.5,
    surface = rep(c("grass ", "", NA), length.out = length(seasons)),
    espn = "0012"
  ))
  games
}

history_write <- function(games, dir) {
  for (season in unique(games$season)) {
    write.csv(
      games[games$season == season, ],
      file.path(dir, paste0("fixed_", season, ".csv")),
      row.names = FALSE
    )
  }
}

# the season after merge_history()
history_freeze_core <- function() {
  core <- merge_history()
  core$season <- 2021L
  core$game_id <- sub("2020", "2021", core$game_id)
  core$gameday <- c("2021-09-09", "2021-09-19")
  core$gsis <- 3:4
  core$game_type[2] <- "SB"
  core$away_qb_id <- "00-0000001"
  core$home_qb_id <- "00-0000002"
  core$referee <- c(NA, "Else")
  core
}

# of the Super Bowl, read again three days after it
history_freeze_gamebook <- function() {
  book <- gamebook_empty()[1, ]
  book$gsis <- 4L
  book$away_qb_id <- "00-0000001"
  book$home_qb_id <- "00-0000002"
  book$referee <- "Else"
  book$fetched <- "2021-09-22"
  book
}

history_freeze_today <- as.Date("2021-09-22")

history_freeze_fix <- function() {
  fix("referee", "NA", "Somebody", gsis = "3", game_id = "2021_01_KC_LV")
}

history_freeze_unplayed <- function() {
  core <- history_freeze_core()
  core[2, c("away_score", "home_score", "overtime")] <- NA
  core
}

history_freeze_next <- function() {
  core <- history_freeze_core()
  core$season <- 2023L
  core$game_id <- sub("2021", "2023", core$game_id)
  core
}
