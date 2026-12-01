# Manual fixes of wrong values in the current seasons. inst/fixes.dcf explains the format.
# One record per fix. All values are text. "NA" means NA and an empty value is
# an error.

fixes_load <- function(
  path = system.file("fixes.dcf", package = "nflversegames")
) {
  fixes_validate(fixes_read(path))
}

fixes_tags <- c(
  "game_id",
  "gsis",
  "column",
  "from",
  "to",
  "reason",
  "evidence",
  "date"
)

fixes_read <- function(path) {
  lines <- readLines(path, encoding = "UTF-8")
  lines <- lines[!startsWith(lines, "#")]
  con <- textConnection(lines, encoding = "UTF-8")
  on.exit(close(con))
  records <- read.dcf(con)
  Encoding(records) <- "UTF-8"

  # read.dcf() drops all but the last value of a tag. Without the empty line
  # between two fixes, the first one would be lost.
  tags <- sub(":.*", "", grep("^[^[:space:]]", lines, value = TRUE))
  if (length(tags) != sum(!is.na(records))) {
    stop(
      "A manual fix has a tag twice. Is an empty line between two fixes ",
      "missing?",
      call. = FALSE
    )
  }
  unknown <- setdiff(tags, fixes_tags)
  if (length(unknown) > 0) {
    stop("Unknown tags in the fixes: ", toString(unknown), ".", call. = FALSE)
  }

  # a tag that a record leaves out is NA
  fixes <- lapply(stats::setNames(nm = fixes_tags), function(tag) {
    if (!tag %in% colnames(records)) {
      return(rep(NA_character_, nrow(records)))
    }
    # long values can have several lines
    gsub("[[:space:]]+", " ", unname(records[, tag]))
  })
  as.data.frame(fixes)
}

# Columns that can be fixed, with their type. Keys (IDs of the game, season,
# week, teams) and computed columns can't.
fixes_columns <- c(
  game_type = "character",
  gameday = "character",
  gametime = "character",
  away_score = "integer",
  home_score = "integer",
  location = "character",
  overtime = "integer",
  old_game_id = "character",
  pfr = "character",
  espn = "character",
  ftn = "integer",
  away_moneyline = "integer",
  home_moneyline = "integer",
  spread_line = "numeric",
  away_spread_odds = "integer",
  home_spread_odds = "integer",
  total_line = "numeric",
  under_odds = "integer",
  over_odds = "integer",
  div_game = "integer",
  roof = "character",
  surface = "character",
  temp = "integer",
  wind = "integer",
  away_qb_id = "character",
  home_qb_id = "character",
  away_qb_name = "character",
  home_qb_name = "character",
  away_coach = "character",
  home_coach = "character",
  referee = "character",
  stadium_id = "character",
  stadium = "character"
)

fixes_patterns <- c(
  game_type = "^(REG|WC|DIV|CON|SB)$",
  gameday = "^[0-9]{4}-[0-9]{2}-[0-9]{2}$",
  gametime = "^([01][0-9]|2[0-3]):[0-5][0-9]$",
  location = "^(Home|Neutral)$",
  overtime = "^[01]$",
  div_game = "^[01]$",
  roof = "^(outdoors|dome|open|closed)$",
  stadium_id = "^[A-Z]{3}[0-9]{2}$",
  away_qb_id = "^00-[0-9]{7}$",
  home_qb_id = "^00-[0-9]{7}$"
)

# Reports all problems at once
fixes_validate <- function(fixes) {
  if (!identical(names(fixes), fixes_tags)) {
    stop(
      "The fixes must have the columns ",
      toString(fixes_tags),
      ".",
      call. = FALSE
    )
  }

  problems <- list()

  empty <- Reduce(`|`, lapply(fixes, \(x) is.na(x) | trimws(x) == ""))
  space <- Reduce(`|`, lapply(fixes, \(x) x != trimws(x)))
  problems[["missing tag or value, use NA for missing values"]] <- empty
  problems[["leading or trailing spaces"]] <- space %in% TRUE

  problems[["invalid gsis"]] <- !grepl("^([0-9]+|NA)$", fixes$gsis)
  game_id <- "^[0-9]{4}_[0-9]{2}_[A-Z]{2,3}_[A-Z]{2,3}$"
  problems[["invalid game_id"]] <- !grepl(game_id, fixes$game_id)
  known <- fixes$column %in% names(fixes_columns)
  problems[["unknown column or one that can't be fixed"]] <- !known
  problems[["evidence is no https link"]] <- !grepl("^https://", fixes$evidence)
  problems[["invalid date"]] <- !fixes_is_date(fixes$date)
  # if only the ID or only the name of a QB is wrong, the fix of the other one
  # confirms it
  is_qb <- grepl("_qb_(id|name)$", fixes$column)
  problems[["from and to are equal"]] <- fixes$from == fixes$to & !is_qb

  type <- fixes_columns[fixes$column]
  for (col in c("from", "to")) {
    x <- fixes[[col]]
    number <- ifelse(
      type == "integer",
      "^-?[0-9]{1,9}$",
      "^-?[0-9]+([.][0-9]+)?$"
    )
    wrong <- type != "character" & !mapply(grepl, number, x)
    problems[[paste(col, "is no number")]] <- (wrong & x != "NA") %in% TRUE
  }

  # `from` can be any wrong value, `to` can't
  pattern <- fixes_patterns[fixes$column]
  wrong <- !is.na(pattern) & !mapply(grepl, pattern, fixes$to)
  problems[["invalid value in to"]] <- wrong & fixes$to != "NA"
  bad_day <- fixes$column == "gameday" & !fixes_is_date(fixes$to)
  problems[["to is no date"]] <- bad_day & fixes$to != "NA"

  game <- ifelse(fixes$gsis == "NA", fixes$game_id, fixes$gsis)
  problems[["more than one fix of the value"]] <- duplicated(paste(
    game,
    fixes$column
  ))

  # QB ID and name must change together
  for (side in c("away", "home")) {
    id <- paste0(side, "_qb_id")
    name <- paste0(side, "_qb_name")
    alone <- (fixes$column == id & !game %in% game[fixes$column == name]) |
      (fixes$column == name & !game %in% game[fixes$column == id])
    problems[[paste("fix", id, "and", name, "together")]] <- alone
  }

  problems <- Filter(any, problems)
  if (length(problems) > 0) {
    records <- paste0(seq_len(nrow(fixes)), " (", fixes$game_id, ")")
    records <- vapply(problems, \(x) toString(records[which(x)]), "")
    stop(
      "Invalid manual fixes:\n",
      paste0("* ", names(problems), ": fix ", records, collapse = "\n"),
      call. = FALSE
    )
  }
  fixes
}

