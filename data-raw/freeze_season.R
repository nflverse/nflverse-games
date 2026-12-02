# Freezes the next season. The workflow says when it's complete, at least three
# days after the Super Bowl. Run from the root of the repo, right after a run of
# the workflow, and commit the changes in a pull request. Needs the
# private packages and downloads the stored values, but publishes nothing.
devtools::load_all()
season <- history_next()
release_pull()
published <- csv_read(release_path("games.csv"), nflversegames_columns)
core <- core_fetch(season)
sources <- nflversegames_sources(core)
gamebook <- sources_load(gamebook_empty(), sources_path("gamebook"))
history_freeze(season, core, sources, published, gamebook)

# Then review the diff, also the one between the two files, and accept the new
# lines of the checksums with testthat::snapshot_accept("history").
