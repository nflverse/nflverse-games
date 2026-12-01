odds_games <- function() {
  data.frame(
    game_id = c("2026_01_AA_BB", "2026_01_CC_DD", "2026_01_EE_FF"),
    gsis = 1:3,
    gameday = "2026-09-13",
    gametime = c("13:00", "13:00", "13:00"),
    away_team = c("AA", "CC", "EE"),
    home_team = c("BB", "DD", "FF")
  )
}

# the third game has no ID
odds_espn <- function() data.frame(gsis = c(2L, 1L), espn = c("e2", "e1"))

odds_book <- function(ids, spread, is_closing) {
  n <- length(ids)
  data.frame(
    espn = ids,
    provider = rep("Book", n),
    is_closing = rep(is_closing, length.out = n),
    away_moneyline = rep(150L, n),
    home_moneyline = rep(-170L, n),
    spread_line = rep(spread, n),
    away_spread_odds = rep(-110L, n),
    home_spread_odds = rep(-110L, n),
    total_line = rep(43.5, n),
    under_odds = rep(-105L, n),
    over_odds = rep(-115L, n)
  )[rev(seq_len(n)), ]
}
