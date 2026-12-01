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

# release_update() never uploads a file that lost rows

    Code
      release_update(release_now)
    Condition
      Error:
      ! Stored files lost rows: coaches.csv

# release_update() doesn't start if a stored file is missing

    Code
      release_update(release_now)
    Condition
      Error:
      ! Stored files are missing: coaches.csv, games.csv. Restore them from a backup, see the README.

# release_push_games() doesn't publish a csv with other values

    Code
      release_push_games(games, merge_history(), release_now)
    Condition
      Error:
      ! The csv file doesn't equal the games.

