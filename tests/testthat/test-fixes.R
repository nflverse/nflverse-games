test_that("the fixes of the package are valid", {
  expect_no_error(fixes_check_seasons(fixes_load(), history_seasons()))
})

test_that("fixes_load() reads one fix per record", {
  path <- withr::local_tempfile(fileext = ".dcf")
  writeLines(
    c(
      "# a comment: with a colon",
      "game_id: 2025_01_AA_BB",
      "gsis: 1",
      "column: referee",
      "from: NA",
      "to: Jos\u00e9 A",
      "reason: the source has",
      "  no: referee",
      "evidence: https://example.com/a?b=1#c",
      "date: 2026-11-30",
      "",
      "",
      "# the order of the tags doesn't matter",
      "date: 2026-11-30",
      "column: location",
      "from: Home",
      "to: Neutral",
      "game_id: 2025_01_AA_BB",
      "gsis: 1",
      "reason: wrong in the source",
      "evidence: https://example.com"
    ),
    path,
    useBytes = TRUE
  )

  expect_equal(
    fixes_load(path),
    rbind(
      fix(
        "referee",
        "NA",
        "Jos\u00e9 A",
        reason = "the source has no: referee",
        evidence = "https://example.com/a?b=1#c"
      ),
      fix()
    )
  )

  writeLines("# only comments", path)
  expect_shape(fixes_load(path), dim = c(0, 8))
})

test_that("fixes_load() never loses a fix", {
  path <- withr::local_tempfile(fileext = ".dcf")
  load <- function(...) {
    writeLines(c(...), path)
    fixes_load(path)
  }
  record <- paste0(names(fix()), ": ", unlist(fix()))

  expect_snapshot(error = TRUE, {
    # no empty line in between
    load(record, record)
    load(record, "to: Home")
    load(record, "note: hello")
    load(sub("^to:.*", "to:", record))
    load(record[-5])
    load(sub("Neutral", "Home", record), "", sub("^from.*", "#", record))
  })
})

test_that("fixes_validate() accepts valid fixes", {
  fixes <- rbind(
    fix(),
    fix("gametime", "NA", "20:15"),
    fix("gameday", "2025-09-07", "2025-09-08"),
    fix("spread_line", "-3", "-3.5"),
    fix("home_score", "20", "NA"),
    fix("roof", "dome", "NA"),
    fix("away_qb_id", "00-0000001", "00-0000002"),
    fix("away_qb_name", "One", "Two"),
    fix(gsis = "NA", game_id = "2025_02_CC_DD"),
    # only the ID is wrong
    fix("home_qb_id", "00-0000001", "00-0000002"),
    fix("home_qb_name", "Right", "Right")
  )

  expect_identical(fixes_validate(fixes), fixes)
  expect_identical(fixes_validate(fixes[0, ]), fixes[0, ])
})

test_that("fixes_validate() reports every problem", {
  expect_snapshot(error = TRUE, {
    fixes_validate(fix()[-1])
    fixes_validate(fix(from = ""))
    fixes_validate(fix(to = "Neutral "))
    fixes_validate(fix(gsis = "abc"))
    fixes_validate(fix(game_id = "2025_1_AA_BB"))
    fixes_validate(fix("result", "1", "2"))
    fixes_validate(fix("home_team", "BB", "CC"))
    fixes_validate(fix(evidence = "I saw it"))
    fixes_validate(fix(date = "30.11.2026"))
    fixes_validate(fix(date = "2026-11-30 or so"))
    fixes_validate(fix(to = "Home"))
    fixes_validate(fix("home_score", "20", "20.5"))
    fixes_validate(fix("home_score", "x", "20"))
    fixes_validate(fix("home_score", "20", "9999999999"))
    fixes_validate(fix("spread_line", "-3", "PK"))
    fixes_validate(fix("gameday", "2025-09-07", "2025-02-30"))
    fixes_validate(fix(to = "neutral"))
    fixes_validate(fix("gametime", "13:00", "25:00"))
    fixes_validate(fix("roof", "open", "retractable"))
    fixes_validate(rbind(fix(), fix(from = "NA", to = "Home")))
    fixes_validate(fix("away_qb_id", "00-0000001", "00-0000002"))
    fixes_validate(fix("home_qb_name", "One", "Two"))
    # several problems in different lines
    fixes_validate(rbind(fix(), fix("a", gsis = "b"), fix("c")))
  })
})

