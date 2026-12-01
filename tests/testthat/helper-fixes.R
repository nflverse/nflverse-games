fix <- function(
  column = "location",
  from = "Home",
  to = "Neutral",
  gsis = "1",
  game_id = "2025_01_AA_BB",
  reason = "wrong in the source",
  evidence = "https://example.com",
  date = "2026-11-30"
) {
  data.frame(game_id, gsis, column, from, to, reason, evidence, date)
}

fix_games <- function() {
  data.frame(
    game_id = c("2025_01_AA_BB", "2025_02_CC_DD"),
    season = 2025L,
    gsis = c(1L, NA),
    location = "Home",
    home_score = c(20L, NA),
    spread_line = c(-3, 2.5),
    roof = "outdoors",
    temp = 60L,
    wind = 5L
  )
}
