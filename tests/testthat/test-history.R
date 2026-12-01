test_that("the history of the package is valid and was never edited", {
  games <- history_load()

  expect_shape(games, dim = c(7276, length(games_columns)))
  expect_equal(unique(games$season), 1999:2025)
  expect_identical(vapply(games, class, ""), games_columns)
  # a new season adds a line, no other line may change
  files <- list.files(history_dir(), full.names = TRUE)
  md5 <- paste(basename(files), unname(tools::md5sum(files)))
  expect_snapshot(writeLines(md5))
})

test_that("the fixed files are the originals with all manual fixes", {
  history <- history_load()
  core <- history[0, names(games_columns)]
  games <- merge_games(history, core, list(), fixes_load())

  files <- list.files(history_dir(), "^fixed_", full.names = TRUE)
  fixed <- do.call(rbind, lapply(files, csv_read, types = games_columns))
  expect_identical(fixed, games)
})

test_that("history_load() returns values and types unchanged", {
  dir <- withr::local_tempdir()
  games <- history_fixture()
  history_write(games, dir)

  expect_identical(history_load(dir), games)
})

test_that("history_load() fails if a season or the columns are wrong", {
  dir <- withr::local_tempdir()
  history_write(history_fixture(), dir)
  first <- readLines(file.path(dir, "1999.csv"))

  expect_snapshot(error = TRUE, {
    # a season in the wrong file
    file.copy(file.path(dir, "2000.csv"), file.path(dir, "2002.csv"))
    history_load(dir)
    file.remove(file.path(dir, c("2000.csv", "2002.csv")))
    # a gap
    history_load(dir)
    writeLines(sub("surface", "grass", first), file.path(dir, "1999.csv"))
    history_load(dir)
  })
})

test_that("history_validate() reports every problem", {
  expect_snapshot(error = TRUE, {
    games <- history_fixture()
    history_validate(games[-1, ], 1999:2001)
    history_validate(games, 1999:2002)
    games$gsis[2] <- NA
    games$result[3] <- NA
    games$game_id[2] <- games$game_id[1]
    history_validate(games, 1999:2001)
    games <- history_fixture()
    games$gsis[2] <- 1L
    history_validate(games, 1999:2001)
  })
})
