# release_update() only publishes what changed

    Code
      release_update(release_now)
    Message
      No changes.

---

    Code
      release_update(release_now)
    Message
      Published 2 games.

# release_update() saves the stored values even if games are invalid

    Code
      release_update(release_now)
    Condition
      Error:
      ! Invalid games.

# release_update() undoes changes of files that lost rows

    Code
      release_update(release_now)
    Condition
      Error:
      ! Stored files lost rows: coaches.csv, gamebook.csv

# release_update() doesn't start without the files in git

    Code
      release_update(release_now)
    Condition
      Error:
      ! Files are missing in git: coaches.csv, stadium.csv

# release_update() goes on if files of the release are missing

    Code
      release_update(release_now)
    Condition
      Warning:
      Files are missing in the release and will be fetched again: odds.csv
    Message
      No changes.

# release_upload() needs files

    Code
      release_upload("sources", c(path, "odds.csv"))
    Condition
      Error:
      ! Files to upload are missing: odds.csv

# release_push_games() doesn't publish a csv with other values

    Code
      release_push_games(games, merge_history(), release_now)
    Condition
      Error:
      ! The csv file doesn't equal the games.

