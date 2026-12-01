test_that("ftn_update() stores the IDs of the seasons of the core by gsis", {
  dir <- withr::local_tempdir()
  path <- file.path(dir, "ftn.csv")
  from <- file.path(dir, "mapping.csv")
  writeLines(
    c(
      "nflverse_game_id,ftn_game_id",
      "2026_01_EE_FF,30",
      "2025_02_CC_DD,20",
      "2025_01_AA_BB,10",
      "2024_01_GG_HH,5"
    ),
    from
  )

  ids <- ftn_update(espn_games_fixture(), path, from)

  expect_equal(ids, data.frame(gsis = 1:3, ftn = c(10L, 20L, 30L)))
  expect_equal(sources_load(ftn_empty(), path), ids)

  # a game that moved keeps its ID
  games <- espn_games_fixture()
  games$game_id[2] <- "2025_05_CC_DD"
  expect_snapshot(moved <- ftn_update(games, path, from))
  expect_equal(moved, ids)
})

test_that("ftn_update() reports games without ID", {
  dir <- withr::local_tempdir()
  from <- file.path(dir, "mapping.csv")
  writeLines(c("nflverse_game_id,ftn_game_id", "2025_01_AA_BB,10"), from)

  expect_snapshot(
    ids <- ftn_update(espn_games_fixture(), file.path(dir, "ftn.csv"), from)
  )
  expect_equal(ids$gsis, 1)
})

test_that("ftn_update() keeps the last IDs if the mapping can't be used", {
  dir <- withr::local_tempdir()
  path <- file.path(dir, "ftn.csv")
  last <- data.frame(gsis = 1:3, ftn = 1:3)
  sources_save(last, path)
  from <- file.path(dir, "mapping.csv")

  # an unexpected column, and an ID that is no number
  for (line in c("nflverse_game_id,id", "nflverse_game_id,ftn_game_id")) {
    writeLines(c(line, "2025_01_AA_BB,abc"), from)
    expect_warning(
      ids <- withCallingHandlers(
        ftn_update(espn_games_fixture(), path, from),
        warning = function(w) {
          if (!startsWith(conditionMessage(w), "Source ftn failed")) {
            invokeRestart("muffleWarning")
          }
        }
      ),
      "Source ftn failed"
    )
    expect_equal(ids, last)
  }
})
