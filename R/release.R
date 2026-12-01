# Runs an update in a workflow. The games are assets of the release `games`. The
# stored values of the sources are either in git, where the workflow commits
# them, or assets of the release `sources`.
release_update <- function(now = Sys.time()) {
  release_pull()
  before <- release_state()
  previous <- csv_read(release_path("games.csv"), games_columns)

  # the stored values are saved even if the games are invalid
  games <- tryCatch(nflversegames(previous = previous), error = identity)
  release_push_sources(before)
  if (inherits(games, "error")) {
    stop(conditionMessage(games), call. = FALSE)
  }
  release_push_games(games, previous, now)
  release_remind(games, as.Date(now))
}

# GitHub shows the notice on the page of the run
release_remind <- function(games, today, season = history_next()) {
  games <- games[games$season == season, ]
  if (nrow(games) == 0) {
    return(invisible())
  }
  gamebook <- sources_load(gamebook_empty(), sources_path("gamebook"))
  if (length(history_missing(games, gamebook, today)) == 0) {
    message(
      "::notice::Season ",
      season,
      " is complete. Freeze it with data-raw/freeze_season.R."
    )
  }
}

release_path <- function(name) file.path("snapshots", "release", name)

# Files of the release `sources`. All of them can be fetched again.
release_files <- function() {
  c(sources_path(sources_in_release), coaches_checked_path())
}

release_pull <- function() {
  git <- sources_path(sources_in_git)
  missing <- basename(git[!file.exists(git)])
  if (length(missing) > 0) {
    stop("Files are missing in git: ", toString(missing), call. = FALSE)
  }

  release_download("games", "games.csv", dirname(release_path("x")))
  # an upload that failed can leave a gap
  paths <- release_files()
  is_there <- basename(paths) %in% release_assets("sources")
  for (path in paths[is_there]) {
    release_download("sources", basename(path), dirname(path))
  }
  if (!all(is_there)) {
    warning(
      "Files are missing in the release and will be fetched again: ",
      toString(basename(paths[!is_there])),
      call. = FALSE
    )
  }
}

# The lines of every stored file, or none if it doesn't exist
release_state <- function() {
  paths <- c(sources_path(sources_in_git), release_files())
  read <- \(x) if (file.exists(x)) readLines(x, warn = FALSE) else character()
  lapply(stats::setNames(nm = paths), read)
}

release_push_sources <- function(before) {
  after <- release_state()
  lost <- names(after)[lengths(after) < lengths(before)]
  if (length(lost) > 0) {
    # the workflow commits the files in git, so they mustn't stay like this
    for (path in lost) {
      writeLines(before[[path]], path, useBytes = TRUE)
    }
    stop("Stored files lost rows: ", toString(basename(lost)), call. = FALSE)
  }

  changed <- !mapply(identical, before, after)
  release_upload("sources", intersect(names(after)[changed], release_files()))
}

release_push_games <- function(games, previous, now) {
  if (identical(games, previous)) {
    message("No changes.")
    return(invisible(FALSE))
  }

  paths <- release_path(c("games.rds", "games.parquet", "games.csv"))
  saveRDS(games, paths[1])
  release_write_parquet(games, paths[2])
  utils::write.csv(games, paths[3], row.names = FALSE, fileEncoding = "UTF-8")
  # what others read must be what was validated
  if (!identical(csv_read(paths[3], games_columns), games)) {
    stop("The csv file doesn't equal the games.", call. = FALSE)
  }

  timestamp <- release_path("timestamp.txt")
  writeLines(format(now, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"), timestamp)
  # the timestamp comes last
  release_upload("games", paths)
  release_upload("games", timestamp)
  message("Published ", nrow(games), " games.")
  invisible(TRUE)
}

# Its own function, because arrow is suggested
release_write_parquet <- function(x, path) arrow::write_parquet(x, path)

release_download <- function(tag, file, dir) {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  release_gh(c("download", tag, "--pattern", file, "--dir", dir, "--clobber"))
}

release_upload <- function(tag, paths) {
  # nflversedata only skips missing files
  missing <- paths[!file.exists(paths)]
  if (length(missing) > 0) {
    stop("Files to upload are missing: ", toString(missing), call. = FALSE)
  }
  if (length(paths) > 0) {
    release_nflversedata(paths, tag)
  }
}

release_assets <- function(tag) {
  release_gh(c("view", tag, "--json", "assets", "--jq", "'.assets[].name'"))
}

release_repo <- function() {
  Sys.getenv("GITHUB_REPOSITORY", "nflverse/nflverse-games")
}

# Only the next two functions call GitHub, so that tests can replace them.
# Without the timestamp of nflversedata, because ours comes last.
release_nflversedata <- function(paths, tag) {
  nflversedata::nflverse_upload(
    paths,
    tag = tag,
    repo = release_repo(),
    timestamp = FALSE
  )
}

release_gh <- function(args) {
  out <- suppressWarnings(
    system2("gh", c("release", args, "--repo", release_repo()), stdout = TRUE)
  )
  status <- attr(out, "status")
  if (!is.null(status)) {
    stop("gh release ", args[1], " failed (", status, ").", call. = FALSE)
  }
  out
}
