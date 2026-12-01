# ftn_update() stores the IDs of the seasons of the core by gsis

    Code
      moved <- ftn_update(games, path, from)
    Condition
      Warning:
      Games of ftn that aren't in the core, or have no gsis: 2025_02_CC_DD

# ftn_update() reports games without ID

    Code
      ids <- ftn_update(espn_games_fixture(), file.path(dir, "ftn.csv"), from)
    Condition
      Warning:
      Games without ftn: 2025_02_CC_DD, 2026_01_EE_FF

