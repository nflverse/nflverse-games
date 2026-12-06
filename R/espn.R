espn_empty <- function() {
  data.frame(gsis = integer(), espn = character())
}

# Updates the stored ESPN IDs with those of the seasons in `games`, the output
# of core_parse(). A season that fails keeps its last good values.
espn_update <- function(games, path = sources_path("espn")) {
  out <- sources_load(espn_empty(), path)
  for (season in unique(games$season)) {
    fresh <- sources_try("espn", sources_match(espn_fetch(season), games))
    out <- sources_merge(fresh, out)
  }
  csv_write(out, path)
}

# Only this function calls nflverse.espn, so that tests can replace it
espn_fetch <- function(season) as.data.frame(nflverse.espn::espn_games(season))
