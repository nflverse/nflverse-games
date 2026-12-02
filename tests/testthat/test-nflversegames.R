test_that("nflversegames() combines history, core, sources and fixes", {
  core <- merge_core()
  withr::local_dir(withr::local_tempdir())
  local_mocked_bindings(
    history_load = merge_history,
    core_fetch = \(seasons) core,
    espn_fetch = \(season) {
      data.frame(game_id = core$game_id[1:2], espn = c("a", "b"))
    },
    ftn_fetch = \(from) {
      data.frame(game_id = core$game_id, ftn = seq_len(nrow(core)))
    },
    odds_update = function(games, espn) {
      odds <- odds_empty()[1, ]
      odds$gsis <- 58838L
      odds$spread_line <- if (nrow(espn) == 2) 2.5 else NA
      odds
    },
    coaches_update = \(games) data.frame(gsis = 58838L, away_coach = "A"),
    gamebook_update = function(games) {
      book <- gamebook_empty()[1, ]
      book$gsis <- 58842L
      book$temp <- 71L
      book$roof <- "closed"
      book
    },
    fixes_load = \() {
      fix(
        "referee",
        "NA",
        "Somebody",
        gsis = "58838",
        game_id = "2022_01_BUF_LA"
      )
    }
  )

  games <- nflversegames(2022)

  expect_shape(games, dim = c(nrow(core) + 2, length(nflversegames_columns)))
  game <- games[games$game_id == "2022_01_BUF_LA", ]
  row <- match("2022_01_BUF_LA", core$game_id)
  expect_equal(game$espn, c("a", "b")[row])
  expect_equal(game$ftn, row)
  expect_equal(game$referee, "Somebody")
  expect_equal(game$spread_line, 2.5)
  expect_equal(game$away_coach, "A")
  game <- games[games$game_id == "2022_01_PIT_CIN", ]
  expect_equal(c(game$roof, game$temp), c("closed", "71"))
  expect_setequal(
    list.files("inst/extdata/current"),
    c("espn.csv", "ftn.csv", "stadium.csv")
  )

  # sources that fail don't lose IDs
  local_mocked_bindings(
    espn_fetch = \(season) stop("down"),
    ftn_fetch = \(from) stop("down")
  )
  expect_snapshot(again <- nflversegames(2022))
  expect_identical(again, games)

  # games that were published before must not get lost
  more <- rbind(games, games[1, ])
  more$game_id[nrow(more)] <- "2020_03_AA_BB"
  more$gsis[nrow(more)] <- 999L
  expect_snapshot(
    suppressWarnings(nflversegames(2022, previous = more)),
    error = TRUE
  )

  # all games of the core were played
  core$stadium <- "Renamed"
  expect_identical(suppressWarnings(nflversegames(2022)), games)
})
