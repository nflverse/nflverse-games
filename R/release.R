# Runs an update in a workflow. The stored values of the sources are assets of
# the release `sources`, the games those of `games`. Some stored values can't be
# fetched again (e.g. coaches), so they must never get lost.
release_update <- function(now = Sys.time()) {
  release_pull()
  release_backup(now)
  before <- release_state()
  previous <- csv_read(release_path("games.csv"), games_columns)

  # the stored values are uploaded even if the games are invalid
  games <- tryCatch(nflversegames(previous = previous), error = identity)
  release_push_sources(before)
  if (inherits(games, "error")) {
    stop(conditionMessage(games), call. = FALSE)
  }
  release_push_games(games, previous, now)
}

release_sources <- c("coaches", "espn", "ftn", "gamebook", "odds", "stadium")

release_path <- function(name) file.path("snapshots", "release", name)

release_pull <- function() {
  release_download("sources", dirname(sources_path("x")))
  release_download("games", dirname(release_path("x")), "games.csv")

  paths <- c(sources_path(release_sources), release_path("games.csv"))
  missing <- basename(paths[!file.exists(paths)])
  if (length(missing) > 0) {
    stop(
      "Stored files are missing: ",
      toString(missing),
      ". Restore them from a backup, see the README.",
      call. = FALSE
    )
  }
}

# Checksum and number of rows of every stored file
release_state <- function() {
  paths <- sources_path(release_sources)
  data.frame(
    path = paths,
    md5 = unname(tools::md5sum(paths)),
    rows = vapply(paths, \(x) length(readLines(x, warn = FALSE)), 1L)
  )
}

release_push_sources <- function(before) {
  after <- release_state()
  lost <- basename(after$path[after$rows < before$rows])
  if (length(lost) > 0) {
    stop("Stored files lost rows: ", toString(lost), call. = FALSE)
  }
  release_upload("sources", after$path[after$md5 != before$md5])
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

# One archive per day with everything that was downloaded, in one release per
# month
release_backup <- function(now) {
  day <- format(now, "%Y-%m-%d", tz = "UTC")
  tag <- paste0("backup-", substr(day, 1, 7))
  file <- paste0(day, ".tar.gz")
  if (!tag %in% release_tags()) {
    release_create(tag)
  }
  if (file %in% release_assets(tag)) {
    return(invisible(FALSE))
  }

  path <- file.path(tempdir(), file)
  files <- c(sources_path(release_sources), release_path("games.csv"))
  utils::tar(path, files, compression = "gzip", tar = "internal")
  release_upload(tag, path)
  invisible(TRUE)
}

release_download <- function(tag, dir, pattern = "*") {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  args <- c("download", tag, "--dir", dir, "--pattern", shQuote(pattern))
  release_gh(c(args, "--clobber"))
}

release_upload <- function(tag, paths) {
  if (length(paths) > 0) {
    release_gh(c("upload", tag, paths, "--clobber"))
  }
}

release_create <- function(tag) {
  release_gh(c("create", tag, "--title", tag, "--notes", tag, "--latest=false"))
}

release_tags <- function() {
  release_gh(c(
    "list",
    "--limit",
    "200",
    "--json",
    "tagName",
    "--jq",
    "'.[].tagName'"
  ))
}

release_assets <- function(tag) {
  release_gh(c("view", tag, "--json", "assets", "--jq", "'.assets[].name'"))
}

# Only this function calls GitHub, so that tests can replace it
release_gh <- function(args) {
  repo <- Sys.getenv("GITHUB_REPOSITORY", "nflverse/nflverse-games")
  out <- suppressWarnings(
    system2("gh", c("release", args, "--repo", repo), stdout = TRUE)
  )
  status <- attr(out, "status")
  if (!is.null(status)) {
    stop("gh release ", args[1], " failed (", status, ").", call. = FALSE)
  }
  out
}
