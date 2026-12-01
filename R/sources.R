# Every source other than the core is a table with one row per game, keyed by
# `gsis`, because `game_id` changes if a game moves to another week. The last
# good values are stored in one csv file per source.

# A failing source must not block the others
sources_try <- function(name, code) {
  tryCatch(
    code,
    error = function(e) {
      warning(
        "Source ",
        name,
        " failed, its last good values are kept: ",
        conditionMessage(e),
        call. = FALSE
      )
      NULL
    }
  )
}

# Replaces the `game_id` of a source by `gsis`. `ids` has the columns `game_id`
# and the ID of the source, which gives the source its name.
sources_match <- function(ids, games) {
  name <- setdiff(names(ids), "game_id")
  if (anyDuplicated(ids$game_id) > 0 || anyDuplicated(ids[[name]]) > 0) {
    stop("Duplicated games.", call. = FALSE)
  }

  gsis <- games$gsis[match(ids$game_id, games$game_id)]
  unknown <- is.na(gsis)
  if (any(unknown)) {
    warning(
      "Games of ",
      name,
      " that aren't in the core, or have no gsis: ",
      toString(ids$game_id[unknown]),
      call. = FALSE
    )
  }
  ids$gsis <- gsis
  ids[!unknown, c("gsis", name)]
}

# Fresh values win, unless they are NA. Games without fresh values are kept.
sources_merge <- function(fresh, last) {
  if (NROW(fresh) == 0) {
    return(last)
  }
  if (anyNA(fresh$gsis) || anyDuplicated(fresh$gsis) > 0) {
    stop("Fresh values need a unique gsis.", call. = FALSE)
  }

  row <- match(fresh$gsis, last$gsis)
  for (col in setdiff(names(last), "gsis")) {
    missing <- is.na(fresh[[col]])
    fresh[[col]][missing] <- last[[col]][row[missing]]
  }
  out <- rbind(fresh[names(last)], last[!last$gsis %in% fresh$gsis, ])
  out <- out[order(out$gsis), ]
  rownames(out) <- NULL
  out
}

# Games that have started and have stored values, which must not change anymore.
# A postponed game isn't frozen until its new kickoff.
sources_frozen <- function(games, last, now) {
  (sources_age(games, now) >= 0) %in% TRUE & games$gsis %in% last$gsis
}

# The hours since kickoff, negative before it. NA for games without a time.
sources_age <- function(games, now) {
  kickoff <- as.POSIXct(
    paste(games$gameday, games$gametime),
    format = "%Y-%m-%d %H:%M",
    tz = "America/New_York"
  )
  # as numbers, because different time zones give a warning
  (as.numeric(now) - as.numeric(kickoff)) / 3600
}

# Values that rarely change are in git, the others in a release. Paths are
# relative to the root of the repo, because the files are written too.
sources_in_git <- c("coaches", "espn", "ftn", "stadium")
sources_in_release <- c("gamebook", "odds")

sources_path <- function(name) {
  dir <- ifelse(
    name %in% sources_in_git,
    file.path("inst", "extdata", "current"),
    file.path("snapshots", "sources")
  )
  file.path(dir, paste0(name, ".csv"))
}

# `empty` has the columns and types of the source
sources_load <- function(empty, path) {
  if (!file.exists(path)) {
    return(empty)
  }
  csv_read(path, vapply(empty, class, ""))
}

sources_save <- function(x, path) {
  # in other locales, write.csv() silently changes special characters
  if (!l10n_info()[["UTF-8"]]) {
    stop("Saving a source needs a UTF-8 locale.", call. = FALSE)
  }
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  # in the same folder, so that a crash can't leave half a file
  tmp <- tempfile("save_", tmpdir = dirname(path))
  on.exit(unlink(tmp))
  utils::write.csv(x, tmp, row.names = FALSE, fileEncoding = "UTF-8")
  file.rename(tmp, path)
  invisible(x)
}
