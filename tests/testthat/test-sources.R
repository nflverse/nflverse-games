test_that("sources_match() skips games without gsis and rejects duplicates", {
  games <- espn_games_fixture()
  games$gsis[1] <- NA

  expect_snapshot(ids <- sources_match(espn_fixture(2025), games))
  expect_equal(ids, data.frame(gsis = 2L, espn = "402"))

  expect_snapshot(error = TRUE, {
    sources_match(data.frame(game_id = games$game_id[2:3], espn = "1"), games)
    sources_match(
      data.frame(game_id = games$game_id[2], espn = c("1", "2")),
      games
    )
  })
})

test_that("sources_merge() prefers fresh values and never loses old ones", {
  last <- data.frame(
    gsis = 1:3,
    a = c("old", "old", "old"),
    b = c(1, 2, NA)
  )
  # in another order of rows and columns
  fresh <- data.frame(
    b = c(40, NA, 20),
    gsis = c(4L, 3L, 2L),
    a = c("new", "new", NA)
  )

  expect_equal(
    sources_merge(fresh, last),
    data.frame(
      gsis = 1:4,
      a = c("old", "old", "new", "new"),
      b = c(1, 20, NA, 40)
    )
  )
  expect_equal(sources_merge(fresh[0, ], last), last)
  expect_equal(sources_merge(NULL, last), last)
})

test_that("sources_merge() needs a unique gsis", {
  last <- data.frame(gsis = 1L, a = "old")

  expect_snapshot(error = TRUE, {
    sources_merge(data.frame(gsis = c(2L, 2L), a = "new"), last)
    sources_merge(data.frame(gsis = NA_integer_, a = "new"), last)
  })
})

test_that("sources_try() turns errors into warnings", {
  expect_snapshot(failed <- sources_try("x", stop("no connection")))
  expect_null(failed)
  expect_equal(sources_try("x", 1), 1)
})

test_that("sources_save() and sources_load() keep values and types", {
  dir <- withr::local_tempdir()
  path <- file.path(dir, "new", "x.csv")
  x <- data.frame(
    gsis = c(1L, NA),
    id = c("0012", NA),
    name = c("a \"b\", cé", "")
  )

  expect_equal(sources_load(x[0, ], path), x[0, ])
  sources_save(x, path)
  expect_identical(sources_load(x[0, ], path), x)
  sources_save(x[1, ], path)
  expect_identical(sources_load(x[0, ], path), x[1, ])
  expect_equal(list.files(dirname(path)), "x.csv")
})

test_that("sources_save() needs a UTF-8 locale", {
  path <- withr::local_tempfile(fileext = ".csv")
  withr::local_locale(LC_CTYPE = "C")

  expect_snapshot(sources_save(data.frame(gsis = 1L), path), error = TRUE)
  expect_false(file.exists(path))
})

test_that("sources_load() fails if the columns changed", {
  path <- file.path(withr::local_tempdir(), "x.csv")
  sources_save(data.frame(gsis = 1L, other = "a"), path)

  expect_snapshot(
    sources_load(data.frame(gsis = 1L, id = "a"), path),
    error = TRUE
  )
})

test_that("sources_path() has one file per source", {
  expect_equal(
    sources_path(c("espn", "odds")),
    c("inst/extdata/current/espn.csv", "snapshots/sources/odds.csv")
  )
  expect_setequal(
    sources_path(sources_in_git),
    file.path(
      "inst/extdata/current",
      c("coaches.csv", "espn.csv", "ftn.csv", "stadium.csv")
    )
  )
})
