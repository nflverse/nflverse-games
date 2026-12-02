## This package

`nflversegames()` builds the games data. It loads the fixed files of the frozen history (`R/history.R`), fetches the current seasons (`R/api.R`, `R/core.R`, `R/venues.R`), updates the stored values of the sources (`R/sources.R` and one file per source), merges everything with the manual fixes of the current seasons (`R/merge.R`, `R/fixes.R`, `R/pfr.R`) and validates the result (`R/validate.R`). `release_update()` (`R/release.R`) runs it in the workflow.

### Safety

- This repo is public: code, logs, issues, artifacts, caches and release assets. Never put URLs of outside sources, raw responses, tokens or the code of private packages into it. Fetching and parsing them belongs to private packages. Public releases of nflverse repos are no outside sources.
- `inst/extdata/current` has the stored values that can't be fetched again (coaches, stadium names) or rarely change (IDs). The workflow writes them. Never delete rows, and fix wrong values in `inst/fixes.dcf`, because the next run would overwrite them.
- Never run `release_update()` locally, unless the maintainer asks.
- `main` only accepts commits that passed the check. Work on a branch and open a pull request. Only the app that commits the stored values is exempt, so don't use its token for anything else.
- Workflows with secrets never run on pull requests. Don't use `pull_request_target`. Don't cache the private packages.
- Don't work around a refused request (403) of a source.

### Code

- Base R and data frames, no tibbles or data.tables. Read CSVs with `csv_read()`. Function names start with the name of the file.
- No binary data in git. In `inst/extdata/history`, `{season}.csv` has the games without manual fixes. These files are never edited. `fixed_{season}.csv` has the games as published, corrections of frozen seasons go there.
- Corrections of frozen seasons need a reason and a link in the commit message. Nothing is computed again: result, total, weekday and rest days (also those of the next games of both teams) must be edited too, the validation checks them. ID and name of a QB must change together, and the weather is `NA` unless `roof` is `open` or `outdoors`. Accept the new checksum.
- `inst/fixes.dcf` only has fixes of the current seasons. `data-raw/freeze_season.R` freezes a season and drops its fixes. The workflow shows a notice when a season is complete. Only the maintainer decides when to freeze.

### Tests

- Every function has tests. Only functions that call live sources (`*_fetch()`, `api_request_games()`, `gamebook_rosters()`, `release_gh()`, `release_nflversedata()`) are mocked instead.
- Tests never call live sources, and don't need the private packages.
- `R CMD check` skips snapshot tests, so also run `CI=true Rscript -e 'devtools::test(stop_on_failure = TRUE)'`.
- Check new tests with deliberate bugs, in a copy of the repo.

## Package development

Adapted from nflfastR. If something here contradicts the section above, the section above wins.

### Key commands

(All these functions have been optimized for agentic use, so they can be called directly without other arguments.)

```R
# Executing code
devtools::load_all()
code

# Tests
devtools::test() # all tests
devtools::test(filter = "^{name}") # tests for files starting with {name}
devtools::test_active_file("R/{name}.R") # tests for R/{name}.R
devtools::test_active_file("R/{name}.R", desc = 'blah') # single test with exact description "blah" (no regexp)

# Test coverage
devtools::test_coverage() # all files
devtools::test_coverage_active_file("R/{name}.R") # coverage for R/{name}.R from tests in tests/testthat/test-{name}.R

# Documentation
devtools::document() # redocument package

# Run complete R CMD check
devtools::check()
```

While developing, run only the tests of the R files you change (`devtools::test_active_file()`, or `devtools::test(filter = ...)` for several files). Run the full suite with snapshots (see Tests above) before you push (see Git).

### Running R

There are three possible ways to run code, listed in rough order of desirability:

- If you're running inside Posit Assistant or otherwise have an
  `executeCode()` tool available, use it to run code in a session that the
  user can also interact with.

