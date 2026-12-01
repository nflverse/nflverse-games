test_that("coaches_update() freezes the coaches at kickoff", {
  path <- withr::local_tempfile(fileext = ".csv")
  games <- odds_games()[1:2, ]
  games$gameday <- c("2026-09-13", "2026-09-20")
  games <- games[c(1, 2, 2), ]
  games$gsis <- c(1L, 2L, NA)
  games$away_team <- "AA"
  asked <- 0
  checked <- withr::local_tempfile(fileext = ".txt")
  update <- function(now, coach) {
    local_mocked_bindings(coaches_fetch = function() {
      asked <<- asked + 1
      data.frame(team = c("DD", "BB", "AA"), coach = c("D", "B", coach))
    })
    coaches_update(games, path, checked, as.POSIXct(now, tz = "UTC"))
  }

  coaches <- update("2026-09-12 10:00:00", "First")
  expect_equal(
    coaches,
    data.frame(
      gsis = 1:2,
      away_coach = "First",
      home_coach = c("B", "D")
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
  expect_equal(readLines(checked), "2026-09-14")
  # without the day, it checks again
  unlink(checked)
  asked <- 0
  update("2026-09-14 11:00:00", NA)
  expect_equal(asked, 1)
})

test_that("coaches_update() doesn't give the current coach to old games", {
  path <- withr::local_tempfile(fileext = ".csv")
  games <- odds_games()
  now <- as.POSIXct("2026-12-01", tz = "UTC")
  stored <- data.frame(gsis = 2L, away_coach = "Old C", home_coach = "Old D")
  sources_save(stored, path)
  checked <- withr::local_tempfile()
  current <- data.frame(team = c("AA", "BB", "CC", "DD"), coach = "New")
  local_mocked_bindings(coaches_fetch = \() current)

  expect_snapshot(coaches <- coaches_update(games, path, checked, now))
  expect_equal(coaches$gsis, 2)
  expect_equal(coaches$away_coach, "Old C")
})

test_that("coaches_update() keeps the last coaches if the source fails", {
  path <- withr::local_tempfile(fileext = ".csv")
  checked <- withr::local_tempfile()
  update <- function(fetch, now) {
    local_mocked_bindings(coaches_fetch = fetch)
    time <- as.POSIXct(now, tz = "UTC")
    coaches_update(odds_games()[1, ], path, checked, time)
  }
  current <- data.frame(team = c("AA", "BB"), coach = c("A", "B"))
  coaches <- update(\() current, "2026-09-10")

  expect_snapshot(failed <- update(\() stop("HTTP 503."), "2026-09-11"))
  expect_identical(failed, coaches)
  # not checked, so it tries again on the same day
  expect_equal(readLines(checked), "2026-09-10")
  expect_identical(update(\() current[0, ], "2026-09-11"), coaches)
  # two coaches of a team, the other team isn't affected
  two <- data.frame(team = c("AA", "AA", "BB"), coach = c("X", "Y", "Z"))
  again <- suppressWarnings(update(\() two, "2026-09-11"))
  expect_equal(c(again$away_coach, again$home_coach), c("A", "Z"))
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

test_that("the stored values of the package are valid", {
  coaches <- read_current("coaches", coaches_empty())
  for (x in list(
    coaches,
    read_current("espn", espn_empty()),
    read_current("ftn", ftn_empty()),
    read_current("stadium", stadium_empty())
  )) {
    expect_gt(nrow(x), 0)
    expect_equal(anyDuplicated(x$gsis), 0)
    expect_false(is.unsorted(x$gsis))
  }
})
