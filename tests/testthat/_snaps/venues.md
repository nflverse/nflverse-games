# venues_join() returns NA for unknown venues

    Code
      venues <- venues_join(c("new", "new", NA), c("New", "New", "None"))
    Condition
      Warning:
      Unknown venue: New, None. Add it to inst/extdata/venues.csv.

