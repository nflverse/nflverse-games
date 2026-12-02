test_that("gamebook_update() stores the values of finished games", {
  path <- withr::local_tempfile(fileext = ".csv")
  asked <- character()
  local_mocked_bindings(
    gamebook_fetch = function(id) {
      asked <<- c(asked, id)
      gamebook_book()
    },
    gamebook_rosters = \(season) gamebook_roster()
  )
  update <- function(today, games = gamebook_games()) {
    asked <<- character()
    gamebook_update(games, path, as.Date(today), wait = 0)
  }

  stored <- update("2026-10-09")
  expect_equal(asked, c("a", "b"))
  expect_equal(
    stored,
    data.frame(
      gsis = 1:2,
      roof = c("open", NA),
      temp = c(60L, NA),
      wind = c(5L, NA),
      away_qb_id = c("00-0000001", "00-0000003"),
      home_qb_id = c("00-0000002", "00-0000004"),
      away_qb_name = "James Away Jr.",
      home_qb_name = "Kim Home",
      referee = "Jane Doe",
      fetched = "2026-10-09"
    )
  )
  expect_equal(sources_load(gamebook_empty(), path), stored)

  # nothing to do until the recheck
  expect_identical(update("2026-10-10"), stored)
  expect_length(asked, 0)
  update("2026-10-11")
  expect_equal(asked, c("a", "b"))
  update("2026-10-12")
  expect_length(asked, 0)
})

test_that("gamebook_update() keeps trying and never loses values", {
  path <- withr::local_tempfile(fileext = ".csv")
  games <- gamebook_games()[1, ]
  fetch <- function(book, today, rosters = gamebook_roster()) {
    local_mocked_bindings(
      gamebook_fetch = \(id) book(),
      gamebook_rosters = \(season) rosters
    )
    gamebook_update(games, path, as.Date(today), wait = 0)
  }

  # no gamebook yet
  expect_no_warning(none <- fetch(\() NULL, "2026-10-09"))
  expect_shape(none, nrow = 0)
  expect_snapshot(
    failed <- fetch(\() stop("HTTP 503 Service Unavailable."), "2026-10-09")
  )
  expect_shape(failed, nrow = 0)

  # incomplete values are completed the next day, not the same day
  incomplete <- \() gamebook_book(home_qb_number = NA_integer_)
  expect_snapshot(stored <- fetch(incomplete, "2026-10-09"))
  expect_equal(stored$away_qb_id, "00-0000001")
  expect_equal(stored$home_qb_id, NA_character_)
  same <- fetch(\() stop("not called"), "2026-10-09")
  expect_identical(same, stored)
  stored <- fetch(\() gamebook_book(), "2026-10-10")
  expect_equal(stored$home_qb_id, "00-0000002")

  # a worse gamebook at the recheck doesn't remove anything
  worse <- \() gamebook_book(away_qb_number = 99L, referee = NA_character_)
  again <- suppressWarnings(fetch(worse, "2026-10-11"))
  expect_equal(again[-10], stored[-10])
})

test_that("gamebook_update() asks for a missing gamebook once a day after two days", {
  path <- withr::local_tempfile(fileext = ".csv")
  games <- gamebook_games()[1, ]
  asked <- 0
  fetch <- function(today, book = NULL) {
    local_mocked_bindings(
      gamebook_fetch = function(id) {
        asked <<- asked + 1
        book
      },
      gamebook_rosters = \(season) gamebook_roster()
    )
    gamebook_update(games, path, as.Date(today), wait = 0)
  }

  # in every run on the next day
  fetch("2026-10-09")
  fetch("2026-10-09")
  expect_equal(asked, 2)
  stored <- fetch("2026-10-10")
  expect_equal(stored, gamebook_attempt(1L, as.Date("2026-10-10")))
  fetch("2026-10-10")
  expect_equal(asked, 3)
  # also if the gamebook fails
  expect_snapshot(
    stored <- fetch("2026-10-11", gamebook_book(gameday = "2026-10-01"))
  )
  expect_equal(stored$fetched, "2026-10-11")
  fetch("2026-10-11")
  fetch("2026-10-12")
  # not after two weeks
  fetch("2026-10-23")
  expect_equal(asked, 5)
})

test_that("gamebook_todo() asks for incomplete games once a day", {
  games <- gamebook_games()[1, ]
  stored <- gamebook_empty()[1, ]
  stored[] <- list(1L, "open", 60L, 5L, "a", "b", "A", "B", "C", "2026-10-09")
  todo <- function(col, today) {
    stored[[col]] <- NA
    gamebook_todo(games, stored, as.Date(today))
  }

  for (col in c("away_qb_id", "home_qb_id", "referee")) {
    expect_true(todo(!!col, "2026-10-10"))
    expect_false(todo(!!col, "2026-10-09"))
  }
  # there can be games without
  expect_false(todo("temp", "2026-10-10"))
})

