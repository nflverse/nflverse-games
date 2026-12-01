test_that("the history of the package is valid and no file changed by accident", {
  games <- history_load()

  expect_shape(games, dim = c(7276, length(games_columns)))
  expect_equal(unique(games$season), 1999:2025)
  expect_identical(vapply(games, class, ""), games_columns)
  # a new season adds two lines, and a correction changes the one of the
  # fixed file. The others may never change.
  files <- list.files(history_dir(), full.names = TRUE)
  md5 <- paste(basename(files), unname(tools::md5sum(files)))
  expect_snapshot(writeLines(md5))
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
  first <- readLines(file.path(dir, "fixed_1999.csv"))

  expect_snapshot(error = TRUE, {
    # a season in the wrong file
    file.copy(
      file.path(dir, "fixed_2000.csv"),
      file.path(dir, "fixed_2002.csv")
    )
    history_load(dir)
    file.remove(file.path(dir, c("fixed_2000.csv", "fixed_2002.csv")))
    # a gap
    history_load(dir)
    writeLines(sub("surface", "grass", first), file.path(dir, "fixed_1999.csv"))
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
