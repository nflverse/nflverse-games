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
  games$nfl_detail_id <- NA_character_
  games$pff <- 1L
  for (season in unique(games$season)) {
    write.csv(
      games[games$season == season, ],
      file.path(dir, paste0(season, ".csv")),
      row.names = FALSE
    )
  }
}
