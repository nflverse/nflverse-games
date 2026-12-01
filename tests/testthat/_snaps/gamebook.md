# gamebook_update() keeps trying and never loses values

    Code
      failed <- fetch(function() stop("HTTP 503 Service Unavailable."), "2026-10-09")
    Condition
      Warning:
      Source gamebook failed, its last good values are kept: HTTP 503 Service Unavailable.

---

    Code
      stored <- fetch(incomplete, "2026-10-09")
    Condition
      Warning:
      Gamebook of 2026_05_AA_BB without home QB.

# gamebook_game() fails if it's another game, and reports gaps

    Code
      read(gameday = "2026-10-06")
    Condition
      Error:
      ! Wrong date in 2026_05_AA_BB.
    Code
      read(gameday = NA_character_)
    Condition
      Error:
      ! Wrong date in 2026_05_AA_BB.

---

    Code
      out <- read(roof = NA, referee = NA_character_, roster = NULL)
    Condition
      Warning:
      Gamebook of 2026_05_AA_BB without roof, away QB, home QB, referee.

