test_that("validate_games() returns valid games unchanged", {
  games <- validate_fixture()

  expect_identical(validate_games(games), games)
  expect_identical(validate_games(games, previous = games), games)
  season <- validate_season()
  expect_identical(validate_games(season, season), season)
})

test_that("validate_games() needs the columns and types of the contract", {
  games <- validate_fixture()
  week <- games
  week$week <- as.numeric(week$week)

  expect_snapshot(error = TRUE, {
    validate_games(games[-1])
    validate_games(rev(games))
    validate_games(week)
  })
})

test_that("validate_games() reports every problem", {
  # changes one value of the second game
  change <- function(...) {
    games <- validate_fixture()
    new <- list(...)
    for (col in names(new)) {
      games[[col]][2] <- new[[col]]
    }
    validate_games(games)
  }

  expect_snapshot(error = TRUE, {
    change(gsis = 1L)
    change(pfr = "lee1")
    change(old_game_id = "a", gsis = NA, location = NA)
    change(div_game = 2L, roof = "open air", gametime = "1:00")
    change(week = 3L)
    change(game_id = "2020_01_LV_KC", week = 1L)
    change(home_score = NA)
    change(home_score = NA, away_score = NA, total = NA, result = NA)
    change(result = 3L)
    change(total = 3L)
    change(overtime = NA)
    change(weekday = "Monday")
    change(gameday = "2020-09-21")
    change(gameday = "2020-13-45")
    change(away_rest = 6L)
    change(home_rest = NA)
    change(game_id = NA, week = NA, div_game = NA)
    change(
      game_id = "2020_01_KC_BUF",
      week = 1L,
      away_team = "KC",
      home_team = "BUF"
    )
    change(season = NA)
    change(away_team = NA, home_team = NA, game_type = NA)
  })

  games <- validate_fixture()
  games$old_game_id <- "a"
  games$ftn <- 1L
  games$espn <- "a"
  games$game_id <- games$game_id[1]
  expect_snapshot(validate_games(games), error = TRUE)
  games <- validate_fixture()
  # as.Date() fails if the first date is wrong
  games$gameday[1] <- "2020-13-45"
  expect_snapshot(validate_games(games), error = TRUE)
  games <- validate_season()
  games$location <- NA_character_
  expect_snapshot(validate_games(games), error = TRUE)
})

test_that("validate_games() accepts every number of games", {
  games <- validate_season()

  expect_identical(validate_games(games[1:3, ]), games[1:3, ])
  # an 18th game, and more of them than before
  more <- games[1:16, ]
  more$week <- 18L
  more$game_id <- sub("_01_", "_18_", more$game_id)
  more$gsis <- 1001:1016
  more$espn <- as.character(more$gsis)
  longer <- rbind(games, more)
  expect_identical(validate_games(longer, previous = games), longer)
})

test_that("validate_games() never loses games, results or IDs", {
  previous <- validate_fixture()
  previous$espn <- c("a", "b")
  previous$old_game_id <- c("c", "d")
  previous$ftn <- 1:2
  games <- previous
  lose <- function(cols) {
    games[2, cols] <- NA
    validate_games(games, previous)
  }
  result <- c("away_score", "home_score", "result", "total", "overtime")

  expect_snapshot(error = TRUE, {
    validate_games(games[1, ], previous)
    lose(result)
    lose(c("gsis", "old_game_id", "espn", "ftn"))
  })

  # corrections, new IDs and moved games are fine
  games$home_score[2] <- 18L
  games$result[2] <- -2L
  games$total[2] <- 38L
  games$ftn <- 3:4
  games$week[2] <- 5L
  games$game_id[2] <- "2020_05_LV_KC"
  expect_identical(validate_games(games, previous), games)

  # a game that had no gsis yet
  previous$gsis[1] <- NA
  expect_identical(validate_games(games, previous), games)

  # games without gsis aren't each other
  previous$gsis <- NA_integer_
  games$gsis <- NA_integer_
  games$game_id[2] <- previous$game_id[2]
  games$week[2] <- previous$week[2]
  games$espn <- c("a", NA)
  expect_snapshot(validate_games(games, previous), error = TRUE)
})

test_that("validate_games() accepts the rest days after the canceled game", {
  games <- history_load()

  expect_contains(games$game_id, validate_rest_skip)
  expect_identical(validate_games(games), games)
})