fixes_is_date <- function(x) {
  day <- as.Date(x, format = "%Y-%m-%d")
  !is.na(day) & format(day) == x
}

# Applies the fixes to a table with all sources, before computing anything.
# Fixes of other seasons and of columns that the table doesn't have are skipped.
fixes_apply <- function(games, fixes) {
  season <- as.integer(substr(fixes$game_id, 1, 4))
  fixes <- fixes[
    season %in% games$season & fixes$column %in% names(games),
  ]

  by_gsis <- fixes$gsis != "NA"
  row <- match(fixes$game_id, games$game_id)
  row[by_gsis] <- match(fixes$gsis[by_gsis], games$gsis)
  fixes_check_games(games, fixes, row)

  for (i in seq_len(nrow(fixes))) {
    column <- fixes$column[i]
    from <- fixes_convert(fixes$from[i], column)
    to <- fixes_convert(fixes$to[i], column)
    current <- games[[column]][row[i]]

    if (fixes_same(from, to) && fixes_same(current, to)) {
      next
    } else if (fixes_same(current, to)) {
      fixes_warn(fixes[i, ], "The source has the fixed value. Remove the fix")
    } else if (!fixes_same(current, from)) {
      fixes_warn(fixes[i, ], "The source changed to another value. Review it")
    }
    games[[column]][row[i]] <- to
  }

  # not in the loop, so that the order of the fixes doesn't matter
  roof <- row[fixes$column == "roof"]
  indoors <- roof[!games$roof[roof] %in% c("open", "outdoors")]
  for (col in intersect(c("temp", "wind"), names(games))) {
    games[[col]][indoors] <- NA
  }

  games
}

# Frozen seasons are corrected in their fixed file
fixes_check_seasons <- function(fixes, frozen) {
  bad <- as.integer(substr(fixes$game_id, 1, 4)) %in% frozen
  if (any(bad)) {
    stop(
      "Manual fixes of frozen seasons, edit fixed_{season}.csv instead: ",
      toString(unique(fixes$game_id[bad])),
      call. = FALSE
    )
  }
}

# The lines of the file without the records of a season
fixes_drop_season <- function(lines, season) {
  block <- cumsum(lines == "")
  is_season <- startsWith(lines, paste0("game_id: ", season, "_"))
  lines[!block %in% block[is_season]]
}

# A wrong `gsis` would change the wrong game. Weeks can change, teams can't.
fixes_check_games <- function(games, fixes, row) {
  unknown <- is.na(row)
  teams <- \(x) sub("^[0-9]{4}_[0-9]{2}_", "", x)
  other <- !unknown & teams(fixes$game_id) != teams(games$game_id[row])
  bad <- unique(fixes$game_id[unknown | other])
  no_gsis <- fixes$gsis == "NA" & !is.na(games$gsis[row])
  if (any(no_gsis)) {
    stop(
      "Manual fixes must use gsis if the game has one: ",
      toString(unique(fixes$game_id[no_gsis])),
      call. = FALSE
    )
  }
  if (length(bad) > 0) {
    stop(
      "Manual fixes of unknown games, or gsis and game_id don't match: ",
      toString(bad),
      call. = FALSE
    )
  }
}

fixes_convert <- function(x, column) {
  as.vector(if (x == "NA") NA else x, mode = fixes_columns[[column]])
}

fixes_same <- function(x, y) {
  (is.na(x) && is.na(y)) || (x == y) %in% TRUE
}

fixes_warn <- function(fix, what) {
  warning(what, ": ", fix$game_id, ", ", fix$column, ".", call. = FALSE)
}
