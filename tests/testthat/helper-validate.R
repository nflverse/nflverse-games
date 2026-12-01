# a small season of two weeks
validate_fixture <- function() {
  merge_history()
}

# the regular season of 2026: 32 teams, 17 weeks with a game each
validate_season <- function() {
  teams <- paste0(rep(c("A", "B"), each = 16), LETTERS[1:16])
  games <- merge_fill(data.frame(
    season = 2026L,
    game_type = "REG",
    week = rep(1:17, each = 16),
    away_team = teams[1:16],
    home_team = teams[17:32],
    location = "Home",
    div_game = 0L
  ))
  games$game_id <- sprintf(
    "2026_%02d_%s_%s",
    games$week,
    games$away_team,
    games$home_team
  )
  games$gsis <- seq_len(nrow(games))
  games$espn <- as.character(games$gsis)
  games
}
