# nflverse-games

Builds the nflverse games data: one row per game since 1999, with schedule, result, IDs, odds, coaches, starting quarterbacks, stadium, roof and weather.

This is work in progress. The data aren't used by nflreadr yet.

## Data

| Release | Content |
|---|---|
| [`games`](https://github.com/nflverse/nflverse-games/releases/tag/games) | the games as csv, rds and parquet, and the time of the last change |
| `sources` | the stored values of the sources. Some can't be fetched again, so never delete them |
| `backup-YYYY-MM` | one archive per day with `games.csv` and the stored values |

## How it works

`nflversegames()` combines

- the frozen history in `inst/extdata/history`, one csv per season. These files are never edited,
- the current seasons, with the stored values of all sources,
- and the manual fixes in `inst/fixes.dcf`.

The result is validated before it's published. If a source fails, its last good values stay.

## Report or fix a wrong value

Please open an issue with evidence, or a pull request that adds a record to `inst/fixes.dcf`. The file explains the format. Every fix needs a reason and a link.

## Restore from a backup

Every step needs write access to the releases.

``` sh
gh release download backup-2026-12 --pattern 2026-12-01.tar.gz --repo nflverse/nflverse-games
tar -xzf 2026-12-01.tar.gz
gh release upload sources snapshots/sources/*.csv --clobber --repo nflverse/nflverse-games
gh release upload games snapshots/release/games.csv --clobber --repo nflverse/nflverse-games
```
