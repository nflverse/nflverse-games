stadium_empty <- function() {
  data.frame(gsis = integer(), stadium = character())
}

# The API has the current name of a stadium, also for old games. So the stored
# name of a game isn't updated anymore once the game has started.
stadium_update <- function(
  games,
  path = sources_path("stadium"),
  now = Sys.time()
) {
  last <- sources_load(stadium_empty(), path)
  fresh <- games[!is.na(games$gsis), ]
  frozen <- sources_frozen(fresh, last, now)
  fresh <- fresh[!frozen, c("gsis", "stadium")]
  sources_save(sources_merge(fresh, last), path)
}
