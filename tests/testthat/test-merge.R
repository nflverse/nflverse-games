test_that("merge_games() follows the contract", {
  games <- merge_games(merge_history(), merge_core(), list(), merge_no_fixes())
  types <- unlist(read_fixture("lee_types.json"))
  types <- types[setdiff(names(types), c("nfl_detail_id", "pff"))]

  expect_identical(class(games), "data.frame")
  expect_identical(attr(games, "row.names"), seq_len(nrow(games)))
  expect_identical(vapply(games, class, ""), types)
  expect_identical(nflversegames_columns, types)
  expect_equal(anyDuplicated(games$game_id), 0)
})

test_that("merge_games() doesn't change the history", {
  history <- merge_history()
  games <- merge_games(history, merge_core(), list(), merge_no_fixes())

  expect_identical(games[1:2, ], history)
})

test_that("merge_games() adds sources by gsis and keeps the core", {
  core <- merge_core()
  # a game without gsis gets nothing
  core$gsis[!core$game_id %in% c("2022_01_BUF_LA", "2022_01_PIT_CIN")][1] <- NA
  espn <- data.frame(
    gsis = c(99L, 58842L, 58838L, NA),
    espn = c("x", "b", "a", "y")
  )
  ftn <- data.frame(gsis = c(1L, 58838L), ftn = c(9L, 7L))
  games <- merge_games(
    merge_history(),
    core,
    list(espn, ftn),
    merge_no_fixes()
  )

  row <- match(c("2022_01_BUF_LA", "2022_01_PIT_CIN"), games$game_id)
  expect_equal(games$espn[row], c("a", "b"))
  expect_equal(games$ftn[row], c(7, NA))
  # IDs of the history come from the history only
  expect_all_true(is.na(games$ftn[1:2]))
  expect_equal(sum(!is.na(games$espn)), 2)

  expect_setequal(games$game_id[-(1:2)], core$game_id)
  expect_equal(games$result[row], c(-21, -3))
  expect_equal(games$weekday[row], c("Thursday", "Sunday"))
  expect_equal(games$pfr[row], c("202209080ram", "202209110cin"))
})

test_that("merge_games() prefers stored values to the core, and fixes to both", {
  stadium <- data.frame(gsis = c(58838L, 58842L), stadium = c("Frozen", NA))
  bills <- fix("stadium", "Frozen", "Fixed", "58838", "2022_01_BUF_LA")
  merged <- function(fixes) {
    games <- merge_games(merge_history(), merge_core(), list(stadium), fixes)
    ids <- c("2022_01_BUF_LA", "2022_01_PIT_CIN", "2022_02_LAC_KC")
    games$stadium[match(ids, games$game_id)]
  }

  expect_equal(
    merged(merge_no_fixes()),
    c("Frozen", "Paycor Stadium", "Arrowhead Stadium")
  )
  expect_no_warning(fixed <- merged(bills))
  expect_equal(fixed[1], "Fixed")
})

test_that("merge_games() fails if a fix is of a frozen season", {
  frozen <- fix(gsis = "1", game_id = "2020_01_KC_LV")

  expect_snapshot(
    merge_games(merge_history(), merge_core(), list(), frozen),
    error = TRUE
  )
})

test_that("merge_current() fixes before computing", {
  fix_bills <- function(...) {
    fix(..., gsis = "58838", game_id = "2022_01_BUF_LA")
  }
  fixes <- rbind(
    fix_bills("home_score", "10", "40"),
    fix_bills("gameday", "2022-09-08", "2022-09-10")
  )
  expect_no_warning(games <- merge_current(merge_core(), list(), fixes))

  game <- games[games$game_id == "2022_01_BUF_LA", ]
  expect_equal(c(game$result, game$total), c(9, 71))
  expect_equal(game$weekday, "Saturday")
  expect_equal(game$pfr, "202209100ram")
})

test_that("merge_current() prefers a fix of pfr to the guess", {
  fixes <- rbind(
    fix("gameday", "2022-09-08", "2022-09-10", "58838", "2022_01_BUF_LA"),
    fix("pfr", "202209100ram", "202209100buf", "58838", "2022_01_BUF_LA")
  )
  expect_no_warning(games <- merge_current(merge_core(), list(), fixes))

  row <- match("2022_01_BUF_LA", games$game_id)
  expect_equal(games$pfr[row], "202209100buf")
})

test_that("merge_games() fails if a season is in the history and the core", {
  core <- merge_core()
  core$season <- 2020L

  expect_snapshot(
    merge_games(merge_history(), core, list(), merge_no_fixes()),
    error = TRUE
  )
})
