# two weeks of a season. The rest days of Lee don't follow from the dates.
merge_history <- function() {
  history <- merge_fill(data.frame(
    game_id = c("2020_01_KC_LV", "2020_02_LV_KC"),
    season = 2020L,
    game_type = "REG",
    week = 1:2,
    gameday = c("2020-09-10", "2020-09-20"),
    gametime = "13:00",
    away_team = c("KC", "LV"),
    away_score = c(10L, 20L),
    home_team = c("LV", "KC"),
    home_score = c(13L, 17L),
    location = "Home",
    overtime = 0L,
    div_game = 1L,
    gsis = 1:2,
    pfr = c("lee1", "lee2"),
    roof = c("dome", "outdoors"),
    away_rest = c(7L, 6L),
    home_rest = c(7L, 5L),
    weekday = c("Thursday", "Sunday"),
    result = c(3L, -3L),
    total = c(23L, 37L)
  ))
  history
}

merge_core <- function() core_parse(read_fixture("games_2022.json"))

merge_no_fixes <- function() fix()[0, ]
