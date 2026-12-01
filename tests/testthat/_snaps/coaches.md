# coaches_update() freezes the coaches at kickoff

    Code
      coaches <- update("2026-09-13 17:00:00", "Second")
    Condition
      Warning:
      Coaches changed: First > Second. Check in which game.

# coaches_update() doesn't give the current coach to old games

    Code
      coaches <- coaches_update(games, path, checked, now)
    Condition
      Warning:
      Games that started without coaches: 2026_01_AA_BB, 2026_01_EE_FF

# coaches_update() keeps the last coaches if the source fails

    Code
      failed <- update(function() stop("HTTP 503."), "2026-09-11")
    Condition
      Warning:
      Source coaches failed, its last good values are kept: HTTP 503.

# coaches_report() names every change once

    Code
      coaches_report(fresh, last)
    Condition
      Warning:
      Coaches changed: A > X. Check in which game.

