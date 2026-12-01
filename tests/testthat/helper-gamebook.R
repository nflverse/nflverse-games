gamebook_games <- function() {
  data.frame(
    game_id = c("2026_05_AA_BB", "2026_05_CC_DD", "2026_06_AA_DD"),
    season = 2026L,
    week = c(5L, 5L, 6L),
    gameday = c("2026-10-08", "2026-10-08", "2026-10-15"),
    away_team = c("AA", "CC", "AA"),
    home_team = c("BB", "DD", "DD"),
    roof = c(NA, "dome", "outdoors"),
    result = c(3L, -3L, NA),
    gsis = 1:3,
    v1_api_id = c("a", "b", "c")
  )
}

gamebook_book <- function(...) {
  book <- list(
    gameday = "2026-10-08",
    roof = "open",
    temp = 60L,
    wind = 5L,
    referee = "Jane Doe",
    away_qb_number = 10L,
    home_qb_number = 4L,
    away_qb_name = "J.Away",
    home_qb_name = "K. Home"
  )
  utils::modifyList(book, list(...))
}

gamebook_roster <- function() {
  data.frame(
    team = rep(c("AA", "BB", "CC", "DD"), 2),
    week = rep(4:5, each = 4),
    jersey_number = rep(c(10L, 4L), 4),
    last_name = rep(c("Away Jr.", "Home"), 4),
    full_name = paste(rep(c("James Away Jr.", "Kim Home"), 4)),
    gsis_id = paste0("00-000000", rep(1:4, 2))
  )
}