test_that("fixes_apply() changes only the fixed values", {
  fixes <- rbind(
    fix(),
    fix("home_score", "20", "21"),
    fix("spread_line", "2.5", "NA", gsis = "NA", game_id = "2025_02_CC_DD")
  )

  expected <- fix_games()
  expected$location[1] <- "Neutral"
  expected$home_score[1] <- 21L
  expected$spread_line[2] <- NA
  expect_no_warning(fixed <- fixes_apply(fix_games(), fixes))
  expect_identical(fixed, expected)
  expect_identical(fixes_apply(fix_games(), fixes[0, ]), fix_games())
})

test_that("fixes_apply() changes only the ID of a QB if the name is right", {
  fixes <- rbind(
    fix("away_qb_id", "00-0000001", "00-0000002"),
    fix("away_qb_name", "Right", "Right")
  )
  games <- fix_games()
  games$away_qb_id <- "00-0000001"
  games$away_qb_name <- "Right"

  expect_no_warning(fixed <- fixes_apply(games, fixes))
  expect_equal(fixed$away_qb_id, c("00-0000002", "00-0000001"))
  expect_equal(fixed$away_qb_name, games$away_qb_name)

  # the name changed in the source
  games$away_qb_name <- "Other"
  expect_snapshot(fixed <- fixes_apply(games, fixes))
})

test_that("fixes_apply() follows gsis if a game moves to another week", {
  games <- fix_games()
  games$game_id[1] <- "2025_05_AA_BB"

  expect_equal(fixes_apply(games, fix())$location, c("Neutral", "Home"))
})

test_that("fixes_apply() skips other seasons and columns", {
  fixes <- rbind(
    fix(gsis = "9", game_id = "2024_01_EE_FF"),
    fix("referee", "One", "Two")
  )

  expect_identical(fixes_apply(fix_games(), fixes), fix_games())
})

test_that("fixes_apply() removes the weather if the roof is closed", {
  closed <- fixes_apply(fix_games(), fix("roof", "outdoors", "closed"))
  expect_identical(closed$temp, c(NA, 60L))
  expect_identical(closed$wind, c(NA, 5L))

  # in any order
  both <- rbind(fix("temp", "60", "70"), fix("roof", "outdoors", "closed"))
  expect_identical(fixes_apply(fix_games(), both)$temp, c(NA, 60L))
  expect_identical(fixes_apply(fix_games(), both[2:1, ])$temp, c(NA, 60L))

  unknown <- fixes_apply(fix_games(), fix("roof", "outdoors", "NA"))
  expect_identical(unknown$roof, c(NA, "outdoors"))
  expect_identical(unknown$temp, c(NA, 60L))

  open <- fixes_apply(fix_games(), fix("roof", "outdoors", "open"))
  expect_identical(open$temp, c(60L, 60L))
})

test_that("fixes_apply() keeps fixes that don't match the source and warns", {
  games <- fix_games()

  games$home_score[1] <- 21L
  fixes <- fix("home_score", "20", "21")
  expect_snapshot(fixed <- fixes_apply(games, fixes))
  expect_equal(fixed$home_score[1], 21)

  games$home_score[1] <- 3L
  expect_snapshot(fixed <- fixes_apply(games, fixes))
  expect_equal(fixed$home_score[1], 21)

  games$home_score[1] <- NA
  expect_snapshot(fixed <- fixes_apply(games, fixes))
  expect_equal(fixed$home_score[1], 21)
})

test_that("fixes_apply() doesn't change the wrong game", {
  expect_snapshot(error = TRUE, {
    fixes_apply(fix_games(), fix(gsis = "2"))
    fixes_apply(fix_games(), fix(game_id = "2025_02_CC_DD"))
    fixes_apply(fix_games(), fix(gsis = "NA", game_id = "2025_03_CC_DD"))
    fixes_apply(fix_games(), fix(gsis = "NA"))
  })
})

test_that("fixes_check_seasons() fails if a fix is of a frozen season", {
  fixes <- rbind(fix(), fix(game_id = "2026_01_AA_BB"))

  expect_no_error(fixes_check_seasons(fixes, 1999:2024))
  expect_no_error(fixes_check_seasons(fixes[0, ], 1999:2026))
  expect_snapshot(fixes_check_seasons(fixes, 1999:2025), error = TRUE)
})

test_that("fixes_drop_season() only removes the records of the season", {
  lines <- c(
    "# the header",
    "# game_id: 2025_01_AA_BB",
    "",
    "game_id: 2025_01_AA_BB",
    "reason: long",
    "  text",
    "",
    "reason: the game_id: 2025_01_AA_BB",
    "game_id: 2026_01_AA_BB",
    "",
    "gsis: 2",
    "game_id: 2025_02_AA_BB"
  )

  expect_equal(fixes_drop_season(lines, 2025), lines[c(1:2, 7:9)])
})
