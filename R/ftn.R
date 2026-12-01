ftn_url <- paste0(
  "https://github.com/nflverse/nflverse-ftn/releases/download/raw/",
  "ftn_game_id_mapping.csv"
)

ftn_empty <- function() {
  data.frame(gsis = integer(), ftn = integer())
}

# Updates the stored FTN IDs with those of the seasons in `games`, the output of
# core_parse()
ftn_update <- function(games, path = sources_path("ftn"), from = ftn_url) {
  last <- sources_load(ftn_empty(), path)
  fresh <- sources_try("ftn", ftn_match(ftn_fetch(from), games))
  out <- sources_merge(fresh, last)

  # The mapping keeps the old week of a game that moved. A game that moved
  # before its ID was stored needs a look.
  missing <- !games$gsis %in% out$gsis
  if (any(missing)) {
    warning(
      "Games without ftn: ",
      toString(games$game_id[missing]),
      call. = FALSE
    )
  }
  sources_save(out, path)
}

# The mapping starts in 2022
ftn_fetch <- function(from) {
  ids <- csv_read(
    from,
    c(nflverse_game_id = "character", ftn_game_id = "integer")
  )
  data.frame(game_id = ids$nflverse_game_id, ftn = ids$ftn_game_id)
}

ftn_match <- function(ids, games) {
  season <- as.integer(substr(ids$game_id, 1, 4))
  sources_match(ids[season %in% games$season, ], games)
}
