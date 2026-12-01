# merge_games() fails if a fix is of a frozen season

    Code
      merge_games(merge_history(), merge_core(), list(), frozen)
    Condition
      Error:
      ! Manual fixes of frozen seasons, edit fixed_{season}.csv instead: 2020_01_KC_LV

# merge_games() fails if a season is in the history and the core

    Code
      merge_games(merge_history(), core, list(), merge_no_fixes())
    Condition
      Error:
      ! Seasons in the history and in the core: 2020

