# nflverse-games

Builds the nflverse games data: one row per game since 1999, with schedule, result, IDs, odds, coaches, starting quarterbacks, stadium, roof and weather.

This is work in progress. The data aren't used by nflreadr yet, and the update only runs when it's started by hand.

## Data

| Release | Content |
|---|---|
| [`games`](https://github.com/nflverse/nflverse-games/releases/tag/games) | the games as csv, rds and parquet, and the time of the last change |
| `sources` | odds and gamebooks of the current seasons, and the day coaches were last checked, as the last run left them. They can be fetched again |

## How it works

`nflversegames()` combines

- the frozen history in `inst/extdata/history`, one csv per season. These files are never edited,
- the current seasons from the NFL API, with the venues in `inst/extdata/venues.csv` and the stored values of all other sources. Coaches, IDs and stadium names are in `inst/extdata/current`, where the workflow commits every change. Odds and gamebooks change more often and are in the release `sources`. PFR IDs aren't stored, they follow from the date and the home team,
- and the manual fixes in `inst/fixes.dcf`.

The result is validated before it's published. If the NFL API fails or the games are invalid, nothing is published. If another source fails, its last good values stay.

## Report or fix a wrong value

Please open an issue with evidence, or a pull request that adds a record to `inst/fixes.dcf`. The file explains the format. Every fix needs a reason and a link. `main` only accepts changes that passed the check.

Don't edit the files in `inst/extdata/history` or `inst/extdata/current`. The history is frozen, and the next run can overwrite the stored values.

## Undo a change

- Manual fixes and code: revert the commit in a pull request, then run the workflow again.
- Coaches, IDs and stadium names: add a manual fix. Never delete rows of the stored values.
- Games: run the workflow again, it publishes what the code, the fixes and the stored values give.
