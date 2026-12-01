# A folder that acts as the releases of the repo
local_releases <- function(env = parent.frame()) {
  dir <- withr::local_tempdir(.local_envir = env)
  withr::local_dir(withr::local_tempdir(.local_envir = env), .local_envir = env)
  games <- merge_history()

  fake <- function(args) {
    tag <- file.path(dir, args[2])
    switch(
      args[1],
      list = list.files(dir),
      view = list.files(tag),
      create = dir.create(tag),
      upload = file.copy(
        setdiff(args[-(1:2)], "--clobber"),
        tag,
        overwrite = TRUE
      ),
      download = file.copy(
        list.files(tag, glob2rx(gsub("'", "", args[6])), full.names = TRUE),
        args[4],
        overwrite = TRUE
      )
    )
  }
  local_mocked_bindings(
    release_gh = fake,
    nflversegames = \(previous) games,
    .env = env
  )

  dir.create(file.path(dir, "sources"))
  dir.create(file.path(dir, "games"))
  for (name in release_sources) {
    writeLines(
      c("gsis", "1", "2"),
      file.path(dir, "sources", paste0(name, ".csv"))
    )
  }
  write.csv(games, file.path(dir, "games", "games.csv"), row.names = FALSE)
  dir
}

release_now <- as.POSIXct("2026-12-01 10:00:00", tz = "UTC")
