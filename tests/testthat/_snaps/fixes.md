# fixes_load() never loses a fix

    Code
      load(record, record)
    Condition
      Error:
      ! A manual fix has a tag twice. Is an empty line between two fixes missing?
    Code
      load(record, "to: Home")
    Condition
      Error:
      ! A manual fix has a tag twice. Is an empty line between two fixes missing?
    Code
      load(record, "note: hello")
    Condition
      Error:
      ! Unknown tags in the fixes: note.
    Code
      load(sub("^to:.*", "to:", record))
    Condition
      Error:
      ! Invalid manual fixes:
      * missing tag or value, use NA for missing values: fix 1 (2025_01_AA_BB)
      * invalid value in to: fix 1 (2025_01_AA_BB)
    Code
      load(record[-5])
    Condition
      Error:
      ! Invalid manual fixes:
      * missing tag or value, use NA for missing values: fix 1 (2025_01_AA_BB)
    Code
      load(sub("Neutral", "Home", record), "", sub("^from.*", "#", record))
    Condition
      Error:
      ! Invalid manual fixes:
      * missing tag or value, use NA for missing values: fix 2 (2025_01_AA_BB)
      * from and to are equal: fix 1 (2025_01_AA_BB)
      * more than one fix of the value: fix 2 (2025_01_AA_BB)

# fixes_validate() reports every problem

    Code
      fixes_validate(fix()[-1])
    Condition
      Error:
      ! The fixes must have the columns game_id, gsis, column, from, to, reason, evidence, date.
    Code
      fixes_validate(fix(from = ""))
    Condition
      Error:
      ! Invalid manual fixes:
      * missing tag or value, use NA for missing values: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(fix(to = "Neutral "))
    Condition
      Error:
      ! Invalid manual fixes:
      * leading or trailing spaces: fix 1 (2025_01_AA_BB)
      * invalid value in to: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(fix(gsis = "abc"))
    Condition
      Error:
      ! Invalid manual fixes:
      * invalid gsis: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(fix(game_id = "2025_1_AA_BB"))
    Condition
      Error:
      ! Invalid manual fixes:
      * invalid game_id: fix 1 (2025_1_AA_BB)
    Code
      fixes_validate(fix("result", "1", "2"))
    Condition
      Error:
      ! Invalid manual fixes:
      * unknown column or one that can't be fixed: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(fix("home_team", "BB", "CC"))
    Condition
      Error:
      ! Invalid manual fixes:
      * unknown column or one that can't be fixed: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(fix(evidence = "I saw it"))
    Condition
      Error:
      ! Invalid manual fixes:
      * evidence is no https link: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(fix(date = "30.11.2026"))
    Condition
      Error:
      ! Invalid manual fixes:
      * invalid date: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(fix(date = "2026-11-30 or so"))
    Condition
      Error:
      ! Invalid manual fixes:
      * invalid date: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(fix(to = "Home"))
    Condition
      Error:
      ! Invalid manual fixes:
      * from and to are equal: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(fix("home_score", "20", "20.5"))
    Condition
      Error:
      ! Invalid manual fixes:
      * to is no number: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(fix("home_score", "x", "20"))
    Condition
      Error:
      ! Invalid manual fixes:
      * from is no number: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(fix("home_score", "20", "9999999999"))
    Condition
      Error:
      ! Invalid manual fixes:
      * to is no number: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(fix("spread_line", "-3", "PK"))
    Condition
      Error:
      ! Invalid manual fixes:
      * to is no number: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(fix("gameday", "2025-09-07", "2025-02-30"))
    Condition
      Error:
      ! Invalid manual fixes:
      * to is no date: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(fix(to = "neutral"))
    Condition
      Error:
      ! Invalid manual fixes:
      * invalid value in to: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(fix("gametime", "13:00", "25:00"))
    Condition
      Error:
      ! Invalid manual fixes:
      * invalid value in to: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(fix("roof", "open", "retractable"))
    Condition
      Error:
      ! Invalid manual fixes:
      * invalid value in to: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(rbind(fix(), fix(from = "NA", to = "Home")))
    Condition
      Error:
      ! Invalid manual fixes:
      * more than one fix of the value: fix 2 (2025_01_AA_BB)
    Code
      fixes_validate(fix("away_qb_id", "00-0000001", "00-0000002"))
    Condition
      Error:
      ! Invalid manual fixes:
      * fix away_qb_id and away_qb_name together: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(fix("home_qb_name", "One", "Two"))
    Condition
      Error:
      ! Invalid manual fixes:
      * fix home_qb_id and home_qb_name together: fix 1 (2025_01_AA_BB)
    Code
      fixes_validate(rbind(fix(), fix("a", gsis = "b"), fix("c")))
    Condition
      Error:
      ! Invalid manual fixes:
      * invalid gsis: fix 2 (2025_01_AA_BB)
      * unknown column or one that can't be fixed: fix 2 (2025_01_AA_BB), 3 (2025_01_AA_BB)

# fixes_apply() changes only the ID of a QB if the name is right

    Code
      fixed <- fixes_apply(games, fixes)
    Condition
      Warning:
      The source changed to another value. Review it: 2025_01_AA_BB, away_qb_name.

# fixes_apply() keeps fixes that don't match the source and warns

    Code
      fixed <- fixes_apply(games, fixes)
    Condition
      Warning:
      The source has the fixed value. Remove the fix: 2025_01_AA_BB, home_score.

---

    Code
      fixed <- fixes_apply(games, fixes)
    Condition
      Warning:
      The source changed to another value. Review it: 2025_01_AA_BB, home_score.

---

    Code
      fixed <- fixes_apply(games, fixes)
    Condition
      Warning:
      The source changed to another value. Review it: 2025_01_AA_BB, home_score.

# fixes_apply() doesn't change the wrong game

    Code
      fixes_apply(fix_games(), fix(gsis = "2"))
    Condition
      Error:
      ! Manual fixes of unknown games, or gsis and game_id don't match: 2025_01_AA_BB
    Code
      fixes_apply(fix_games(), fix(game_id = "2025_02_CC_DD"))
    Condition
      Error:
      ! Manual fixes of unknown games, or gsis and game_id don't match: 2025_02_CC_DD
    Code
      fixes_apply(fix_games(), fix(gsis = "NA", game_id = "2025_03_CC_DD"))
    Condition
      Error:
      ! Manual fixes of unknown games, or gsis and game_id don't match: 2025_03_CC_DD
    Code
      fixes_apply(fix_games(), fix(gsis = "NA"))
    Condition
      Error:
      ! Manual fixes must use gsis if the game has one: 2025_01_AA_BB

# fixes_check_seasons() fails if a fix is of a frozen season

    Code
      fixes_check_seasons(fixes, 1999:2025)
    Condition
      Error:
      ! Manual fixes of frozen seasons, edit fixed_{season}.csv instead: 2025_01_AA_BB

