test_that("coaches_update() freezes the coaches at kickoff", {
  path <- withr::local_tempfile(fileext = ".csv")
  games <- odds_games()[1:2, ]
  games$gameday <- c("2026-09-13", "2026-09-20")
  games <- games[c(1, 2, 2), ]
  games$gsis <- c(1L, 2L, NA)
  games$away_team <- "AA"
  asked <- 0
  update <- function(now, coach, seed = coaches_empty()) {
    local_mocked_bindings(coaches_fetch = function() {
      asked <<- asked + 1
      data.frame(team = c("DD", "BB", "AA"), coach = c("D", "B", coach))
    })
    coaches_update(games, path, as.POSIXct(now, tz = "UTC"), seed)
  }

  coaches <- update("2026-09-12 10:00:00", "First")
  expect_equal(
    coaches,
    data.frame(
      gsis = 1:2,
      away_coach = "First",
      home_coach = c("B", "D"),
      fetched = "2026-09-12"
    )
  )
  expect_equal(sources_load(coaches_empty(), path), coaches)

  # once a day
  expect_identical(update("2026-09-12 20:00:00", "Second"), coaches)
  expect_equal(asked, 1)

  # game 1 started, so only game 2 gets the new coach
  expect_snapshot(coaches <- update("2026-09-13 17:00:00", "Second"))
  expect_equal(coaches$away_coach, c("First", "Second"))
  # no coach at the moment
  expect_no_warning(coaches <- update("2026-09-14 10:00:00", NA))
  expect_equal(coaches$away_coach, c("First", "Second"))
  expect_equal(coaches$fetched[2], "2026-09-14")
})

test_that("coaches_update() doesn't give the current coach to old games", {
  path <- withr::local_tempfile(fileext = ".csv")
  games <- odds_games()
  now <- as.POSIXct("2026-12-01", tz = "UTC")
  seed <- data.frame(
    gsis = 2L,
    away_coach = "Old C",
    home_coach = "Old D",
    fetched = NA_character_
  )
  current <- data.frame(team = c("AA", "BB", "CC", "DD"), coach = "New")
  local_mocked_bindings(coaches_fetch = \() current)

  expect_snapshot(coaches <- coaches_update(games, path, now, seed))
  expect_equal(coaches$gsis, 2)
  expect_equal(coaches$away_coach, "Old C")
})

test_that("coaches_update() keeps the last coaches if the source fails", {
  path <- withr::local_tempfile(fileext = ".csv")
  update <- function(fetch, now) {
    local_mocked_bindings(coaches_fetch = fetch)
    time <- as.POSIXct(now, tz = "UTC")
    coaches_update(odds_games()[1, ], path, time, coaches_empty())
  }
  current <- data.frame(team = c("AA", "BB"), coach = c("A", "B"))
  coaches <- update(\() current, "2026-09-10")

  expect_snapshot(failed <- update(\() stop("HTTP 503."), "2026-09-11"))
  expect_identical(failed, coaches)
  expect_identical(update(\() current[0, ], "2026-09-11"), coaches)
  # two coaches of a team, the other team isn't affected
  two <- data.frame(team = c("AA", "AA", "BB"), coach = c("X", "Y", "Z"))
  again <- suppressWarnings(update(\() two, "2026-09-11"))
  expect_equal(c(again$away_coach, again$home_coach), c("A", "Z"))
})

test_that("coaches_update() prefers stored values to the seed", {
  path <- withr::local_tempfile(fileext = ".csv")
  stored <- data.frame(
    gsis = 1:2,
    away_coach = "Stored",
    home_coach = "Stored",
    fetched = "2026-12-01"
  )
  sources_save(stored, path)
  seed <- transform(stored, away_coach = "Seed", home_coach = "Seed")
  now <- as.POSIXct("2026-12-01", tz = "UTC")

  expect_identical(coaches_update(odds_games(), path, now, seed), stored)
})

test_that("coaches_report() names every change once", {
  last <- data.frame(gsis = 1:3, away_coach = "A", home_coach = c("B", "C", NA))
  fresh <- data.frame(
    gsis = 1:3,
    away_coach = "X",
    home_coach = c("B", NA, "D")
  )

  expect_snapshot(coaches_report(fresh, last))
})

test_that("coaches_seed() has the games of 2026 before the first update", {
  seed <- coaches_seed()

  expect_identical(vapply(seed, class, ""), vapply(coaches_empty(), class, ""))
  expect_equal(anyDuplicated(seed$gsis), 0)
  expect_false(anyNA(seed[c("gsis", "away_coach", "home_coach")]))
  expect_length(unique(c(seed$away_coach, seed$home_coach)), 32)
})
