# espn_update() keeps the IDs of a season that fails

    Code
      updated <- espn_update(games, path)
    Condition
      Warning:
      Source espn failed, its last good values are kept: HTTP 403 Forbidden.

# espn_update() keeps the ID of a game that moves to another week

    Code
      ids <- espn_update(games, path)
    Condition
      Warning:
      Games of espn that aren't in the core, or have no gsis: 2025_02_CC_DD

