test_that("stadium_update() freezes the name at kickoff", {
  path <- withr::local_tempfile(fileext = ".csv")
  games <- data.frame(
    gsis = c(1L, 2L, 3L, NA),
    gameday = "2026-09-13",
    gametime = c("13:00", "16:25", NA, "13:00"),
    stadium = c("Old A", "Old B", "Old C", "Old D")
  )
  update <- function(games, now) {
    stadium_update(games, path, as.POSIXct(now, tz = "UTC"))$stadium
  }

  # kickoff is 17:00 UTC
  expect_equal(update(games, "2026-09-13 16:59:00"), games$stadium[1:3])
  games$stadium <- c("New A", "New B", "New C", "New D")
  expect_equal(update(games, "2026-09-13 16:59:00"), games$stadium[1:3])

  games$stadium <- c("Wrong A", "Newer B", "Newer C", "Newer D")
  expect_equal(
    update(games, "2026-09-13 17:00:00"),
    c("New A", "Newer B", "Newer C")
  )
  # it stays frozen in other sessions and years
  expect_equal(
    update(games, "2030-01-01 00:00:00"),
    c("New A", "Newer B", "Newer C")
  )
  expect_equal(sources_load(stadium_empty(), path)$stadium[1], "New A")
})

test_that("stadium_update() takes the name of a game that it sees too late", {
  path <- withr::local_tempfile(fileext = ".csv")
  game <- data.frame(
    gsis = 1L,
    gameday = "2026-09-13",
    gametime = "13:00",
    stadium = "Name"
  )

  expect_equal(stadium_update(game, path)$stadium, "Name")
  game$stadium <- "Other"
  expect_equal(
    stadium_update(game, path, as.POSIXct("2026-09-14", tz = "UTC"))$stadium,
    "Name"
  )
})

test_that("stadium_update() updates a postponed game until its new kickoff", {
  path <- withr::local_tempfile(fileext = ".csv")
  now <- as.POSIXct("2026-09-14", tz = "UTC")
  game <- data.frame(
    gsis = 1L,
    gameday = "2026-09-13",
    gametime = "13:00",
    stadium = "Buffalo"
  )
  stadium_update(game, path, now)

  game$gameday <- "2026-09-15"
  game$stadium <- "Detroit"
  expect_equal(stadium_update(game, path, now)$stadium, "Detroit")
})
