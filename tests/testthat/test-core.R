test_that("core_build() follows the contract", {
  core <- core_build(read_fixture("games_2022.json"))
  types <- unlist(read_fixture("lee_types.json"))

  # v1_api_id is new, everything else is as in Lee's file
  cols <- setdiff(names(core), "v1_api_id")
  expect_equal(cols, intersect(names(types), cols))
  expect_equal(vapply(core[cols], class, ""), types[cols])
})

test_that("core_build() equals Lee's data", {
  core <- core_build(read_fixture("games_2022.json"))
  lee <- read_fixture("lee_2022.json")
  core <- core[match(lee$game_id, core$game_id), ]

  cols <- c(
    "game_id",
    "season",
    "game_type",
    "week",
    "gameday",
    "weekday",
    "gametime",
    "away_team",
    "away_score",
    "home_team",
    "home_score",
    "result",
    "total",
    "overtime",
    "old_game_id",
    "gsis",
    "div_game"
  )
  expect_equal(as.list(core[cols]), as.list(lee[cols]))
})

test_that("core_build() has no results of games that aren't final", {
  games <- read_fixture("games_2022.json")
  i <- match("2022_01_BUF_LA", games$nflverse_id)

  for (status in c("PREGAME", "INGAME", "HALFTIME", NA)) {
    games$status[i] <- status
    core <- core_build(games)
    game <- core[core$game_id == "2022_01_BUF_LA", ]
    cols <- c("away_score", "home_score", "result", "total", "overtime")
    expect_all_true(is.na(unlist(game[cols])))
  }
})

test_that("core_build() leaves the roof of retractable stadiums to the gamebook", {
  core <- core_build(read_fixture("games_2022.json"))

  expect_identical(
    core$roof[match(c("2022_01_BUF_LA", "2022_22_KC_PHI"), core$game_id)],
    c("dome", NA)
  )
})

test_that("core_build() removes trademark signs from stadiums", {
  games <- read_fixture("games_2022.json")
  games$venue[1] <- "Levi's\u00ae Stadium"
  core <- core_parse(games)

  expect_equal(core$stadium[1:2], c("Levi's Stadium", games$venue[2]))
})

test_that("core_build() translates conference championships", {
  core <- core_build(read_fixture("games_2022.json"))

  expect_setequal(core$game_type, c("REG", "WC", "DIV", "CON", "SB"))
})

test_that("core_build() fills in what depends on other games", {
  games <- read_fixture("games_2022.json")
  i <- match("2022_01_BUF_LA", games$nflverse_id)
  games$date[i] <- NA
  games$time[i] <- NA
  games$neutral_site[i] <- TRUE
  games$nflverse_id[i] <- "2022_01_LA_BUF"
  core <- core_build(games[rev(seq_len(nrow(games))), ])

  expect_identical(attr(core, "row.names"), seq_len(nrow(core)))
  game <- core[core$game_id == "2022_01_LA_BUF", ]
  expect_equal(game$away_team, "LA")
  expect_equal(game$location, "Neutral")
  expect_equal(game$gameday, "2022-09-11")
  expect_equal(game$weekday, "Sunday")
  expect_identical(game$gametime, NA_character_)
  expect_equal(c(game$away_rest, game$home_rest), c(7, 7))
  expect_false(is.unsorted(core$week))
  week_1 <- core$gameday[core$week == 1]
  expect_false(is.unsorted(week_1))

  # ties are sorted by home team
  games$nflverse_id[i] <- "2022_01_TB_BUF"
  games$date <- games$date[2]
  games$time <- games$time[2]
  week_1 <- core_build(games[rev(seq_len(nrow(games))), ])
  expect_false(is.unsorted(week_1$home_team[week_1$week == 1]))
})

test_that("core_fetch() returns the games of all seasons", {
  games <- read_fixture("games_2022.json")
  local_mocked_bindings(api_fetch_games = function(season) {
    if (season == 2024) {
      return(NULL)
    }
    games$season <- season
    games
  })

  # 2024 isn't scheduled yet
  core <- core_fetch(2022:2024, started = 2023)
  expect_equal(core$result[core$game_id == "2022_01_BUF_LA"], c(-21, -21))
  expect_shape(core, nrow = 2 * nrow(games))
  expect_equal(unique(core$season), c(2022, 2023))

  expect_snapshot(core_fetch(2022:2024, started = 2024), error = TRUE)
})

