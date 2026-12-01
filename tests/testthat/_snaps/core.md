# core_fetch() returns the games of all seasons

    Code
      core_fetch(2022:2024, started = 2024)
    Condition
      Error:
      ! Got no games from the API. Seasons: 2024

# core_fill_gameday() uses the Sunday of the week

    Code
      core_fill_gameday(games)
    Condition
      Error:
      ! No game of the season has a date.

