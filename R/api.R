# Only these two functions call nflapi, so that tests can replace them
api_fetch_games <- function(season) {
  raw <- api_request_games(season)
  # nflapi can't parse an empty response
  if (NROW(raw) == 0) {
    return(NULL)
  }
  nflapi::nflapi_parse_games(raw)
}

api_request_games <- function(season) nflapi::nflapi_games(season)
