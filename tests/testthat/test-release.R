test_that("release_update() only publishes what changed", {
  skip_if_not_installed("arrow")
  dir <- local_releases()
  stamp <- file.path(dir, "games", "timestamp.txt")

  expect_snapshot(release_update(release_now))
  expect_false(file.exists(stamp))

  games <- merge_history()
  games$referee <- c("José A", NA)
  local_mocked_bindings(nflversegames = function(previous) {
    expect_identical(previous, merge_history())
    writeLines(c("gsis", "1", "2", "3"), sources_path("odds"))
    games
  })
  expect_snapshot(release_update(release_now))
  expect_equal(readLines(stamp), "2026-12-01T10:00:00Z")
  published <- file.path(dir, "games")
  expect_identical(
    csv_read(file.path(published, "games.csv"), nflversegames_columns),
    games
  )
  expect_identical(readRDS(file.path(published, "games.rds")), games)
  expect_equal(
    as.data.frame(arrow::read_parquet(file.path(published, "games.parquet"))),
    games
  )
  expect_length(readLines(file.path(dir, "sources", "odds.csv")), 4)
})

test_that("release_update() saves the stored values even if games are invalid", {
  dir <- local_releases()
  local_mocked_bindings(nflversegames = function(previous) {
    writeLines(c("gsis", "1", "2", "3"), sources_path("odds"))
    writeLines(c("gsis", "1", "2", "3"), sources_path("coaches"))
    stop("Invalid games.")
  })
  before <- tools::md5sum(file.path(dir, "games", "games.csv"))

  expect_snapshot(release_update(release_now), error = TRUE)
  expect_length(readLines(file.path(dir, "sources", "odds.csv")), 4)
  # the workflow commits it
  expect_length(readLines(sources_path("coaches")), 4)
  expect_equal(tools::md5sum(file.path(dir, "games", "games.csv")), before)
})

test_that("release_update() undoes changes of files that lost rows", {
  dir <- local_releases()
  path <- sources_path("coaches")
  lines <- c("gsis,coach", "1,Jos\u00e9", "2,B")
  writeLines(lines, path, useBytes = TRUE)
  before <- tools::md5sum(path)
  local_mocked_bindings(nflversegames = function(previous) {
    writeLines(c("gsis", "1"), path)
    writeLines(c("gsis", "1"), sources_path("gamebook"))
    writeLines(c("gsis", "1", "2", "3"), sources_path("odds"))
    merge_history()
  })

  expect_snapshot(release_update(release_now), error = TRUE)
  expect_equal(tools::md5sum(path), before)
  for (name in c("gamebook", "odds")) {
    asset <- file.path(dir, "sources", paste0(name, ".csv"))
    expect_length(readLines(asset), 3)
  }
})

test_that("release_update() doesn't start without the files in git", {
  dir <- local_releases()
  file.remove(sources_path(c("coaches", "stadium")))
  local_mocked_bindings(nflversegames = \(previous) stop("not called"))

  expect_snapshot(release_update(release_now), error = TRUE)
})

test_that("release_update() goes on if files of the release are missing", {
  dir <- local_releases()
  path <- file.path(dir, "sources", "odds.csv")
  file.remove(path)
  local_mocked_bindings(nflversegames = function(previous) {
    expect_false(file.exists(sources_path("odds")))
    writeLines(c("gsis", "1"), sources_path("odds"))
    merge_history()
  })

  expect_snapshot(release_update(release_now))
  expect_equal(readLines(path), c("gsis", "1"))
})

test_that("release_update() uploads only files of the release that changed", {
  dir <- local_releases()
  writeLines("other", file.path(dir, "games", "games.rds"))
  path <- file.path(dir, "sources", c("odds.csv", "gamebook.csv"))
  Sys.setFileTime(path, release_now)
  local_mocked_bindings(nflversegames = function(previous) {
    # only the csv of the games is needed
    expect_equal(list.files("snapshots/release"), "games.csv")
    writeLines(c("gsis", "1", "9"), sources_path("odds"))
    writeLines(c("gsis", "1", "9"), sources_path("espn"))
    writeLines(c("2026-12-02", "", ""), coaches_checked_path())
    merge_history()
  })

  suppressMessages(release_update(release_now))
  expect_equal(readLines(path[1])[3], "9")
  expect_equal(file.mtime(path) == release_now, c(FALSE, TRUE))
  expect_equal(
    list.files(file.path(dir, "sources")),
    c("coaches_checked.txt", "gamebook.csv", "odds.csv")
  )
  checked <- file.path(dir, "sources", "coaches_checked.txt")
  expect_equal(readLines(checked)[1], "2026-12-02")
})

test_that("release_upload() needs files", {
  local_mocked_bindings(
    release_nflversedata = \(paths, tag) stop("not called")
  )

  expect_null(release_upload("sources", character()))
  # not even those that exist are uploaded
  path <- withr::local_tempfile(lines = "x")
  expect_snapshot(
    release_upload("sources", c(path, "odds.csv")),
    error = TRUE
  )
})

test_that("release_repo() is the repo of the workflow", {
  withr::local_envvar(GITHUB_REPOSITORY = NA)
  expect_equal(release_repo(), "nflverse/nflverse-games")
  withr::local_envvar(GITHUB_REPOSITORY = "a/b")
  expect_equal(release_repo(), "a/b")
})

test_that("release_push_games() doesn't publish a csv with other values", {
  dir <- local_releases()
  release_pull()
  games <- merge_history()
  # would be read as a missing value
  games$referee <- "NA"
  local_mocked_bindings(release_write_parquet = \(...) NULL)

  expect_snapshot(
    release_push_games(games, merge_history(), release_now),
    error = TRUE
  )
  expect_equal(list.files(file.path(dir, "games")), "games.csv")
})

test_that("release_remind() says when the next season can be frozen", {
  local_releases()
  games <- history_freeze_core()
  games$referee[1] <- "Somebody"
  remind <- function(games, today = history_freeze_today) {
    release_remind(games, today, 2021L)
  }
  expect_no_message(remind(merge_history()))

  csv_write(history_freeze_gamebook(), sources_path("gamebook"))
  expect_snapshot(remind(rbind(merge_history(), games)))
  expect_no_message(remind(games[1, ]))
  expect_no_message(remind(games, history_freeze_today - 1))
})

test_that("release_update() reminds of the freeze, even without changes", {
  local_releases()
  local_mocked_bindings(
    release_remind = \(games, today) message("Reminded ", today)
  )

  expect_snapshot(release_update(release_now))
})
