test_that("espn_update() stores the IDs of all seasons by gsis", {
  path <- withr::local_tempfile(fileext = ".csv")
  local_mocked_bindings(espn_fetch = espn_fixture)

  ids <- espn_update(espn_games_fixture(), path)

  expect_equal(
    ids,
    data.frame(gsis = c(1L, 2L, 3L), espn = c("401", "402", "0403"))
  )
  expect_equal(sources_load(espn_empty(), path), ids)
})

test_that("espn_update() keeps the IDs of a season that fails", {
  path <- withr::local_tempfile(fileext = ".csv")
  games <- espn_games_fixture()
  local_mocked_bindings(espn_fetch = espn_fixture)
  ids <- espn_update(games, path)

  local_mocked_bindings(
    espn_fetch = function(season) {
      if (season == 2025) {
        stop("HTTP 403 Forbidden.")
      }
      data.frame(game_id = "2026_01_EE_FF", espn = "999")
    }
  )
  expect_snapshot(updated <- espn_update(games, path))
  expect_equal(updated$espn, c("401", "402", "999"))

  # e.g. a season that ESPN doesn't return anymore
  local_mocked_bindings(
    espn_fetch = \(season) data.frame(game_id = character(), espn = character())
  )
  expect_equal(espn_update(games, path)$espn, c("401", "402", "999"))
})

test_that("espn_update() keeps the ID of a game that moves to another week", {
  path <- withr::local_tempfile(fileext = ".csv")
  games <- espn_games_fixture()
  local_mocked_bindings(espn_fetch = espn_fixture)
  espn_update(games, path)

  # ESPN still has the old week
  games$game_id[2] <- "2025_05_CC_DD"
  expect_snapshot(ids <- espn_update(games, path))
  expect_equal(ids$espn[ids$gsis == 2], "402")
})
