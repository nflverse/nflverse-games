# nflverse-games

Builds the nflverse games data: one row per game since 1999, with schedule, result, IDs, odds, coaches, starting quarterbacks, stadium, roof and weather.

This is work in progress. The data aren't used by nflreadr yet.

## Data

| Release | Content |
|---|---|
| [`games`](https://github.com/nflverse/nflverse-games/releases/tag/games) | the games as csv, rds and parquet, and the time of the last change |
| `sources` | odds and gamebooks of the current seasons, as the last run left them. They can be fetched again |

## How it works

`nflversegames()` combines

- the frozen history in `inst/extdata/history`, one csv per season. These files are never edited,
- the current seasons, with the stored values of all sources. Coaches, IDs and stadium names are in `inst/extdata/current`, where the workflow commits every change. Odds and gamebooks change more often and are in the release `sources`,
- and the manual fixes in `inst/fixes.dcf`.

The result is validated before it's published. If a source fails, its last good values stay.

## Report or fix a wrong value

Please open an issue with evidence, or a pull request that adds a record to `inst/fixes.dcf`. The file explains the format. Every fix needs a reason and a link.

## Undo a change

- Coaches, IDs and stadium names: revert the commit of the workflow.
- Games: run the workflow again, it publishes what the code and the stored values give.
