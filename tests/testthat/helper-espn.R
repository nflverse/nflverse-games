espn_games_fixture <- function() {
  data.frame(
    game_id = c("2025_01_AA_BB", "2025_02_CC_DD", "2026_01_EE_FF"),
    season = c(2025L, 2025L, 2026L),
    gsis = 1:3
  )
}

espn_fixture <- function(season) {
  ids <- data.frame(
    game_id = c("2025_02_CC_DD", "2025_01_AA_BB", "2026_01_EE_FF"),
    espn = c("402", "401", "0403")
  )
  ids[startsWith(ids$game_id, as.character(season)), ]
}
