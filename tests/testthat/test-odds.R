test_that("odds_update() follows the odds until the closing lines", {
  path <- withr::local_tempfile(fileext = ".csv")
  games <- odds_games()
  asked <- character()
  update <- function(now, spread, is_closing = FALSE) {
    asked <<- character()
    local_mocked_bindings(odds_fetch = function(ids) {
      asked <<- ids
      odds_book(ids, spread, is_closing)
    })
    time <- as.POSIXct(now, tz = "UTC")
    odds_update(games, odds_espn(), path, time)
  }

  # kickoff of both is 17:00 UTC
  odds <- update("2026-09-13 16:00:00", 3)
  expect_equal(asked, c("e1", "e2"))
  expect_equal(odds$spread_line, c(3, 3))
  expect_equal(odds$updated, rep("2026-09-13T16:00:00Z", 2))
  expect_equal(names(odds), names(odds_empty()))
  expect_equal(sources_load(odds_empty(), path), odds)

  # not again within 15 minutes
  expect_identical(update("2026-09-13 16:14:00", 4), odds)
  expect_length(asked, 0)
  odds <- update("2026-09-13 16:15:00", 4)
  expect_equal(odds$spread_line, c(4, 4))

  # live lines don't count
  odds <- update("2026-09-13 17:00:00", -20)
  expect_equal(asked, c("e1", "e2"))
  expect_equal(odds$spread_line, c(4, 4))
  # closing lines do, once
  odds <- update("2026-09-13 18:00:00", 4.5, c(TRUE, FALSE))
  expect_equal(odds$spread_line, c(4.5, 4))
  expect_equal(odds$is_closing, c(TRUE, FALSE))
  odds <- update("2026-09-14 18:00:00", 5, TRUE)
  expect_equal(asked, "e2")
  expect_equal(odds$spread_line, c(4.5, 5))
  expect_identical(update("2026-09-15 18:00:00", 6, TRUE), odds)
  expect_length(asked, 0)
})

test_that("odds_update() keeps the last odds if the source fails", {
  path <- withr::local_tempfile(fileext = ".csv")
  update <- function(fetch, now) {
    local_mocked_bindings(odds_fetch = fetch)
    time <- as.POSIXct(now, tz = "UTC")
    odds_update(odds_games(), odds_espn(), path, time)
  }
  odds <- update(\(ids) odds_book(ids, 3, FALSE), "2026-09-13 10:00:00")

  down <- \(ids) stop("HTTP 503 Service Unavailable.")
  expect_snapshot(failed <- update(down, "2026-09-13 11:00:00"))
  expect_identical(failed, odds)
  none <- \(ids) odds_book(ids, 3, FALSE)[0, ]
  expect_no_warning(empty <- update(none, "2026-09-13 11:00:00"))
  expect_identical(empty, odds)
  # only live lines of games without odds
  unlink(path)
  live <- \(ids) odds_book(ids, 3, FALSE)
  expect_shape(update(live, "2026-09-13 20:00:00"), nrow = 0)
})

test_that("odds_todo() knows which games need odds", {
  games <- odds_games()[rep(1, 5), ]
  games$gsis <- 1:5
  games$gameday <- c(
    "2026-09-27",
    "2026-09-28",
    "2026-08-01",
    "2026-09-13",
    NA
  )
  todo <- function(now, last = odds_empty()) {
    odds_todo(games, last, as.POSIXct(now, tz = "UTC"), 15)
  }

  # two weeks ahead, and everything that was played and has no odds
  expect_equal(todo("2026-09-13 17:00:00"), c(TRUE, FALSE, TRUE, TRUE, FALSE))

  # two weeks for the closing lines, if there are others
  last <- odds_empty()[rep(1, 5), ]
  last$gsis <- 1:5
  last$is_closing <- FALSE
  last$updated <- "2026-09-01T00:00:00Z"
  expect_equal(
    todo("2026-09-13 17:00:00", last),
    c(TRUE, FALSE, FALSE, TRUE, FALSE)
  )
})
