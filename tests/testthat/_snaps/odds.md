# odds_update() keeps the last odds if the source fails

    Code
      failed <- update(down, "2026-09-13 11:00:00")
    Condition
      Warning:
      Source odds failed, its last good values are kept: HTTP 503 Service Unavailable.