test_that("core_fetch() and nflversegames() work without current seasons", {
  local_mocked_bindings(api_fetch_games = \(season) NULL)
  core <- core_fetch(2024, started = 2023)
  expect_shape(core, nrow = 0)
  expect_identical(core_fetch(integer()), core)

  withr::local_dir(withr::local_tempdir())
  local_mocked_bindings(
    history_load = merge_history,
    ftn_fetch = \(from) data.frame(game_id = "2025_01_AA_BB", ftn = 1L),
    coaches_fetch = \() data.frame(team = "AA", coach = "A"),
    fixes_load = merge_no_fixes
  )
  expect_no_warning(games <- nflversegames(integer()))
  expect_identical(games, merge_history())
})

test_that("core_seasons() starts after the history", {
  expect_equal(core_seasons(1999:2025, 2026), 2026)
  expect_equal(core_seasons(1999:2025, 2027), 2026:2027)
  expect_length(core_seasons(1999:2026, 2026), 0)
  # the default uses the files of the package
  expect_equal(core_seasons(latest = 2026), 2026)
})

test_that("core_kickoff() converts to Eastern time", {
  kickoff <- core_kickoff(
    date = c("2022-09-09", "2023-01-03", "2022-11-13", "2026-12-27", NA),
    time = c(
      "2022-09-09T00:20:00Z",
      "2023-01-03T01:30:00Z",
      "2022-11-13T14:30:00Z",
      NA,
      NA
    )
  )

  expect_equal(
    kickoff$gameday,
    c("2022-09-08", "2023-01-02", "2022-11-13", "2026-12-27", NA)
  )
  expect_equal(kickoff$gametime, c("20:20", "20:30", "09:30", NA, NA))
})

test_that("core_weekday() doesn't depend on the locale", {
  withr::local_locale(LC_TIME = "C")
  expect_equal(
    core_weekday(c("2022-09-08", "2022-09-11", "2022-09-12", NA)),
    c("Thursday", "Sunday", "Monday", NA)
  )
})

test_that("core_fill_gameday() uses the Sunday of the week", {
  games <- data.frame(
    game_type = c(rep("REG", 7), "WC"),
    week = c(1, 1, 1, 2, 2, 16, 18, 19),
    # Wednesday, Sunday, Monday, Thursday, then undated games
    gameday = c(
      "2026-09-09",
      "2026-09-13",
      "2026-09-14",
      "2026-09-17",
      NA,
      NA,
      NA,
      NA
    )
  )

  # the Sundays of Lee. Playoff games stay undated
  expect_equal(
    core_fill_gameday(games)[5:8],
    c("2026-09-20", "2026-12-27", "2027-01-10", NA)
  )
  expect_equal(core_fill_gameday(games)[1:4], games$gameday[1:4])

  # a season that opens on a Wednesday
  expect_equal(core_fill_gameday(games[c(1, 6), ])[2], "2026-12-27")

  games$gameday <- NA_character_
  expect_snapshot(core_fill_gameday(games), error = TRUE)
})

test_that("core_rest() counts days between games of a season", {
  games <- data.frame(
    season = c(2024, 2025, 2025, 2025, 2025, 2025),
    week = c(18, 1, 2, 3, 4, 1),
    gameday = c(
      "2025-01-05",
      "2025-09-07",
      "2025-09-14",
      "2025-09-18",
      NA,
      NA
    ),
    away_team = c("A", "A", "C", "B", "A", "D"),
    home_team = c("B", "B", "A", "C", "B", "E")
  )

  # C has a bye in week 1, and nobody has rest days of an undated game
  expect_equal(
    core_rest(games),
    list(
      away = c(126L, 7L, 14L, 11L, NA, NA),
      home = c(126L, 7L, 7L, 4L, NA, NA)
    )
  )
})
