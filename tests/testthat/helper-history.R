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
