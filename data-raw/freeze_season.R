# Freezes a season after the Super Bowl. Run from the root of the repo, after the
# last run of the workflow, and commit the changes in a pull request. Needs the
# private packages and downloads the stored values, but publishes nothing.
season <- 2026

devtools::load_all()
release_pull()
published <- csv_read(release_path("games.csv"), games_columns)
core <- core_fetch(season)
history_freeze(season, core, nflversegames_sources(core), published)

# Then review the diff, also the one between the two files, and accept the new
# lines of the checksums with testthat::snapshot_accept("history").
