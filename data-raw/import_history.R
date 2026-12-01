# Wrote inst/extdata/history from Lee's file, once. Gives the same files every
# time, because the file is pinned. Run from the root of the repo.
commit <- "326e3f3c1c5984e7284f2c3e60d65920a4f2ca8d"
sha256 <- "87d201649215ae873a00bfe0132b3a1be65ab23349274f91dd5d8e18d2692223"

path <- tempfile(fileext = ".rds")
utils::download.file(
  paste0("https://github.com/nflverse/nfldata/raw/", commit, "/data/games.rds"),
  path,
  mode = "wb"
)
con <- file(path, open = "rb")
hash <- paste(openssl::sha256(con))
close(con)
stopifnot(hash == sha256)

games <- as.data.frame(readRDS(path))
games <- games[games$season <= 2025, ]
for (season in unique(games$season)) {
  utils::write.csv(
    games[games$season == season, ],
    file.path("inst", "extdata", "history", paste0(season, ".csv")),
    row.names = FALSE,
    eol = "\n",
    fileEncoding = "UTF-8"
  )
}
