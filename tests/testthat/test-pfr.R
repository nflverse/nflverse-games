test_that("pfr_guess() equals IDs of every team that were scraped from PFR", {
  scraped <- list(
    ARI = c("2023-09-17", "202309170crd"),
    ATL = c("2023-09-10", "202309100atl"),
    BAL = c("2023-09-10", "202309100rav"),
    BUF = c("2023-09-17", "202309170buf"),
    CAR = c("2023-09-18", "202309180car"),
    CHI = c("2023-09-10", "202309100chi"),
    CIN = c("2023-09-17", "202309170cin"),
    CLE = c("2023-09-10", "202309100cle"),
    DAL = c("2023-09-17", "202309170dal"),
    DEN = c("2023-09-10", "202309100den"),
    DET = c("2023-09-17", "202309170det"),
    GB = c("2023-09-24", "202309240gnb"),
    HOU = c("2023-09-17", "202309170htx"),
    IND = c("2023-09-10", "202309100clt"),
    JAX = c("2023-09-17", "202309170jax"),
    KC = c("2023-09-07", "202309070kan"),
    LA = c("2023-09-17", "202309170ram"),
    LAC = c("2023-09-10", "202309100sdg"),
    LV = c("2023-09-24", "202309240rai"),
    MIA = c("2023-09-24", "202309240mia"),
    MIN = c("2023-09-10", "202309100min"),
    NE = c("2023-09-10", "202309100nwe"),
    NO = c("2023-09-10", "202309100nor"),
    NYG = c("2023-09-10", "202309100nyg"),
    NYJ = c("2023-09-11", "202309110nyj"),
    PHI = c("2023-09-14", "202309140phi"),
    PIT = c("2023-09-10", "202309100pit"),
    SEA = c("2023-09-10", "202309100sea"),
    SF = c("2023-09-21", "202309210sfo"),
    TB = c("2023-09-17", "202309170tam"),
    TEN = c("2023-09-17", "202309170oti"),
    WAS = c("2023-09-10", "202309100was")
  )

  expect_length(scraped, 32)
  expect_equal(
    pfr_guess(vapply(scraped, \(x) x[1], ""), names(scraped)),
    vapply(scraped, \(x) x[2], ""),
    ignore_attr = TRUE
  )
})

test_that("pfr_guess() knows teams that moved", {
  # as in Lee's data
  expect_equal(
    pfr_guess(
      c("2019-09-09", "2016-09-18", "2015-09-13"),
      c("OAK", "SD", "STL")
    ),
    c("201909090rai", "201609180sdg", "201509130ram")
  )
})

test_that("pfr_guess() doesn't guess without date or known team", {
  expect_no_warning(
    ids <- pfr_guess(c(NA, "2026-09-13"), c("KC", NA))
  )
  expect_identical(ids, c(NA_character_, NA_character_))

  expect_snapshot(ids <- pfr_guess(rep("2026-09-13", 3), c("XX", "KC", "XX")))
  expect_identical(ids, c(NA, "202609130kan", NA))
  expect_identical(pfr_guess(character(), character()), character())
})
