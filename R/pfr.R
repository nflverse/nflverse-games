# PFR can't be scraped, so its ID is guessed from the date and the home team. It
# isn't a stored source, because it follows the date if a game is rescheduled.
# PFR's home team of a Super Bowl can be the other one. Those need a manual fix.
pfr_guess <- function(gameday, home_team) {
  code <- pfr_codes[home_team]
  unknown <- unique(home_team[is.na(code) & !is.na(home_team)])
  if (length(unknown) > 0) {
    warning("Teams without PFR code: ", toString(unknown), ".", call. = FALSE)
  }

  id <- paste0(gsub("-", "", gameday), "0", code, recycle0 = TRUE)
  id[is.na(gameday) | is.na(code)] <- NA
  id
}

# fmt: skip
pfr_codes <- c(
  ARI = "crd", ATL = "atl", BAL = "rav", BUF = "buf", CAR = "car", CHI = "chi",
  CIN = "cin", CLE = "cle", DAL = "dal", DEN = "den", DET = "det", GB = "gnb",
  HOU = "htx", IND = "clt", JAX = "jax", KC = "kan", LA = "ram", LAC = "sdg",
  LV = "rai", MIA = "mia", MIN = "min", NE = "nwe", NO = "nor", NYG = "nyg",
  NYJ = "nyj", PHI = "phi", PIT = "pit", SEA = "sea", SF = "sfo", TB = "tam",
  TEN = "oti", WAS = "was",
  # before they moved
  OAK = "rai", SD = "sdg", STL = "ram"
)