- Otherwise, if an R REPL (e.g. `mcp__r__repl` or `btw::run_r`) is
  available, use that. Note that `mcp__r__repl` uses a sandbox that blocks
  network requests and reads/writes outside of the current directory.

- Otherwise, use `Rscript -e "code"`. On Windows, `Rscript -e` can segfault on
  multiline or complex code; in that case, write it to a temporary `.R` file
  and run `Rscript path/to/file.R`.

### Code style

- Follow the tidyverse style guide for names and formatting.
- Always run `air format` on the files you changed after generating code. (air is bundled with Positron so look there if you can't otherwise find it.)
- Run `jarl check` on the files you created or changed. (notify the user if it isn't available on the local machine)
- Use the base pipe operator (`|>`), not the magrittr pipe (`%>%`).
- Use `\() ...` for single-line anonymous functions. For all other cases, use `function() {...}`.

### Test style

- Tests for `R/{name}.R` go in `tests/testthat/test-{name}.R`.
- Every function has tests (see Tests above), but not every edge case needs a new one.
- Extend an existing test of the same function before adding a new one, and put a new test next to similar ones. Write one test per behavior, not one per edge case or bug fix.
- Don't compute the expected value with the formula of the code under test (the test passes even if the formula is wrong). Use known values or properties (ordering, bounds, invariants).
- Strive to keep your tests minimal with few comments.
- Never put code in a `test-{name}.R` file outside of a `test_that()` block. Instead, use `tests/testthat/helper-{name}.R`.
- Avoid `expect_true()` and `expect_false()` in favor of a specific expectation with a better failure message. A few expectations in newer releases that you might not know about are `expect_all_true()`, `expect_all_equal()`, and `expect_r6_class()`.
- When testing errors and warnings:
  - Only use `expect_error()` or `expect_warning()` if the error or warning has a known class.
  - Generally, prefer `expect_snapshot(error = TRUE)` for errors and `expect_snapshot()` for warnings because these allow the user to review the full text of the output.
- Avoid the `.package` argument to `local_mocked_bindings()`; this modifies the namespace of another package, which is not good practice. Instead create a mockable version of the function in the current package. See `?local_mocked_bindings` for more details.

### Documentation

- Every user-facing function should be exported and have roxygen2 documentation.
- Internal functions should not have roxygen documentation.
- Wrap roxygen2 comments to 80 characters.
- Always re-document the package after changing a roxygen2 comment.

## Specialized skills

This project uses skills from [posit-dev/skills](https://github.com/posit-dev/skills). Claude Code offers to install them from `.claude/settings.json` when the folder is trusted. Other agents install them with `npx skills add posit-dev/skills --skill <name>`. If a skill named below isn't available, tell the user how to install it instead of working without it.

- Writing or changing tests? Use the `r-testthat` skill (the test style above takes precedence).
- Deprecating, superseding or renaming a function or argument? Use the `r-lifecycle` skill.
- Adding input checking to an existing function or writing a new exported function? Read `usethis::learn_tidy_skill("arg-checking")`.
- Reviewing a change? Use the `critical-code-reviewer` skill, and the `review-testing` skill for its tests.
- Creating a PR or addressing review comments? Use the `pr-create`, `pr-threads-address` and `pr-threads-resolve` skills.

## Git

- Work on a branch, because `main` only accepts commits that passed the check (see Safety above).
- If the user asks you to commit, use markdown in the commit message, and don't line wrap.
- If the commit fixes an issue, include `Fixes #num.` on its own line.
- Only push when the user explicitly requests it, and run the full test suite with snapshots first. Don't push if a test fails, unless the user decides so.

## Writing

- Use sentence case for headings.
- Use US English.

### Proofreading

If the user asks you to proofread a file, act as an expert proofreader and editor with a deep understanding of clear, engaging, and well-structured writing.

Work paragraph by paragraph, always starting by making a TODO list that includes individual items for each top-level section.

Fix spelling, grammar, and other minor problems without asking the user. Label any unclear, confusing, or ambiguous sentences with a FIXME comment.

Only report what you have changed.
