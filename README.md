# nflverse-games

Builds the nflverse games data: one row per game since 1999, with schedule, result, IDs, odds, coaches, starting quarterbacks, stadium, roof and weather.

This is work in progress. The data aren't used by nflreadr yet. The crontab of an nflverse server starts the update: every 15 minutes on most of the day in the season, and once a day in the offseason. The [status page](https://status.nflverse.com) has the schedule and the latest runs.

## Data

| Release | Content |
|---|---|
| [`games`](https://github.com/nflverse/nflverse-games/releases/tag/games) | the games as csv, rds and parquet, and the time of the last change |
| `sources` | odds and gamebooks of the current seasons, and the day coaches were last checked, as the last run left them. They can be fetched again |

## How it works

`nflversegames()` combines

- the frozen history in `inst/extdata/history`. `fixed_{season}.csv` has the corrected games of a season, as they are published. `{season}.csv` has them without manual fixes, only for comparison,
- the current seasons from the NFL API, with the venues in `inst/extdata/venues.csv` and the stored values of all other sources. Coaches, IDs and stadium names are in `inst/extdata/current`, where the workflow commits every change. Odds and gamebooks change more often and are in the release `sources`. PFR IDs aren't stored, they follow from the date and the home team,
- and the manual fixes of the current seasons in `inst/fixes.dcf`.

The result is validated before it's published. If the NFL API fails or the games are invalid, nothing is published. If another source fails, its last good values stay.

## Report or fix a wrong value

Please open an issue with evidence, or a pull request. Every fix needs a reason and a link.

- Current seasons: add a record to `inst/fixes.dcf`. The file explains the format.
- Frozen seasons: edit `fixed_{season}.csv` in `inst/extdata/history`, and give the reason and the link in the commit message.

`main` only accepts changes that passed the check.

Don't edit the files `{season}.csv`, which are there for comparison, or the files in `inst/extdata/current`, because the next run can overwrite the stored values.

## Undo a change

- Manual fixes and code: revert the commit in a pull request, then run the workflow again.
- Coaches, IDs and stadium names of the current seasons: add a manual fix. Never delete rows of the stored values.
- Games: run the workflow again, it publishes what the code, the fixes and the stored values give.
