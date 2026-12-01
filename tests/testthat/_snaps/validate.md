# validate_games() needs the columns and types of the contract

    Code
      validate_games(games[-1])
    Condition
      Error:
      ! Invalid games: wrong columns or types.
    Code
      validate_games(rev(games))
    Condition
      Error:
      ! Invalid games: wrong columns or types.
    Code
      validate_games(week)
    Condition
      Error:
      ! Invalid games: wrong columns or types.

# validate_games() reports every problem

    Code
      change(gsis = 1L)
    Condition
      Error:
      ! Invalid games:
      * duplicated gsis: 2020_02_LV_KC
    Code
      change(pfr = "lee1")
    Condition
      Error:
      ! Invalid games:
      * duplicated pfr: 2020_02_LV_KC
    Code
      change(old_game_id = "a", gsis = NA, location = NA)
    Condition
      Error:
      ! Invalid games:
      * missing location: 2020_02_LV_KC
    Code
      change(div_game = 2L, roof = "open air", gametime = "1:00")
    Condition
      Error:
      ! Invalid games:
      * invalid gametime: 2020_02_LV_KC
      * invalid div_game: 2020_02_LV_KC
      * invalid roof: 2020_02_LV_KC
    Code
      change(week = 3L)
    Condition
      Error:
      ! Invalid games:
      * game_id doesn't match season, week and teams: 2020_02_LV_KC
    Code
      change(game_id = "2020_01_LV_KC", week = 1L)
    Condition
      Error:
      ! Invalid games:
      * team plays twice in a week: 2020_01_KC_LV, 2020_01_LV_KC
    Code
      change(home_score = NA)
    Condition
      Error:
      ! Invalid games:
      * incomplete result: 2020_02_LV_KC
    Code
      change(home_score = NA, away_score = NA, total = NA, result = NA)
    Condition
      Error:
      ! Invalid games:
      * overtime without result or the other way round: 2020_02_LV_KC
    Code
      change(result = 3L)
    Condition
      Error:
      ! Invalid games:
      * result doesn't match the score: 2020_02_LV_KC
    Code
      change(total = 3L)
    Condition
      Error:
      ! Invalid games:
      * result doesn't match the score: 2020_02_LV_KC
    Code
      change(overtime = NA)
    Condition
      Error:
      ! Invalid games:
      * overtime without result or the other way round: 2020_02_LV_KC
    Code
      change(weekday = "Monday")
    Condition
      Error:
      ! Invalid games:
      * weekday doesn't match gameday: 2020_02_LV_KC
    Code
      change(gameday = "2020-09-21")
    Condition
      Error:
      ! Invalid games:
      * weekday doesn't match gameday: 2020_02_LV_KC
      * rest days don't match the dates: 2020_02_LV_KC
    Code
      change(gameday = "2020-13-45")
    Condition
      Error:
      ! Invalid games:
      * weekday doesn't match gameday: 2020_02_LV_KC
      * rest days don't match the dates: 2020_02_LV_KC
    Code
      change(away_rest = 6L)
    Condition
      Error:
      ! Invalid games:
      * rest days don't match the dates: 2020_02_LV_KC
    Code
      change(home_rest = NA)
    Condition
      Error:
      ! Invalid games:
      * rest days don't match the dates: 2020_02_LV_KC
    Code
      change(game_id = NA, week = NA, div_game = NA)
    Condition
      Error:
      ! Invalid games:
      * missing game_id: NA
      * missing week: NA
      * missing div_game: NA
    Code
      change(game_id = "2020_01_KC_BUF", week = 1L, away_team = "KC", home_team = "BUF")
    Condition
      Error:
      ! Invalid games:
      * team plays twice in a week: 2020_01_KC_BUF
      * rest days don't match the dates: 2020_01_KC_BUF
    Code
      change(season = NA)
    Condition
      Error:
      ! Invalid games:
      * missing season: 2020_02_LV_KC
      * game_id doesn't match season, week and teams: 2020_02_LV_KC
      * rest days don't match the dates: 2020_02_LV_KC
    Code
      change(away_team = NA, home_team = NA, game_type = NA)
    Condition
      Error:
      ! Invalid games:
      * missing game_type: 2020_02_LV_KC
      * missing away_team: 2020_02_LV_KC
      * missing home_team: 2020_02_LV_KC
      * game_id doesn't match season, week and teams: 2020_02_LV_KC
      * team plays twice in a week: 2020_02_LV_KC
      * rest days don't match the dates: 2020_02_LV_KC

---

    Code
      validate_games(games)
    Condition
      Error:
      ! Invalid games:
      * duplicated game_id: 2020_01_KC_LV
      * duplicated old_game_id: 2020_01_KC_LV
      * duplicated espn: 2020_01_KC_LV
      * duplicated ftn: 2020_01_KC_LV
      * game_id doesn't match season, week and teams: 2020_01_KC_LV

---

    Code
      validate_games(games)
    Condition
      Error:
      ! Invalid games:
      * weekday doesn't match gameday: 2020_01_KC_LV
      * rest days don't match the dates: 2020_01_KC_LV, 2020_02_LV_KC

---

    Code
      validate_games(games)
    Condition
      Error:
      ! Invalid games:
      * missing location: 2026_01_AA_BA, 2026_01_AB_BB, 2026_01_AC_BC, 2026_01_AD_BD, 2026_01_AE_BE and 267 more

# validate_games() never loses games, results or IDs

    Code
      validate_games(games[1, ], previous)
    Condition
      Error:
      ! Invalid games:
      * lost game: 2020_02_LV_KC
    Code
      lose(result)
    Condition
      Error:
      ! Invalid games:
      * lost result: 2020_02_LV_KC
    Code
      lose(c("gsis", "old_game_id", "espn", "ftn"))
    Condition
      Error:
      ! Invalid games:
      * lost gsis: 2020_02_LV_KC
      * lost old_game_id: 2020_02_LV_KC
      * lost espn: 2020_02_LV_KC
      * lost ftn: 2020_02_LV_KC

---

    Code
      validate_games(games, previous)
    Condition
      Error:
      ! Invalid games:
      * lost espn: 2020_02_LV_KC

