test_that("merge_games() follows the contract", {
  games <- merge_games(merge_history(), merge_core(), list(), merge_no_fixes())
  types <- unlist(read_fixture("lee_types.json"))
  types <- types[setdiff(names(types), c("nfl_detail_id", "pff"))]

  expect_identical(class(games), "data.frame")
  expect_identical(attr(games, "row.names"), seq_len(nrow(games)))
  expect_identical(vapply(games, class, ""), types)
  expect_identical(games_columns, types)
  expect_equal(anyDuplicated(games$game_id), 0)
})

test_that("merge_games() doesn't change the history", {
  history <- merge_history()
  games <- merge_games(history, merge_core(), list(), merge_no_fixes())

  expect_identical(games[1:2, ], history)
})

test_that("merge_games() adds sources by gsis and keeps the core", {
  core <- merge_core()
  espn <- data.frame(gsis = c(99L, 58842L, 58838L), espn = c("x", "b", "a"))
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

test_that("merge_games() fixes history and core before computing", {
  fix_bills <- function(...) {
    fix(..., gsis = "58838", game_id = "2022_01_BUF_LA")
  }
  fix_lv <- function(...) fix(..., gsis = "2", game_id = "2020_02_LV_KC")
  fixes <- rbind(
    fix_bills("home_score", "10", "40"),
    fix_bills("gameday", "2022-09-08", "2022-09-10"),
    fix_lv("gameday", "2020-09-20", "2020-09-21"),
    fix_lv("home_score", "17", "27")
  )
  expect_no_warning(
    games <- merge_games(merge_history(), merge_core(), list(), fixes)
  )

  game <- games[games$game_id == "2022_01_BUF_LA", ]
  expect_equal(c(game$result, game$total), c(9, 71))
  expect_equal(game$weekday, "Saturday")
  expect_equal(game$pfr, "202209100ram")

  expect_equal(games$result[1:2], c(3, 7))
  expect_equal(games$weekday[1:2], c("Thursday", "Monday"))
  expect_equal(games$pfr[1:2], c("lee1", "lee2"))
  # only the rest days that the fix changed
  expect_equal(games$away_rest[1:2], c(7, 11))
  expect_equal(games$home_rest[1:2], c(7, 11))
})

test_that("merge_games() corrects the rest days of 2019 and 2021", {
  rest <- function(season) {
    history <- merge_history()
    history$season <- season
    history$game_id <- sub("2020", season, history$game_id)
    games <- merge_games(history, merge_core(), list(), merge_no_fixes())
    c(games$away_rest[2], games$home_rest[2])
  }

  # Lee has 6 and 5
  expect_equal(rest(2019L), c(10, 10))
  expect_equal(rest(2020L), c(6, 5))
  expect_equal(rest(2021L), c(10, 10))
})

test_that("merge_games() prefers a fix of pfr to the guess", {
  fixes <- rbind(
    fix("gameday", "2022-09-08", "2022-09-10", "58838", "2022_01_BUF_LA"),
    fix("pfr", "202209100ram", "202209100buf", "58838", "2022_01_BUF_LA"),
    fix("pfr", "lee1", "fixed", "1", "2020_01_KC_LV")
  )
  expect_no_warning(
    games <- merge_games(merge_history(), merge_core(), list(), fixes)
  )

  expect_equal(
    games$pfr[match(c("2020_01_KC_LV", "2022_01_BUF_LA"), games$game_id)],
    c("fixed", "202209100buf")
  )
})

test_that("merge_games() fails if a season is in the history and the core", {
  core <- merge_core()
  core$season <- 2020L

  expect_snapshot(
    merge_games(merge_history(), core, list(), merge_no_fixes()),
    error = TRUE
  )
})
