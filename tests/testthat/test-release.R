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
    writeLines(c("gsis", "1", "2", "3"), sources_path("coaches"))
    games
  })
  expect_snapshot(release_update(release_now))
  expect_equal(readLines(stamp), "2026-12-01T10:00:00Z")
  published <- file.path(dir, "games")
  expect_identical(
    csv_read(file.path(published, "games.csv"), games_columns),
    games
  )
  expect_identical(readRDS(file.path(published, "games.rds")), games)
  expect_equal(
    as.data.frame(arrow::read_parquet(file.path(published, "games.parquet"))),
    games
  )
  expect_length(readLines(file.path(dir, "sources", "coaches.csv")), 4)
})

test_that("release_update() saves the stored values even if games are invalid", {
  dir <- local_releases()
  local_mocked_bindings(nflversegames = function(previous) {
    writeLines(c("gsis", "1", "2", "3"), sources_path("coaches"))
    stop("Invalid games.")
  })
  before <- tools::md5sum(file.path(dir, "games", "games.csv"))

  expect_snapshot(release_update(release_now), error = TRUE)
  expect_length(readLines(file.path(dir, "sources", "coaches.csv")), 4)
  expect_equal(tools::md5sum(file.path(dir, "games", "games.csv")), before)
})

test_that("release_update() never uploads a file that lost rows", {
  dir <- local_releases()
  local_mocked_bindings(nflversegames = function(previous) {
    writeLines(c("gsis", "1"), sources_path("coaches"))
    writeLines(c("gsis", "1", "2", "3"), sources_path("odds"))
    merge_history()
  })

  expect_snapshot(release_update(release_now), error = TRUE)
  for (name in c("coaches", "odds")) {
    path <- file.path(dir, "sources", paste0(name, ".csv"))
    expect_length(readLines(path), 3)
  }
})

test_that("release_update() doesn't start if a stored file is missing", {
  dir <- local_releases()
  file.remove(file.path(dir, "sources", "coaches.csv"))
  file.remove(file.path(dir, "games", "games.csv"))
  local_mocked_bindings(nflversegames = \(previous) stop("not called"))

  expect_snapshot(release_update(release_now), error = TRUE)
  expect_length(list.files(file.path(dir, "sources")), 5)
})

test_that("release_backup() saves one archive per day", {
  dir <- local_releases()
  release_pull()

  expect_true(release_backup(release_now))
  expect_false(release_backup(release_now))
  expect_true(release_backup(release_now + 24 * 3600))
  expect_true(release_backup(release_now + 31 * 24 * 3600))
  december <- file.path(dir, "backup-2026-12")
  expect_equal(
    list.files(december),
    c("2026-12-01.tar.gz", "2026-12-02.tar.gz")
  )
  expect_equal(
    list.files(file.path(dir, "backup-2027-01")),
    "2027-01-01.tar.gz"
  )

  # it can be restored
  files <- utils::untar(
    file.path(december, "2026-12-01.tar.gz"),
    list = TRUE,
    tar = "internal"
  )
  expect_setequal(
    files,
    c(sources_path(release_sources), release_path("games.csv"))
  )
})

test_that("release_upload() needs files", {
  local_mocked_bindings(release_gh = \(args) stop("not called"))

  expect_null(release_upload("sources", character()))
})

test_that("release_update() backs up first and uploads only changed files", {
  dir <- local_releases()
  writeLines("other", file.path(dir, "games", "games.rds"))
  path <- file.path(dir, "sources", c("espn.csv", "ftn.csv"))
  Sys.setFileTime(path, release_now)
  local_mocked_bindings(nflversegames = function(previous) {
    expect_true("backup-2026-12" %in% list.files(dir))
    # only the csv of the games is needed
    expect_equal(list.files("snapshots/release"), "games.csv")
    writeLines(c("gsis", "1", "9"), sources_path("espn"))
    merge_history()
  })

  suppressMessages(release_update(release_now))
  expect_equal(readLines(path[1])[3], "9")
  expect_equal(file.mtime(path) == release_now, c(FALSE, TRUE))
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
