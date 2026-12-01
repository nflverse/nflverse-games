# sources_match() skips games without gsis and rejects duplicates

    Code
      ids <- sources_match(espn_fixture(2025), games)
    Condition
      Warning:
      Games of espn that aren't in the core, or have no gsis: 2025_01_AA_BB

---

    Code
      sources_match(data.frame(game_id = games$game_id[2:3], espn = "1"), games)
    Condition
      Error:
      ! Duplicated games.
    Code
      sources_match(data.frame(game_id = games$game_id[2], espn = c("1", "2")), games)
    Condition
      Error:
      ! Duplicated games.

# sources_merge() needs a unique gsis

    Code
      sources_merge(data.frame(gsis = c(2L, 2L), a = "new"), last)
    Condition
      Error:
      ! Fresh values need a unique gsis.
    Code
      sources_merge(data.frame(gsis = NA_integer_, a = "new"), last)
    Condition
      Error:
      ! Fresh values need a unique gsis.

# sources_try() turns errors into warnings

    Code
      failed <- sources_try("x", stop("no connection"))
    Condition
      Warning:
      Source x failed, its last good values are kept: no connection

# sources_save() needs a UTF-8 locale

    Code
      sources_save(data.frame(gsis = 1L), path)
    Condition
      Error:
      ! Saving a source needs a UTF-8 locale.

# sources_load() fails if the columns changed

    Code
      sources_load(data.frame(gsis = 1L, id = "a"), path)
    Condition
      Error:
      ! Can't read x.csv: not all columns named in 'colClasses' exist

