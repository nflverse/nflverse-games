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

test_that("history_freeze() writes both files and drops the fixes", {
  dir <- withr::local_tempdir()
  history_write(merge_history(), dir)
  files <- list.files(dir)
  path <- withr::local_tempfile(fileext = ".dcf")
  other <- c("", paste0(names(fix()), ": ", fix(game_id = "2022_01_AA_BB")))
  writeLines(
    c(
      "# header",
      "",
      paste0(names(fix()), ": ", history_freeze_fix()),
      other
    ),
    path
  )
  core <- history_freeze_core()
  published <- rbind(
    merge_history(),
    merge_current(core, list(), history_freeze_fix())
  )
  freeze <- function(season = 2021, games = core, last = published) {
    history_freeze(season, games, list(), last, dir, path)
  }

  expect_snapshot(error = TRUE, {
    freeze(2022)
    freeze(2020)
    freeze(games = replace(core, "home_score", list(c(13L, NA))))
    freeze(games = history_freeze_unplayed())
    freeze(games = history_freeze_next())
    freeze(last = merge_history())
  })
  expect_equal(list.files(dir), files)

  freeze()
  expect_setequal(list.files(dir), c(files, "2021.csv", "fixed_2021.csv"))
  fixed <- csv_read(file.path(dir, "fixed_2021.csv"), games_columns)
  expect_identical(fixed, published[3:4, ], ignore_attr = "row.names")
  original <- csv_read(file.path(dir, "2021.csv"), games_columns)
  expect_equal(original$referee, c(NA_character_, NA))
  expect_equal(fixed$referee, c("Somebody", NA))
  expect_equal(readLines(path), c("# header", other))
})

test_that("history_save() fails if the file doesn't give the same games", {
  path <- file.path(withr::local_tempdir(), "2020.csv")
  games <- merge_history()
  history_save(games, path)
  expect_identical(csv_read(path, games_columns), games)

  games$referee <- "NA"
  before <- readLines(path)
  expect_snapshot(history_save(games, path), error = TRUE)
  expect_identical(readLines(path), before)
  expect_equal(list.files(dirname(path)), "2020.csv")
})
