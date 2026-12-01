# nflversegames() combines history, core, sources and fixes

    Code
      again <- nflversegames(2022)
    Condition
      Warning:
      Source espn failed, its last good values are kept: down
      Warning:
      Source ftn failed, its last good values are kept: down

---

    Code
      suppressWarnings(nflversegames(2022, previous = more))
    Condition
      Error:
      ! Invalid games:
      * lost game: 2020_03_AA_BB

