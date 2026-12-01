# A folder that acts as the releases of the repo
local_releases <- function(env = parent.frame()) {
  dir <- withr::local_tempdir(.local_envir = env)
  withr::local_dir(withr::local_tempdir(.local_envir = env), .local_envir = env)
  games <- merge_history()

  fake <- function(args) {
    tag <- file.path(dir, args[2])
    switch(
      args[1],
      view = list.files(tag),
      download = stopifnot(
        file.copy(file.path(tag, args[4]), args[6], overwrite = TRUE)
      )
    )
  }
  local_mocked_bindings(
    release_gh = fake,
    release_nflversedata = \(paths, tag) {
      stopifnot(file.copy(paths, file.path(dir, tag), overwrite = TRUE))
    },
    nflversegames = \(previous) games,
    .env = env
  )

  dir.create(file.path(dir, "sources"))
  dir.create(file.path(dir, "games"))
  dir.create(dirname(sources_path("coaches")), recursive = TRUE)
  lines <- c("gsis", "1", "2")
  for (path in sources_path(sources_in_git)) {
    writeLines(lines, path)
  }
  for (path in release_files()) {
    writeLines(lines, file.path(dir, "sources", basename(path)))
  }
  write.csv(games, file.path(dir, "games", "games.csv"), row.names = FALSE)
  dir
}

release_now <- as.POSIXct("2026-12-01 10:00:00", tz = "UTC")
