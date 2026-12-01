## This package

`nflversegames()` builds the games data. It loads the frozen history (`R/history.R`), fetches the current seasons (`R/api.R`, `R/core.R`, `R/venues.R`), updates the stored values of the sources (`R/sources.R` and one file per source), merges everything with the manual fixes (`R/merge.R`, `R/fixes.R`, `R/pfr.R`) and validates the result (`R/validate.R`). `release_update()` (`R/release.R`) runs it in the workflow.

### Safety

- This repo is public: code, logs, issues, artifacts, caches and release assets. Never put URLs of sources, raw responses, tokens or the code of private packages into it. Fetching and parsing belongs to private packages.
- `inst/extdata/current` has the stored values that can't be fetched again (coaches, stadium names) or rarely change (IDs). The workflow writes them. Never delete rows, and fix wrong values in `inst/fixes.dcf`, because the next run would overwrite them.
- Never run `release_update()` locally, unless the maintainer asks.
- `main` only accepts commits that passed the check. Work on a branch and open a pull request. Only the app that commits the stored values is exempt, so don't use its token for anything else.
- Workflows with secrets never run on pull requests. Don't use `pull_request_target`. Don't cache the private packages.
- Don't work around a refused request (403) of a source.

### Code

- Base R and data frames, no tibbles or data.tables. Read CSVs with `csv_read()`. Function names start with the name of the file.
- Use the base pipe, and `\() ...` for functions of one line. Run `air format` and `jarl check` on the files you change.
- No binary data in git. Files in `inst/extdata/history` are never edited, corrections go to `inst/fixes.dcf`.

### Tests

- Every function has tests. Only functions that call live sources (`*_fetch()`, `api_request_games()`, `gamebook_rosters()`, `release_gh()`, `release_nflversedata()`) are mocked instead.
- Tests never call live sources, and don't need the private packages.
- `R CMD check` skips snapshot tests, so also run `CI=true Rscript -e 'devtools::test(stop_on_failure = TRUE)'`.
- Check new tests with deliberate bugs, in a copy of the repo.
