# Look up by venue ID, never by home team or stadium name. Names change.
# `roof` is the type of the stadium. Retractable roofs need the gamebook.
venues_load <- function() {
  cols <- c(
    "venue_id",
    "name",
    "city",
    "country",
    "stadium_id",
    "roof",
    "surface",
    "note"
  )
  csv_read(
    system.file("extdata", "venues.csv", package = "nflversegames"),
    types = stats::setNames(rep("character", length(cols)), cols)
  )
}

venues_join <- function(venue_id, name, venues = venues_load()) {
  row <- match(venue_id, venues$venue_id)

  unknown <- unique(name[is.na(row)])
  if (length(unknown) > 0) {
    warning(
      "Unknown venue: ",
      toString(unknown),
      ". Add it to inst/extdata/venues.csv.",
      call. = FALSE
    )
  }

  venues[row, c("stadium_id", "roof", "surface")]
}
