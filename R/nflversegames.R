#' Build the games data
#'
#' @description
#' Combines the frozen history with the games of the current seasons. It updates
#' the stored values of ESPN (IDs, odds, coaches), FTN, the gamebooks and the
#' names of the stadiums, and applies the manual fixes of `inst/fixes.dcf` to
#' the current seasons.
#'
#' It reads and writes the stored values in the working directory, so it has to
#' run from the root of the repo. Coaches, IDs and stadium names are in
#' `inst/extdata/current`, odds and gamebooks in `snapshots/sources`.
#'
#' @param seasons Seasons that aren't part of the history. Defaults to all
#'   seasons after it.
#' @param previous The games that were published last. If given, it's an error
#'   to lose one of its games, results or IDs.
#' @return A data frame with one row per game and the columns of
#'   [nflreadr::load_schedules()], without `nfl_detail_id` and `pff`.
#' @export
#' @examples
#' \dontrun{
#' nflversegames()
#' }
nflversegames <- function(seasons = core_seasons(), previous = NULL) {
  history <- history_load()
  core <- core_fetch(seasons)
  games <- merge_games(
    history,
    core,
    nflversegames_sources(core),
    fixes_load()
  )
  validate_games(games, previous)
}

nflversegames_sources <- function(core) {
  espn <- espn_update(core)
  list(
    stadium_update(core),
    espn,
    ftn_update(core),
    odds_update(core, espn),
    coaches_update(core),
    gamebook_update(core)
  )
}

# The columns of the games data, with the types of Lee's file
nflversegames_columns <- c(
  game_id = "character",
  season = "integer",
  game_type = "character",
  week = "integer",
  gameday = "character",
  weekday = "character",
  gametime = "character",
  away_team = "character",
  away_score = "integer",
  home_team = "character",
  home_score = "integer",
  location = "character",
  result = "integer",
  total = "integer",
  overtime = "integer",
  old_game_id = "character",
  gsis = "integer",
  pfr = "character",
  espn = "character",
  ftn = "integer",
  away_rest = "integer",
  home_rest = "integer",
  away_moneyline = "integer",
  home_moneyline = "integer",
  spread_line = "numeric",
  away_spread_odds = "integer",
  home_spread_odds = "integer",
  total_line = "numeric",
  under_odds = "integer",
  over_odds = "integer",
  div_game = "integer",
  roof = "character",
  surface = "character",
  temp = "integer",
  wind = "integer",
  away_qb_id = "character",
  home_qb_id = "character",
  away_qb_name = "character",
  home_qb_name = "character",
  away_coach = "character",
  home_coach = "character",
  referee = "character",
  stadium_id = "character",
  stadium = "character"
)