test_that("gamebook_todo() stops after two weeks", {
  games <- gamebook_games()[1, ]
  stored <- gamebook_empty()[1, ]
  stored$gsis <- 1L
  stored$fetched <- "2026-10-20"
  todo <- function(today) gamebook_todo(games, stored, as.Date(today))

  expect_true(todo("2026-10-22"))
  expect_false(todo("2026-10-23"))
  # but a game that never had one
  expect_true(gamebook_todo(games, gamebook_empty(), as.Date("2027-02-01")))
  games$gsis <- NA
  expect_false(gamebook_todo(games, gamebook_empty(), as.Date("2027-02-01")))
})

test_that("gamebook_update() doesn't ask again if a request fails", {
  path <- withr::local_tempfile(fileext = ".csv")
  asked <- character()
  local_mocked_bindings(
    gamebook_fetch = function(id) {
      asked <<- c(asked, id)
      stop("HTTP 403 Forbidden.")
    },
    gamebook_rosters = \(season) gamebook_roster()
  )
  games <- gamebook_games()
  today <- as.Date("2026-10-09")

  suppressWarnings(gamebook_update(games, path, today, wait = 0))
  expect_equal(asked, "a")

  # a problem with one game doesn't stop the others
  local_mocked_bindings(
    gamebook_fetch = \(id) {
      gamebook_book(gameday = if (id == "a") "2026-01-01" else "2026-10-08")
    }
  )
  stored <- suppressWarnings(gamebook_update(games, path, today, wait = 0))
  expect_equal(stored$gsis, 2)
})

test_that("gamebook_game() takes the roof only if the venue leaves it open", {
  game <- function(venue, book) {
    games <- gamebook_games()[1, ]
    games$roof <- venue
    out <- suppressWarnings(gamebook_game(
      games,
      gamebook_book(roof = book),
      gamebook_roster(),
      as.Date("2026-10-09")
    ))
    paste(out$roof, out$temp, out$wind)
  }

  expect_equal(game(NA, "closed"), "closed NA NA")
  expect_equal(game(NA, "open"), "open 60 5")
  # says nothing about a retractable roof
  expect_equal(game(NA, NA), "NA NA NA")
  expect_equal(game(NA, "dome"), "NA NA NA")
  expect_equal(game(NA, "outdoors"), "NA NA NA")
  expect_equal(game("dome", "outdoors"), "NA NA NA")
  expect_equal(game("dome", "open"), "NA NA NA")
  expect_equal(game("outdoors", "closed"), "NA 60 5")
})

test_that("gamebook_game() fails if it's another game, and reports gaps", {
  game <- gamebook_games()[1, ]
  read <- function(..., roster = gamebook_roster()) {
    gamebook_game(game, gamebook_book(...), roster, as.Date("2026-10-09"))
  }

  expect_snapshot(error = TRUE, {
    read(gameday = "2026-10-06")
    read(gameday = NA_character_)
  })
  # no warning about the roof if the venue table knows it
  game$roof <- "dome"
  expect_no_warning(read(roof = NA))
  expect_equal(read(referee = "Ronald Torbert")$referee, "Ron Torbert")
  # Melbourne
  expect_equal(read(gameday = "2026-10-09")$gsis, 1)

  game$roof <- NA
  # e.g. because the rosters couldn't be loaded
  expect_snapshot(
    out <- read(roof = NA, referee = NA_character_, roster = NULL)
  )
  expect_all_true(is.na(unlist(out[c("away_qb_id", "home_qb_id")])))
})

test_that("gamebook_qb() finds exactly one player", {
  game <- gamebook_games()[1, ]
  qb <- function(roster, ..., week = 5L) {
    game$week <- week
    gamebook_qb(game, "away", gamebook_book(...), roster)$id
  }
  roster <- gamebook_roster()

  expect_equal(qb(roster), "00-0000001")
  # the roster of the week isn't there yet, or only later ones
  expect_equal(qb(roster, week = 7L), "00-0000001")
  expect_equal(qb(roster, week = 3L), NA_character_)
  expect_equal(qb(roster, away_qb_number = 11L), NA_character_)
  expect_equal(qb(roster, away_qb_name = "J.Other"), NA_character_)

  # the number is given twice
  twice <- rbind(roster, transform(roster[5, ], last_name = "X", gsis_id = "x"))
  expect_equal(qb(twice), "00-0000001")
  twins <- rbind(roster, transform(roster[5, ], gsis_id = "x"))
  expect_equal(qb(twins), NA_character_)
  # the latest roster counts
  new <- transform(roster, gsis_id = ifelse(week == 5, "new", gsis_id))
  expect_equal(qb(new), "new")
  expect_equal(qb(transform(roster, gsis_id = NA)), NA_character_)
})

test_that("gamebook_referee() uses the names of the history", {
  expect_equal(gamebook_referee("Ronald Torbert"), "Ron Torbert")
  expect_equal(gamebook_referee("Jane Doe"), "Jane Doe")
  expect_equal(gamebook_referee(NA_character_), NA_character_)
})
