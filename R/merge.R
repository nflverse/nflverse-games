# `history` has the fixed files, so only the current seasons get sources and
# fixes. `core` is the output of core_parse() and `sources` a list of stored
# sources.
merge_games <- function(history, core, sources, fixes) {
  both <- intersect(history$season, core$season)
  if (length(both) > 0) {
    stop(
      "Seasons in the history and in the core: ",
      toString(both),
      call. = FALSE
    )
  }
  fixes_check_seasons(fixes, unique(history$season))

  rbind(history, merge_current(core, sources, fixes))
}

merge_current <- function(core, sources, fixes) {
  games <- merge_fill(merge_sources(core, sources))

  # `pfr` follows a fixed date or team, but a fix of `pfr` itself wins
  is_pfr <- fixes$column == "pfr"
  games <- fixes_apply(games, fixes[!is_pfr, ])
  games$pfr <- pfr_guess(games$gameday, games$home_team)
  games <- fixes_apply(games, fixes[is_pfr, ])

  core_compute(games)
}

# Adds the columns of the sources by `gsis`. A value of the core stays if the
# source has none.
merge_sources <- function(core, sources) {
  for (source in sources) {
    row <- match(core$gsis, source$gsis, incomparables = NA)
    for (col in setdiff(names(source), "gsis")) {
      value <- source[[col]][row]
      if (col %in% names(core)) {
        value <- ifelse(is.na(value), core[[col]], value)
      }
      core[[col]] <- value
    }
  }
  core
}

# Columns without source are NA, and internal columns are dropped
merge_fill <- function(core) {
  for (col in setdiff(names(nflversegames_columns), names(core))) {
    core[[col]] <- rep(
      as.vector(NA, mode = nflversegames_columns[[col]]),
      nrow(core)
    )
  }
  core[names(nflversegames_columns)]
}
